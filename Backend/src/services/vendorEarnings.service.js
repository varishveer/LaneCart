const CartOrder = require('../models/CartOrder');
const Order = require('../models/Order');
const Vendor = require('../models/Vendor');
const AppError = require('../utils/AppError');

function startOfDay(date = new Date()) {
  const d = new Date(date);
  d.setHours(0, 0, 0, 0);
  return d;
}

function startOfWeek(date = new Date()) {
  const d = startOfDay(date);
  const day = d.getDay();
  const diff = day === 0 ? 6 : day - 1;
  d.setDate(d.getDate() - diff);
  return d;
}

function startOfMonth(date = new Date()) {
  return new Date(date.getFullYear(), date.getMonth(), 1);
}

function periodSince(period = 'today') {
  const now = new Date();
  const key = String(period || 'today').toLowerCase();
  if (key === 'week') return startOfWeek(now);
  if (key === 'month') return startOfMonth(now);
  if (key === 'all') return null;
  return startOfDay(now);
}

function inPeriod(dateValue, since) {
  if (!since) return true;
  if (!dateValue) return false;
  const date = new Date(dateValue);
  if (Number.isNaN(date.getTime())) return false;
  return date >= since;
}

function cartDeliveredAt(order) {
  return (
    order.statusTimestamps?.deliveredAt ||
    order.doorPayment?.collectedAt ||
    order.updatedAt ||
    order.createdAt ||
    null
  );
}

function vendorOrderEarnedAt(order) {
  return order.closedAt || order.updatedAt || order.createdAt || null;
}

function normKey(value) {
  return String(value || '')
    .trim()
    .toLowerCase();
}

function emptyVendorBucket(vendor) {
  return {
    vendorId: String(vendor._id),
    shopId: vendor.shopId || '',
    shopName: vendor.shopName || '—',
    ownerName: vendor.ownerName || '—',
    mobile: vendor.mobile || '—',
    market: vendor.market || '—',
    category: vendor.category || '—',
    status: vendor.status || '—',
    ordersCount: 0,
    itemsSold: 0,
    earnings: 0,
    cartEarnings: 0,
    vendorAppEarnings: 0,
    recentOrders: [],
  };
}

function pushRecent(bucket, row) {
  bucket.recentOrders.push(row);
  bucket.recentOrders.sort(
    (a, b) => new Date(b.deliveredAt || 0) - new Date(a.deliveredAt || 0)
  );
  if (bucket.recentOrders.length > 8) {
    bucket.recentOrders = bucket.recentOrders.slice(0, 8);
  }
}

/**
 * Soft-launch earnings: delivered cart line totals per shop + delivered vendor-app orders.
 */
async function getAdminVendorEarningsSummary({ period = 'today' } = {}) {
  const since = periodSince(period);
  const vendors = await Vendor.find({
    status: { $in: ['active', 'suspended'] },
  }).sort({ shopName: 1 });

  const byVendorId = new Map();
  const byShopId = new Map();
  const cartOrderNumbersByVendor = new Map();
  for (const vendor of vendors) {
    const bucket = emptyVendorBucket(vendor);
    byVendorId.set(String(vendor._id), bucket);
    cartOrderNumbersByVendor.set(String(vendor._id), new Set());
    if (vendor.shopId) {
      byShopId.set(normKey(vendor.shopId), bucket);
    }
  }

  const cartFilter = { status: 'delivered' };
  const vendorOrderFilter = {
    status: { $in: ['delivered', 'exchanged'] },
  };

  const [cartOrders, vendorOrders] = await Promise.all([
    CartOrder.find(cartFilter)
      .select(
        'orderNumber items status statusTimestamps doorPayment updatedAt createdAt totalAmount'
      )
      .lean(),
    Order.find(vendorOrderFilter)
      .select(
        'orderNumber vendorId totalAmount items status closedAt updatedAt createdAt'
      )
      .lean(),
  ]);

  for (const order of cartOrders) {
    const deliveredAt = cartDeliveredAt(order);
    if (!inPeriod(deliveredAt, since)) continue;

    const perVendor = new Map();
    for (const item of order.items || []) {
      const vendorKey = String(item.vendorId || '').trim();
      const shopKey = normKey(item.shopId);
      let bucket =
        (vendorKey && byVendorId.get(vendorKey)) ||
        (shopKey && byShopId.get(shopKey)) ||
        null;
      if (!bucket) continue;

      const qty = Math.max(1, Number(item.quantity) || 1);
      const line =
        Number(item.lineTotal) ||
        Math.round((Number(item.price) || 0) * qty);
      if (!perVendor.has(bucket.vendorId)) {
        perVendor.set(bucket.vendorId, {
          bucket,
          amount: 0,
          items: 0,
        });
      }
      const entry = perVendor.get(bucket.vendorId);
      entry.amount += line;
      entry.items += qty;
    }

    for (const entry of perVendor.values()) {
      const amount = Math.round(entry.amount);
      if (amount <= 0) continue;
      entry.bucket.ordersCount += 1;
      entry.bucket.itemsSold += entry.items;
      entry.bucket.earnings += amount;
      entry.bucket.cartEarnings += amount;
      const orderNumber = String(order.orderNumber || '').toUpperCase();
      if (orderNumber) {
        cartOrderNumbersByVendor.get(entry.bucket.vendorId)?.add(orderNumber);
      }
      pushRecent(entry.bucket, {
        source: 'cart',
        orderNumber: order.orderNumber || order._id?.toString?.() || '',
        amount,
        itemsSold: entry.items,
        deliveredAt,
      });
    }
  }

  for (const order of vendorOrders) {
    const earnedAt = vendorOrderEarnedAt(order);
    if (!inPeriod(earnedAt, since)) continue;
    const vendorId = order.vendorId ? String(order.vendorId) : '';
    const bucket = byVendorId.get(vendorId);
    if (!bucket) continue;

    const amount = Math.round(Number(order.totalAmount) || 0);
    if (amount <= 0) continue;
    const itemsSold = (order.items || []).reduce(
      (sum, item) => sum + Math.max(1, Number(item.quantity) || 1),
      0
    );

    // Avoid double-counting mirrored cart ↔ vendor-app orders.
    const orderNumber = String(order.orderNumber || '').toUpperCase();
    if (
      orderNumber &&
      cartOrderNumbersByVendor.get(vendorId)?.has(orderNumber)
    ) {
      continue;
    }

    bucket.ordersCount += 1;
    bucket.itemsSold += itemsSold;
    bucket.earnings += amount;
    bucket.vendorAppEarnings += amount;
    pushRecent(bucket, {
      source: 'vendor',
      orderNumber: order.orderNumber || order._id?.toString?.() || '',
      amount,
      itemsSold,
      deliveredAt: earnedAt,
    });
  }

  const rows = [...byVendorId.values()]
    .map((row) => ({
      ...row,
      earnings: Math.round(row.earnings),
      cartEarnings: Math.round(row.cartEarnings),
      vendorAppEarnings: Math.round(row.vendorAppEarnings),
    }))
    .sort((a, b) => b.earnings - a.earnings || a.shopName.localeCompare(b.shopName));

  const totals = rows.reduce(
    (acc, row) => {
      acc.vendorsWithSales += row.earnings > 0 ? 1 : 0;
      acc.ordersCount += row.ordersCount;
      acc.itemsSold += row.itemsSold;
      acc.earnings += row.earnings;
      acc.cartEarnings += row.cartEarnings;
      acc.vendorAppEarnings += row.vendorAppEarnings;
      return acc;
    },
    {
      vendorsWithSales: 0,
      ordersCount: 0,
      itemsSold: 0,
      earnings: 0,
      cartEarnings: 0,
      vendorAppEarnings: 0,
    }
  );

  return {
    period: String(period || 'today').toLowerCase(),
    since,
    totals,
    vendors: rows,
  };
}

async function getAdminVendorEarningsDetail({
  vendorId,
  period = 'today',
} = {}) {
  const vendor = await Vendor.findById(vendorId);
  if (!vendor) throw new AppError('Vendor not found', 404);

  const summary = await getAdminVendorEarningsSummary({ period });
  const row =
    summary.vendors.find((entry) => entry.vendorId === String(vendor._id)) ||
    emptyVendorBucket(vendor);

  return {
    period: summary.period,
    since: summary.since,
    vendor: row,
  };
}

module.exports = {
  getAdminVendorEarningsSummary,
  getAdminVendorEarningsDetail,
};
