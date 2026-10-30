const Product = require('../models/Product');
const Order = require('../models/Order');
const AppError = require('../utils/AppError');
const {
  recordOrderDelivered,
  syncSubscriptionStatus,
  syncVendorSalesCounts,
  assertVendorCanReceiveNewOrdersAsync,
} = require('./billing.service');
const Vendor = require('../models/Vendor');

const ISSUE_STATUSES = [
  'cancelled',
  'return_requested',
  'returned',
  'exchange_requested',
  'exchanged',
];
const REQUEST_STATUSES = ['return_requested', 'exchange_requested'];
const FINAL_CLOSURE_STATUSES = ['cancelled', 'returned', 'exchanged'];

const VENDOR_STATUS_TRANSITIONS = {
  new: ['preparing', 'cancelled'],
  preparing: ['ready', 'cancelled'],
  ready: ['out_for_delivery', 'cancelled'],
  out_for_delivery: ['delivered', 'cancelled'],
  delivered: ['return_requested', 'exchange_requested'],
  cancelled: [],
  return_requested: ['returned'],
  returned: [],
  exchange_requested: ['exchanged'],
  exchanged: [],
};

const ADMIN_STATUS_TRANSITIONS = {
  ...VENDOR_STATUS_TRANSITIONS,
  out_for_delivery: ['delivered'],
};

function normalizeStatus(status) {
  const legacyMap = {
    pending: 'new',
    confirmed: 'preparing',
    completed: 'delivered',
    cancelled: 'cancelled',
  };
  return legacyMap[status] || status;
}

function getAllowedTransitions(currentStatus, actor = 'vendor') {
  const normalized = normalizeStatus(currentStatus);
  const table =
    actor === 'admin' ? ADMIN_STATUS_TRANSITIONS : VENDOR_STATUS_TRANSITIONS;
  return table[normalized] || [];
}

function requiresClosureReason(status) {
  const normalized = normalizeStatus(status);
  return normalized === 'cancelled' || REQUEST_STATUSES.includes(normalized);
}

function isIssueStatus(status) {
  return ISSUE_STATUSES.includes(normalizeStatus(status));
}

function isFinalClosureStatus(status) {
  return FINAL_CLOSURE_STATUSES.includes(normalizeStatus(status));
}

async function generateOrderNumber(vendorId) {
  const count = await Order.countDocuments({ vendorId });
  return `#LOC-${String(count + 1).padStart(5, '0')}`;
}

function buildLineItemFromProduct(product, quantity) {
  const qty = Math.max(1, Number(quantity) || 1);
  const unitPrice = Math.round(Number(product.price) || 0);
  const lineTotal = unitPrice * qty;
  const name =
    qty > 1 ? `${qty}x ${product.name}` : `1x ${product.name}`;

  return {
    productId: product._id,
    name,
    quantity: qty,
    unitPrice,
    lineTotal,
  };
}

async function resolveOrderItems(vendorId, itemsInput) {
  const resolved = [];

  for (const entry of itemsInput) {
    const product = await Product.findOne({
      _id: entry.productId,
      vendorId,
      isActive: true,
    });
    if (!product) {
      throw new AppError('One or more products were not found', 404);
    }
    resolved.push(buildLineItemFromProduct(product, entry.quantity));
  }

  return resolved;
}

function calculateTotalAmount(items, deliveryFee = 0) {
  const subtotal = items.reduce((sum, item) => sum + item.lineTotal, 0);
  return subtotal + Math.max(0, Number(deliveryFee) || 0);
}

function applyIssueFields(order, targetStatus, { closureReason, actor } = {}) {
  const normalized = normalizeStatus(targetStatus);

  if (requiresClosureReason(normalized)) {
    const reason = closureReason?.trim();
    if (!reason || reason.length < 3) {
      throw new AppError('A reason is required for this order status', 400);
    }
    order.closureReason = reason;
  }

  if (REQUEST_STATUSES.includes(normalized)) {
    order.issueRequestedAt = new Date();
    order.issueRequestedBy = actor || 'admin';
    order.closedAt = null;
    order.closedBy = null;
    return;
  }

  if (normalized === 'cancelled') {
    order.issueRequestedAt = null;
    order.issueRequestedBy = null;
    order.closedAt = new Date();
    order.closedBy = actor || 'vendor';
    return;
  }

  if (normalized === 'returned' || normalized === 'exchanged') {
    if (!order.closureReason?.trim()) {
      throw new AppError(
        'A request reason must exist before final approval',
        400
      );
    }
    order.closedAt = new Date();
    order.closedBy = actor || 'vendor';
  }
}

async function createVendorOrder(vendorOrId, payload) {
  let vendor =
    vendorOrId?._id || vendorOrId?.id
      ? vendorOrId
      : await Vendor.findById(vendorOrId);
  if (!vendor) throw new AppError('Vendor not found', 404);

  await syncSubscriptionStatus(vendor);
  vendor = await syncVendorSalesCounts(vendor);
  await assertVendorCanReceiveNewOrdersAsync(vendor);

  const vendorId = vendor._id;
  let items = [];
  let totalAmount = 0;
  let deliveryFee = Math.max(0, Number(payload.deliveryFee) || 0);

  if (payload.items?.length) {
    items = await resolveOrderItems(vendorId, payload.items);
    totalAmount = calculateTotalAmount(items, deliveryFee);
  } else if (payload.totalAmount !== undefined) {
    totalAmount = Math.max(0, Number(payload.totalAmount) || 0);
    items = [
      {
        productId: null,
        name: '1x Order item',
        quantity: 1,
        unitPrice: totalAmount,
        lineTotal: totalAmount,
      },
    ];
    deliveryFee = 0;
  } else {
    throw new AppError('Add at least one product to the order', 400);
  }

  const status = normalizeStatus(payload.status || 'new');
  const order = new Order({
    vendorId,
    orderNumber: await generateOrderNumber(vendorId),
    customerName: payload.customerName?.trim() || 'Customer',
    items,
    note: payload.note?.trim() || '',
    paymentMethod: payload.paymentMethod?.trim() || 'Paid via Lane Cart',
    deliveryFee,
    totalAmount,
    status,
    source: payload.items?.length ? 'admin' : 'legacy',
  });

  if (isIssueStatus(status)) {
    applyIssueFields(order, status, {
      closureReason: payload.closureReason,
      actor: payload.closedBy || 'admin',
    });
  }

  await order.save();

  if (status === 'delivered') {
    await recordOrderDelivered(vendorId, order);
  }

  return order;
}

async function listVendorOrders(vendorId, { status } = {}) {
  const filter = { vendorId };

  if (status) {
    const normalized = normalizeStatus(status);
    if (normalized === 'new') {
      filter.status = { $in: ['new', 'pending'] };
    } else if (normalized === 'preparing') {
      filter.status = { $in: ['preparing', 'confirmed'] };
    } else if (normalized === 'ready') {
      filter.status = { $in: ['ready', 'out_for_delivery'] };
    } else if (normalized === 'delivered') {
      filter.status = { $in: ['delivered', 'completed'] };
    } else if (normalized === 'issues') {
      filter.status = { $in: ISSUE_STATUSES };
    } else {
      filter.status = normalized;
    }
  }

  const orders = await Order.find(filter).sort({ createdAt: -1 });
  return orders.map((order) => order.toPublicJSON());
}

async function getVendorOrder(vendorId, orderId) {
  const order = await Order.findOne({ _id: orderId, vendorId });
  if (!order) throw new AppError('Order not found', 404);
  return order.toPublicJSON();
}

async function updateVendorOrderStatus(
  vendorId,
  orderId,
  nextStatus,
  { closureReason, closedBy = 'vendor' } = {}
) {
  const order = await Order.findOne({ _id: orderId, vendorId });
  if (!order) throw new AppError('Order not found', 404);

  const currentStatus = normalizeStatus(order.status);
  const targetStatus = normalizeStatus(nextStatus);

  if (currentStatus === targetStatus) {
    return order.toPublicJSON();
  }

  const allowed = getAllowedTransitions(currentStatus, closedBy);
  if (!allowed.includes(targetStatus)) {
    throw new AppError(
      `Cannot move order from ${currentStatus} to ${targetStatus}`,
      400
    );
  }

  if (isIssueStatus(targetStatus)) {
    applyIssueFields(order, targetStatus, {
      closureReason,
      actor: closedBy,
    });
  }

  order.status = targetStatus;
  await order.save();

  if (targetStatus === 'delivered') {
    await recordOrderDelivered(vendorId, order);
  }

  return order.toPublicJSON();
}

async function getVendorOrderStats(vendorId) {
  const startOfDay = new Date();
  startOfDay.setHours(0, 0, 0, 0);

  const startOfMonth = new Date();
  startOfMonth.setDate(1);
  startOfMonth.setHours(0, 0, 0, 0);

  const deliveredStatuses = ['delivered', 'completed'];
  const activeStatuses = [
    'new',
    'pending',
    'preparing',
    'confirmed',
    'ready',
    'out_for_delivery',
  ];

  const orders = await Order.find({ vendorId }).lean();

  const counts = {
    new: 0,
    preparing: 0,
    ready: 0,
    out_for_delivery: 0,
    delivered: 0,
    cancelled: 0,
    return_requested: 0,
    returned: 0,
    exchange_requested: 0,
    exchanged: 0,
    issues: 0,
  };

  let todayEarnings = 0;
  let monthlySales = 0;

  for (const order of orders) {
    const status = normalizeStatus(order.status);
    if (counts[status] !== undefined) counts[status] += 1;
    if (ISSUE_STATUSES.includes(status)) counts.issues += 1;

    if (deliveredStatuses.includes(order.status)) {
      const earnedAt = new Date(order.updatedAt || order.createdAt);
      if (earnedAt >= startOfMonth) {
        monthlySales += order.totalAmount || 0;
      }
      if (earnedAt >= startOfDay) {
        todayEarnings += order.totalAmount || 0;
      }
    }
  }

  const totalOrders = orders.filter(
    (order) => normalizeStatus(order.status) !== 'cancelled'
  ).length;

  return {
    totalOrders,
    monthlySales,
    todayEarnings,
    counts,
    activeOrders: orders.filter((order) =>
      activeStatuses.includes(order.status)
    ).length,
  };
}

async function listAllOrdersForAdmin({ status, limit = 80 } = {}) {
  const filter = {};
  if (status) {
    filter.status = normalizeStatus(status);
  }

  const orders = await Order.find(filter)
    .populate('vendorId', 'shopName shopId market ownerName mobile')
    .sort({ createdAt: -1 })
    .limit(Math.min(Number(limit) || 80, 200));

  return orders.map((order) => {
    const json = order.toPublicJSON();
    const vendor = order.vendorId;
    return {
      ...json,
      vendorId: vendor?._id?.toString?.() || order.vendorId?.toString?.() || null,
      shopName: vendor?.shopName || 'Unknown shop',
      shopId: vendor?.shopId || '—',
      market: vendor?.market || '—',
      ownerName: vendor?.ownerName || '—',
      vendorMobile: vendor?.mobile || '—',
    };
  });
}

async function getAllOrderStats() {
  const orders = await Order.find({}).select('status totalAmount createdAt').lean();
  const counts = {
    new: 0,
    preparing: 0,
    ready: 0,
    delivered: 0,
    cancelled: 0,
    exchange_requested: 0,
    exchanged: 0,
    other: 0,
  };

  let todayEarnings = 0;
  const startOfDay = new Date();
  startOfDay.setHours(0, 0, 0, 0);

  for (const order of orders) {
    const status = normalizeStatus(order.status);
    if (counts[status] !== undefined) counts[status] += 1;
    else counts.other += 1;

    if (
      ['delivered', 'exchanged'].includes(status) &&
      new Date(order.createdAt) >= startOfDay
    ) {
      todayEarnings += order.totalAmount || 0;
    }
  }

  return {
    total: orders.length,
    todayEarnings,
    counts,
    active:
      (counts.new || 0) +
      (counts.preparing || 0) +
      (counts.ready || 0) +
      (counts.exchange_requested || 0),
  };
}

module.exports = {
  createVendorOrder,
  listVendorOrders,
  getVendorOrder,
  updateVendorOrderStatus,
  getVendorOrderStats,
  listAllOrdersForAdmin,
  getAllOrderStats,
  normalizeStatus,
  requiresClosureReason,
  isIssueStatus,
  isFinalClosureStatus,
  getAllowedTransitions,
  ISSUE_STATUSES,
};
