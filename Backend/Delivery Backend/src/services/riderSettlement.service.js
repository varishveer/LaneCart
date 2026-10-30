const CartOrder = require('../models/CartOrder');
const Rider = require('../models/Rider');
const RiderSettlement = require('../models/RiderSettlement');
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

function orderCollectAmount(order) {
  const total = Number(order.totalAmount);
  if (Number.isFinite(total) && total > 0) return Math.round(total);
  const sub = Number(order.subtotal) || 0;
  const fee = Number(order.platformFee) || 0;
  return Math.round(sub + fee);
}

function isCashCollect(order) {
  const method = String(order.doorPayment?.method || order.paymentMethod || '')
    .toLowerCase()
    .trim();
  return method === 'cash' || method === 'cod';
}

function isUpiCollect(order) {
  const method = String(order.doorPayment?.method || order.paymentMethod || '')
    .toLowerCase()
    .trim();
  return method === 'online' || method === 'upi' || method === 'card';
}

function deliveredAtOf(order) {
  if (order.statusTimestamps?.deliveredAt) {
    return new Date(order.statusTimestamps.deliveredAt);
  }
  if (order.doorPayment?.collectedAt) {
    return new Date(order.doorPayment.collectedAt);
  }
  if (order.updatedAt) return new Date(order.updatedAt);
  return null;
}

function emptyBucket() {
  return {
    ordersCount: 0,
    cashCollected: 0,
    upiCollected: 0,
    moneyCollected: 0,
    moneyRemitted: 0,
    moneyPaid: 0,
    pendingDue: 0,
  };
}

function applyOrderToBucket(bucket, order) {
  const amount = orderCollectAmount(order);
  bucket.ordersCount += 1;
  if (isCashCollect(order)) {
    bucket.cashCollected += amount;
  } else if (isUpiCollect(order)) {
    bucket.upiCollected += amount;
  } else {
    // Delivered but door method unknown — count as cash held by rider.
    bucket.cashCollected += amount;
  }
  bucket.moneyCollected = bucket.cashCollected + bucket.upiCollected;
}

function applySettlementsToBucket(bucket, settlements) {
  for (const row of settlements) {
    const amount = Number(row.amount) || 0;
    if (row.type === 'remittance') bucket.moneyRemitted += amount;
    if (row.type === 'payout') bucket.moneyPaid += amount;
  }
  // Rider owes Lane Cart the cash they still hold (UPI already went to Lane Cart).
  bucket.pendingDue = Math.max(0, bucket.cashCollected - bucket.moneyRemitted);
  return bucket;
}

async function loadDeliveredOrdersForRiders({ riderIds, since } = {}) {
  const filter = {
    status: 'delivered',
    assignedRiderId: { $ne: null },
  };
  if (riderIds?.length) {
    filter.assignedRiderId = { $in: riderIds };
  }
  if (since) {
    filter.$or = [
      { 'statusTimestamps.deliveredAt': { $gte: since } },
      { 'doorPayment.collectedAt': { $gte: since } },
      { updatedAt: { $gte: since } },
    ];
  }
  return CartOrder.find(filter).sort({
    'statusTimestamps.deliveredAt': -1,
    updatedAt: -1,
  });
}

async function loadSettlements({ riderIds, since, type } = {}) {
  const filter = {};
  if (riderIds?.length) filter.riderId = { $in: riderIds };
  if (type) filter.type = type;
  if (since) filter.settledAt = { $gte: since };
  return RiderSettlement.find(filter).sort({ settledAt: -1 });
}

/**
 * Admin: per-rider collection + settlement rollup.
 */
async function getAdminRiderCollectionsSummary({ period = 'today' } = {}) {
  const now = new Date();
  const periodKey = String(period || 'today').toLowerCase();
  let since = startOfDay(now);
  if (periodKey === 'week') since = startOfWeek(now);
  else if (periodKey === 'month') since = startOfMonth(now);
  else if (periodKey === 'all') since = null;

  const riders = await Rider.find({
    status: { $in: ['active', 'suspended'] },
  }).sort({ fullName: 1 });

  const riderIds = riders.map((r) => r._id);
  const [orders, settlements, lifetimeOrders, lifetimeSettlements] =
    await Promise.all([
      loadDeliveredOrdersForRiders({ riderIds, since }),
      loadSettlements({ riderIds, since }),
      loadDeliveredOrdersForRiders({ riderIds }),
      loadSettlements({ riderIds }),
    ]);

  const byRider = new Map();
  for (const rider of riders) {
    byRider.set(String(rider._id), {
      riderId: String(rider._id),
      name: rider.fullName || '—',
      phone: rider.phone || '—',
      accountHolder: rider.accountHolder || '',
      bankName: rider.bankName || '',
      accountNumber: rider.accountNumber || '',
      ifsc: rider.ifsc || '',
      upiId: rider.upiId || '',
      payoutMode: rider.payoutMode || '',
      ...emptyBucket(),
      recentOrders: [],
    });
  }

  for (const order of orders) {
    const id = order.assignedRiderId ? String(order.assignedRiderId) : null;
    if (!id || !byRider.has(id)) continue;
    const bucket = byRider.get(id);
    applyOrderToBucket(bucket, order);
    if (bucket.recentOrders.length < 8) {
      bucket.recentOrders.push({
        orderId: order.orderNumber || String(order._id),
        amount: orderCollectAmount(order),
        method: isCashCollect(order)
          ? 'cash'
          : isUpiCollect(order)
            ? 'upi'
            : 'unknown',
        deliveredAt: deliveredAtOf(order),
      });
    }
  }

  const settlementsByRider = new Map();
  for (const row of settlements) {
    const id = String(row.riderId);
    if (!settlementsByRider.has(id)) settlementsByRider.set(id, []);
    settlementsByRider.get(id).push(row);
  }

  const lifetimeByRider = new Map();
  for (const rider of riders) {
    lifetimeByRider.set(String(rider._id), emptyBucket());
  }
  for (const order of lifetimeOrders) {
    const id = order.assignedRiderId ? String(order.assignedRiderId) : null;
    if (!id || !lifetimeByRider.has(id)) continue;
    applyOrderToBucket(lifetimeByRider.get(id), order);
  }
  const lifetimeSettlementsByRider = new Map();
  for (const row of lifetimeSettlements) {
    const id = String(row.riderId);
    if (!lifetimeSettlementsByRider.has(id)) {
      lifetimeSettlementsByRider.set(id, []);
    }
    lifetimeSettlementsByRider.get(id).push(row);
  }

  const ridersOut = [];
  let totals = emptyBucket();

  for (const rider of riders) {
    const id = String(rider._id);
    const bucket = byRider.get(id);
    applySettlementsToBucket(bucket, settlementsByRider.get(id) || []);

    const life = lifetimeByRider.get(id);
    applySettlementsToBucket(life, lifetimeSettlementsByRider.get(id) || []);
    // Always show cash still held by rider (not period-scoped).
    bucket.pendingDue = life.pendingDue;
    bucket.settled = life.pendingDue <= 0;
    // Lifetime payout total is more useful than period-only for "paid to rider".
    if (periodKey !== 'all') {
      bucket.moneyPaidLifetime = life.moneyPaid;
      bucket.moneyRemittedLifetime = life.moneyRemitted;
    }

    ridersOut.push(bucket);
    totals.ordersCount += bucket.ordersCount;
    totals.cashCollected += bucket.cashCollected;
    totals.upiCollected += bucket.upiCollected;
    totals.moneyCollected += bucket.moneyCollected;
    totals.moneyRemitted += bucket.moneyRemitted;
    totals.moneyPaid += bucket.moneyPaid;
    totals.pendingDue += bucket.pendingDue;
  }

  // Prefer riders with activity first.
  ridersOut.sort((a, b) => {
    const score = (row) =>
      row.ordersCount * 1000 + row.moneyCollected + row.pendingDue;
    return score(b) - score(a);
  });

  return {
    period: periodKey,
    since,
    totals,
    riders: ridersOut,
  };
}

/**
 * Rider app: own collections + remittance / payout status.
 */
async function getRiderCollectionsSummary({ riderId }) {
  const now = new Date();
  const todayStart = startOfDay(now);
  const weekStart = startOfWeek(now);
  const monthStart = startOfMonth(now);

  const [orders, settlements] = await Promise.all([
    loadDeliveredOrdersForRiders({
      riderIds: [riderId],
      since: monthStart,
    }),
    loadSettlements({ riderIds: [riderId], since: monthStart }),
  ]);

  const today = emptyBucket();
  const week = emptyBucket();
  const month = emptyBucket();
  const todayOrders = [];
  const yesterdayOrders = [];
  const weekOrders = [];
  const monthOrders = [];
  const yesterdayStart = new Date(todayStart);
  yesterdayStart.setDate(yesterdayStart.getDate() - 1);

  function mapOrderRow(order, at) {
    return {
      orderId: order.orderNumber || String(order._id),
      amount: orderCollectAmount(order),
      method: isCashCollect(order)
        ? 'cash'
        : isUpiCollect(order)
          ? 'upi'
          : 'unknown',
      deliveredAt: at,
      customerName: order.customerName || '',
    };
  }

  for (const order of orders) {
    const at = deliveredAtOf(order);
    applyOrderToBucket(month, order);
    monthOrders.push(mapOrderRow(order, at));
    if (at && at >= weekStart) {
      applyOrderToBucket(week, order);
      weekOrders.push(mapOrderRow(order, at));
    }
    if (at && at >= todayStart) {
      applyOrderToBucket(today, order);
      todayOrders.push(mapOrderRow(order, at));
    } else if (at && at >= yesterdayStart && at < todayStart) {
      yesterdayOrders.push(mapOrderRow(order, at));
    }
  }

  const todaySettlements = [];
  const monthSettlements = [];
  for (const row of settlements) {
    const at = row.settledAt ? new Date(row.settledAt) : null;
    monthSettlements.push(row);
    if (at && at >= todayStart) todaySettlements.push(row);
  }

  applySettlementsToBucket(today, todaySettlements);
  applySettlementsToBucket(
    week,
    settlements.filter((row) => {
      const at = row.settledAt ? new Date(row.settledAt) : null;
      return at && at >= weekStart;
    })
  );
  applySettlementsToBucket(month, monthSettlements);

  // Lifetime remittance/payout for clearer "due" (cash still held).
  const lifetimeSettlements = await loadSettlements({ riderIds: [riderId] });
  const lifetimeOrders = await loadDeliveredOrdersForRiders({
    riderIds: [riderId],
  });
  const lifetime = emptyBucket();
  const cashHeldOrders = [];
  for (const order of lifetimeOrders) {
    applyOrderToBucket(lifetime, order);
    if (isCashCollect(order) || (!isUpiCollect(order) && !isCashCollect(order))) {
      // Cash (or unknown → treated as cash held) for due ledger.
      if (!isUpiCollect(order)) {
        cashHeldOrders.push(mapOrderRow(order, deliveredAtOf(order)));
      }
    }
  }
  applySettlementsToBucket(lifetime, lifetimeSettlements);

  const mapSettlement = (row) => row.toPublicJSON();
  const remittanceSettlements = lifetimeSettlements
    .filter((row) => row.type === 'remittance')
    .slice(0, 50)
    .map(mapSettlement);
  const payoutSettlements = lifetimeSettlements
    .filter((row) => row.type === 'payout')
    .slice(0, 50)
    .map(mapSettlement);

  return {
    today: {
      ...today,
      // Due should reflect cash still with rider overall, not just today's remits.
      pendingDue: lifetime.pendingDue,
      cashCollected: today.cashCollected,
      upiCollected: today.upiCollected,
      moneyCollected: today.moneyCollected,
      ordersCount: today.ordersCount,
    },
    week,
    month,
    lifetime,
    todayOrders,
    yesterdayOrders,
    weekOrders,
    monthOrders,
    cashHeldOrders: cashHeldOrders.slice(0, 100),
    remittanceSettlements,
    payoutSettlements,
    recentSettlements: lifetimeSettlements.slice(0, 20).map(mapSettlement),
  };
}

async function recordRiderSettlement({
  riderId,
  type,
  amount,
  note,
  adminId,
  settledAt,
}) {
  const rider = await Rider.findById(riderId);
  if (!rider) throw new AppError('Rider not found', 404);

  const kind = String(type || '').toLowerCase();
  if (!['remittance', 'payout'].includes(kind)) {
    throw new AppError('type must be remittance or payout', 400);
  }

  const value = Math.round(Number(amount) || 0);
  if (value <= 0) throw new AppError('amount must be greater than 0', 400);

  const doc = await RiderSettlement.create({
    riderId: rider._id,
    type: kind,
    amount: value,
    note: String(note || '').trim(),
    recordedBy: adminId || null,
    settledAt: settledAt ? new Date(settledAt) : new Date(),
  });

  return doc.toPublicJSON();
}

async function listRiderSettlementsForAdmin({ riderId, limit = 50 } = {}) {
  const filter = {};
  if (riderId) filter.riderId = riderId;
  const rows = await RiderSettlement.find(filter)
    .sort({ settledAt: -1 })
    .limit(Math.min(200, Number(limit) || 50));
  return rows.map((row) => row.toPublicJSON());
}

async function getMonthlyPaidToRidersHistory({ months = 12 } = {}) {
  const count = Math.max(1, Math.min(24, Number(months) || 12));
  const now = new Date();
  const monthList = [];
  for (let offset = count - 1; offset >= 0; offset -= 1) {
    const start = new Date(now.getFullYear(), now.getMonth() - offset, 1);
    const key = `${start.getFullYear()}-${String(start.getMonth() + 1).padStart(2, '0')}`;
    monthList.push({
      key,
      label: start.toLocaleString('en-IN', {
        month: 'short',
        year: 'numeric',
        timeZone: 'Asia/Kolkata',
      }),
      isCurrent: offset === 0,
    });
  }
  const rangeStart = new Date(
    now.getFullYear(),
    now.getMonth() - (count - 1),
    1
  );

  const rows = await RiderSettlement.aggregate([
    {
      $match: {
        type: 'payout',
        settledAt: { $gte: rangeStart },
      },
    },
    {
      $group: {
        _id: {
          $dateToString: {
            format: '%Y-%m',
            date: '$settledAt',
            timezone: 'Asia/Kolkata',
          },
        },
        paidToRiders: { $sum: '$amount' },
      },
    },
  ]);

  const byKey = Object.fromEntries(
    rows.map((row) => [row._id, Math.round(row.paidToRiders || 0)])
  );

  return monthList.map((month) => ({
    ...month,
    paidToRiders: byKey[month.key] || 0,
  }));
}

module.exports = {
  getAdminRiderCollectionsSummary,
  getRiderCollectionsSummary,
  recordRiderSettlement,
  listRiderSettlementsForAdmin,
  getMonthlyPaidToRidersHistory,
};
