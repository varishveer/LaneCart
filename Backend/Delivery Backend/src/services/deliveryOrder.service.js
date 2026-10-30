const CartOrder = require('../models/CartOrder');
const Rider = require('../models/Rider');
const AppError = require('../utils/AppError');
const env = require('../config/env');
const mongoose = require('mongoose');

/** Shared Mongo vendors collection — used only to stamp pickup contact. */
function getVendorModel() {
  if (mongoose.models.Vendor) return mongoose.models.Vendor;
  return mongoose.model(
    'Vendor',
    new mongoose.Schema(
      {
        shopId: String,
        shopName: String,
        mobile: String,
        location: String,
        market: String,
      },
      { collection: 'vendors', strict: false }
    )
  );
}

async function stampVendorPickupOnOrder(order) {
  if (!order) return;

  const vendorIds = [
    ...new Set(
      (order.items || [])
        .map((item) => String(item.vendorId || '').trim())
        .filter(Boolean)
    ),
  ];

  let vendor = null;
  if (vendorIds.length) {
    try {
      const Vendor = getVendorModel();
      vendor =
        (await Vendor.findById(vendorIds[0])
          .select('shopName mobile location market shopId')
          .lean()) ||
        (await Vendor.findOne({ shopId: vendorIds[0].toUpperCase() })
          .select('shopName mobile location market shopId')
          .lean());
    } catch (_) {
      vendor = null;
    }
  }

  if (vendor) {
    order.vendorPhone = String(vendor.mobile || '').trim();
    const addressParts = [
      vendor.shopName,
      vendor.location,
      vendor.market || order.market,
    ].filter((part) => String(part || '').trim());
    order.vendorAddress =
      addressParts.join(', ') || order.market || 'Pickup point';
    return;
  }

  const first = (order.items || [])[0];
  const shopName = String(first?.shopName || '').trim();
  if (!String(order.vendorAddress || '').trim()) {
    order.vendorAddress =
      [shopName, order.market].filter((part) => String(part || '').trim()).join(
        ', '
      ) ||
      order.market ||
      'Pickup point';
  }
}

function resolveRiderEarning(order) {
  const existing = Number(order.riderEarning);
  if (Number.isFinite(existing) && existing > 0) return Math.round(existing);

  const other = Number(order.otherCharges);
  if (Number.isFinite(other) && other > 0) return Math.round(other);

  return Math.round(env.defaultRiderEarning);
}

function startOfDay(date = new Date()) {
  const d = new Date(date);
  d.setHours(0, 0, 0, 0);
  return d;
}

function startOfWeek(date = new Date()) {
  const d = startOfDay(date);
  const day = d.getDay(); // 0 Sun
  const diff = day === 0 ? 6 : day - 1; // Monday start
  d.setDate(d.getDate() - diff);
  return d;
}

function startOfMonth(date = new Date()) {
  return new Date(date.getFullYear(), date.getMonth(), 1);
}

function monthsAgoStart(months = 3) {
  const now = new Date();
  return new Date(now.getFullYear(), now.getMonth() - (months - 1), 1);
}

function routeLabel(order) {
  const pickup = order.market || order.vendorAddress || 'Pickup';
  const drop = order.deliveryAddress || 'Drop';
  const shortDrop =
    String(drop).length > 40 ? `${String(drop).slice(0, 37)}…` : drop;
  return `${pickup} → ${shortDrop}`;
}

/**
 * Available pool: offer-open orders (normally OFD; admin may open earlier).
 */
async function listAvailableOffersForRider({ riderId, limit = 50 } = {}) {
  const filter = {
    deliveryOfferOpen: true,
    $and: [
      {
        $or: [
          { assignedRiderId: null },
          { assignedRiderId: { $exists: false } },
        ],
      },
    ],
    status: { $in: ['confirming', 'out_for_delivery'] },
  };
  if (riderId) {
    filter.declinedByRiderIds = { $nin: [riderId] };
  }

  const rows = await CartOrder.find(filter)
    .sort({ updatedAt: -1 })
    .limit(Math.min(100, Number(limit) || 50));

  return rows
    .filter((row) => !row.assignedRiderId)
    .map((row) => row.toPublicJSON());
}

async function listAssignedOrdersForRider({ riderId, limit = 50 } = {}) {
  const active = await CartOrder.find({
    assignedRiderId: riderId,
    status: { $in: ['confirming', 'out_for_delivery'] },
  })
    .sort({ updatedAt: -1 })
    .limit(Math.min(100, Number(limit) || 50));

  const pendingPayment = await CartOrder.find({
    assignedRiderId: riderId,
    status: 'delivered',
    paymentStatus: { $ne: 'paid' },
    $or: [
      { 'doorPayment.collectedAt': null },
      { 'doorPayment.collectedAt': { $exists: false } },
    ],
  })
    .sort({ updatedAt: -1 })
    .limit(Math.min(50, Number(limit) || 50));

  const byId = new Map();
  for (const row of [...active, ...pendingPayment]) {
    byId.set(String(row._id), row.toPublicJSON());
  }
  return [...byId.values()];
}

async function listDeliveredForRider({
  riderId,
  since,
  limit = 100,
} = {}) {
  const filter = {
    status: 'delivered',
    // Fully completed only — pending door collection stays in Active (mine).
    $and: [
      {
        $or: [
          { 'doorPayment.collectedAt': { $ne: null } },
          { paymentStatus: 'paid' },
        ],
      },
    ],
  };
  if (riderId) filter.assignedRiderId = riderId;
  if (since) {
    filter.$and.push({
      $or: [
        { 'statusTimestamps.deliveredAt': { $gte: since } },
        {
          $and: [
            {
              $or: [
                { 'statusTimestamps.deliveredAt': null },
                { 'statusTimestamps.deliveredAt': { $exists: false } },
              ],
            },
            { updatedAt: { $gte: since } },
          ],
        },
      ],
    });
  }

  const rows = await CartOrder.find(filter)
    .sort({ 'statusTimestamps.deliveredAt': -1, updatedAt: -1 })
    .limit(Math.min(200, Number(limit) || 100));

  return rows.map((row) => row.toPublicJSON());
}

async function listCartOrdersForRider({
  rider,
  status,
  scope,
  limit = 50,
  since,
} = {}) {
  const riderId = rider?._id;

  if (scope === 'available') {
    return listAvailableOffersForRider({ riderId, limit });
  }
  if (scope === 'mine') {
    return listAssignedOrdersForRider({ riderId, limit });
  }
  if (scope === 'history') {
    const sinceDate = since
      ? new Date(since)
      : monthsAgoStart(3);
    return listDeliveredForRider({
      riderId,
      since: Number.isNaN(sinceDate.getTime()) ? monthsAgoStart(3) : sinceDate,
      limit: Math.min(200, Number(limit) || 100),
    });
  }

  if (status === 'delivered') {
    return listDeliveredForRider({
      riderId,
      since: since ? new Date(since) : undefined,
      limit,
    });
  }

  if (status === 'out_for_delivery') {
    const [available, mine] = await Promise.all([
      listAvailableOffersForRider({ riderId, limit }),
      listAssignedOrdersForRider({ riderId, limit }),
    ]);
    const byId = new Map();
    for (const row of [...available, ...mine]) {
      byId.set(row.id, row);
    }
    return [...byId.values()];
  }

  if (status) {
    const rows = await CartOrder.find({ status: String(status).trim() })
      .sort({ updatedAt: -1 })
      .limit(Math.min(100, Number(limit) || 50));
    return rows.map((row) => row.toPublicJSON());
  }

  const [available, mine] = await Promise.all([
    listAvailableOffersForRider({ riderId, limit }),
    listAssignedOrdersForRider({ riderId, limit }),
  ]);
  const byId = new Map();
  for (const row of [...available, ...mine]) {
    byId.set(row.id, row);
  }
  return [...byId.values()];
}

/**
 * Soft-decline: hide from this rider only; pool stays open for others.
 */
async function rejectCartOrderOfferByRider({ rider, orderId }) {
  const order = await CartOrder.findById(orderId);
  if (!order) throw new AppError('Order not found', 404);

  if (
    order.assignedRiderId &&
    String(order.assignedRiderId) === String(rider._id)
  ) {
    throw new AppError('You already accepted this order', 400);
  }
  if (!order.deliveryOfferOpen) {
    throw new AppError('Order is no longer available', 409);
  }

  const already = (order.declinedByRiderIds || []).some(
    (id) => String(id) === String(rider._id)
  );
  if (!already) {
    order.declinedByRiderIds = [
      ...(order.declinedByRiderIds || []),
      rider._id,
    ];
    await order.save();
  }

  return { orderId: order._id.toString() };
}

/**
 * First rider to accept wins (atomic).
 */
async function acceptCartOrderByRider({ rider, orderId }) {
  if (rider.status !== 'active') {
    throw new AppError('Only approved riders can accept orders', 403);
  }
  if (!rider.isOnline) {
    throw new AppError('Go online to accept delivery orders', 400);
  }

  const now = new Date();
  const updated = await CartOrder.findOneAndUpdate(
    {
      _id: orderId,
      deliveryOfferOpen: true,
      $or: [{ assignedRiderId: null }, { assignedRiderId: { $exists: false } }],
      status: { $in: ['confirming', 'out_for_delivery'] },
      declinedByRiderIds: { $nin: [rider._id] },
    },
    {
      $set: {
        assignedRiderId: rider._id,
        assignedRiderName: rider.fullName || 'Rider',
        assignedRiderPhone: rider.phone || '',
        riderAcceptedAt: now,
        deliveryOfferOpen: false,
        status: 'out_for_delivery',
        'statusTimestamps.outForDeliveryAt': now,
        statusUpdatedBy: {
          role: 'rider',
          id: String(rider._id),
          name: rider.fullName || 'Rider',
          at: now,
        },
      },
    },
    { new: true }
  );

  if (!updated) {
    const existing = await CartOrder.findById(orderId);
    if (!existing) throw new AppError('Order not found', 404);
    if (
      existing.assignedRiderId &&
      String(existing.assignedRiderId) === String(rider._id)
    ) {
      return existing.toPublicJSON();
    }
    throw new AppError(
      'Order already taken by another rider or no longer available',
      409
    );
  }

  return updated.toPublicJSON();
}

async function markCartOrderPickedByRider({ rider, orderId }) {
  const order = await CartOrder.findById(orderId);
  if (!order) throw new AppError('Order not found', 404);

  if (order.status === 'cancelled' || order.status === 'delivered') {
    throw new AppError('Order is already closed', 400);
  }
  if (
    !order.assignedRiderId ||
    String(order.assignedRiderId) !== String(rider._id)
  ) {
    throw new AppError('Only the assigned rider can mark this order picked', 403);
  }
  if (order.riderPickedAt) {
    return order.toPublicJSON();
  }

  order.riderPickedAt = new Date();
  if (order.status === 'confirming') {
    order.status = 'out_for_delivery';
    order.stampStatus('out_for_delivery', {
      role: 'rider',
      id: String(rider._id),
      name: rider.fullName || 'Rider',
    });
  } else {
    order.statusUpdatedBy = {
      role: 'rider',
      id: String(rider._id),
      name: rider.fullName || 'Rider',
      at: new Date(),
    };
  }
  await order.save();
  return order.toPublicJSON();
}

async function markCartOrderDeliveredByRider({
  rider,
  orderId,
  proofImageUrl,
  latitude,
  longitude,
}) {
  const order = await CartOrder.findById(orderId);
  if (!order) throw new AppError('Order not found', 404);

  if (order.status === 'cancelled') {
    throw new AppError('Cancelled orders cannot be delivered', 400);
  }
  if (order.status === 'delivered') {
    return order.toPublicJSON();
  }
  if (
    !order.assignedRiderId ||
    String(order.assignedRiderId) !== String(rider._id)
  ) {
    throw new AppError('Only the assigned rider can deliver this order', 403);
  }
  if (!order.riderPickedAt) {
    throw new AppError('Mark order as picked before delivering', 400);
  }
  if (!proofImageUrl) {
    throw new AppError('Delivery proof photo is required', 400);
  }
  const lat = Number(latitude);
  const lng = Number(longitude);
  if (!Number.isFinite(lat) || !Number.isFinite(lng)) {
    throw new AppError('Delivery location (latitude/longitude) is required', 400);
  }

  const now = new Date();
  order.deliveryProof = {
    imageUrl: proofImageUrl,
    latitude: lat,
    longitude: lng,
    capturedAt: now,
  };
  order.deliveryOfferOpen = false;
  // Riders are not paid per-order. Collection (cash/UPI) is tracked via doorPayment.
  order.riderEarning = 0;
  order.status = 'delivered';
  order.stampStatus('delivered', {
    role: 'rider',
    id: String(rider._id),
    name: rider.fullName || rider.name || 'Rider',
  });
  await order.save();
  return order.toPublicJSON();
}

const UNABLE_DELIVER_REASONS = new Set([
  'customer_unavailable',
  'wrong_address',
  'customer_refused',
  'unreachable',
  'other',
]);

/**
 * Rider cannot complete delivery — release order back to offer pool.
 * Does not cancel the order; other riders (or admin) can take it again.
 */
async function reportUnableToDeliverByRider({
  rider,
  orderId,
  reason,
  note = '',
}) {
  const order = await CartOrder.findById(orderId);
  if (!order) throw new AppError('Order not found', 404);

  if (order.status === 'cancelled' || order.status === 'delivered') {
    throw new AppError('Closed orders cannot report delivery failure', 400);
  }
  if (
    !order.assignedRiderId ||
    String(order.assignedRiderId) !== String(rider._id)
  ) {
    throw new AppError(
      'Only the assigned rider can report unable to deliver',
      403
    );
  }

  const reasonKey = String(reason || '')
    .trim()
    .toLowerCase();
  if (!UNABLE_DELIVER_REASONS.has(reasonKey)) {
    throw new AppError(
      'Select a valid reason: customer_unavailable, wrong_address, customer_refused, unreachable, other',
      400
    );
  }

  const attemptNote = String(note || '').trim().slice(0, 300);
  if (reasonKey === 'other' && !attemptNote) {
    throw new AppError('Please add a short note for Other', 400);
  }

  if (!Array.isArray(order.deliveryAttempts)) {
    order.deliveryAttempts = [];
  }
  order.deliveryAttempts.push({
    riderId: rider._id,
    riderName: rider.fullName || 'Rider',
    reason: reasonKey,
    note: attemptNote,
    hadPicked: !!order.riderPickedAt,
    at: new Date(),
  });
  order.lastDeliveryFailureReason = reasonKey;
  order.markModified('deliveryAttempts');

  // Soft-decline so this rider does not immediately re-get the same offer.
  const declined = new Set(
    (order.declinedByRiderIds || []).map((id) => String(id))
  );
  declined.add(String(rider._id));
  order.declinedByRiderIds = [...declined];

  order.assignedRiderId = null;
  order.assignedRiderName = '';
  order.assignedRiderPhone = '';
  order.riderAcceptedAt = null;
  order.riderPickedAt = null;
  order.deliveryOfferOpen = true;
  await stampVendorPickupOnOrder(order);
  order.statusUpdatedBy = {
    role: 'rider',
    id: String(rider._id),
    name: rider.fullName || 'Rider',
    at: new Date(),
  };

  await order.save();
  return order.toPublicJSON();
}

function buildDoorUpiQrPayload({ upiId, payeeName, amount, note }) {
  const amountStr = Number(amount).toFixed(2);
  const params = [
    `pa=${encodeURIComponent(upiId.trim())}`,
    `pn=${encodeURIComponent(payeeName.trim())}`,
    `am=${amountStr}`,
    `mam=${amountStr}`,
    'cu=INR',
    `tn=${encodeURIComponent(String(note || 'Lane Cart order').trim())}`,
  ];
  return `upi://pay?${params.join('&')}`;
}

function assertAssignedRider(order, rider) {
  if (
    !order.assignedRiderId ||
    String(order.assignedRiderId) !== String(rider._id)
  ) {
    throw new AppError('Only the assigned rider can manage this order', 403);
  }
}

async function getDoorPaymentPreview({ rider, orderId }) {
  const order = await CartOrder.findById(orderId);
  if (!order) throw new AppError('Order not found', 404);
  assertAssignedRider(order, rider);

  if (order.status === 'cancelled') {
    throw new AppError('Order was cancelled', 400);
  }
  if (order.status !== 'delivered') {
    throw new AppError('Mark delivered with proof before collecting payment', 400);
  }

  const amount = Math.max(
    0,
    Number(
      order.totalAmount != null
        ? order.totalAmount
        : (order.subtotal || 0) +
            (order.platformFee || 0) +
            (order.otherCharges || 0)
    ) || 0
  );
  const upiId = env.payment?.upiId || '';
  const payeeName = env.payment?.payeeName || 'UZAIF Khan';
  if (!upiId) {
    throw new AppError('Lane Cart UPI is not configured', 503);
  }

  const collected = !!order.doorPayment?.collectedAt;
  return {
    orderId: order._id.toString(),
    orderNumber: order.orderNumber,
    amount,
    amountLabel: `₹${Math.round(amount)}`,
    upiId,
    payeeName,
    qrPayload: buildDoorUpiQrPayload({
      upiId,
      payeeName,
      amount,
      note: `Lane Cart ${order.orderNumber || ''}`.trim(),
    }),
    collected,
    method: order.doorPayment?.method || '',
    collectedAt: order.doorPayment?.collectedAt || null,
  };
}

async function confirmDoorPaymentByRider({
  rider,
  orderId,
  method,
  proofImageUrl = '',
}) {
  const mode = String(method || '').trim().toLowerCase();
  if (!['cash', 'online'].includes(mode)) {
    throw new AppError('method must be cash or online', 400);
  }

  const order = await CartOrder.findById(orderId);
  if (!order) throw new AppError('Order not found', 404);
  assertAssignedRider(order, rider);

  if (order.status === 'cancelled') {
    throw new AppError('Order was cancelled', 400);
  }
  if (order.status !== 'delivered') {
    throw new AppError('Mark delivered with proof before collecting payment', 400);
  }
  if (order.doorPayment?.collectedAt) {
    return order.toPublicJSON();
  }

  const proof = String(proofImageUrl || '').trim();
  if (mode === 'online' && !proof) {
    throw new AppError(
      'Upload a payment proof photo (UPI / bank screenshot) for online collection',
      400
    );
  }

  const now = new Date();
  order.doorPayment = {
    method: mode,
    collectedAt: now,
    collectedByRiderId: rider._id,
    proofImageUrl: mode === 'online' ? proof : '',
  };
  order.paymentStatus = 'paid';
  if (mode === 'cash') {
    order.paymentMethod = 'cod';
    order.paymentDetail = 'Cash collected by rider at door';
  } else {
    order.paymentMethod = 'upi';
    order.paymentDetail =
      'Online paid to Lane Cart UPI (rider confirmed with proof photo)';
  }
  order.statusUpdatedBy = {
    role: 'rider',
    id: String(rider._id),
    name: rider.fullName || 'Rider',
    at: now,
  };
  order.markModified('doorPayment');
  await order.save();
  return order.toPublicJSON();
}

async function setRiderOnlinePresence({ rider, isOnline }) {
  if (rider.status !== 'active' && isOnline) {
    throw new AppError('Only approved riders can go online', 403);
  }
  const online = !!isOnline;
  rider.isOnline = online;
  rider.lastOnlineAt = new Date();
  await rider.save();
  return {
    isOnline: rider.isOnline,
    lastOnlineAt: rider.lastOnlineAt,
  };
}

async function getRiderEarnings({ riderId }) {
  const {
    getRiderCollectionsSummary,
  } = require('./riderSettlement.service');
  return getRiderCollectionsSummary({ riderId });
}

async function listDeliveryOrdersForAdmin({ status, limit = 50 } = {}) {
  const filter = {};
  if (status && status !== 'all') {
    if (status === 'open_offers') {
      filter.deliveryOfferOpen = true;
      filter.$or = [
        { assignedRiderId: null },
        { assignedRiderId: { $exists: false } },
      ];
      filter.status = { $in: ['confirming', 'out_for_delivery'] };
    } else {
      filter.status = String(status).trim();
    }
  } else {
    filter.status = {
      $in: ['out_for_delivery', 'delivered', 'confirming', 'placed'],
    };
  }

  const rows = await CartOrder.find(filter)
    .sort({ updatedAt: -1 })
    .limit(Math.min(200, Number(limit) || 50));

  return rows.map((row) => row.toPublicJSON());
}

async function assignCartOrderToRider({
  orderId,
  riderId,
  admin,
}) {
  if (!riderId) throw new AppError('riderId is required', 400);
  const rider = await Rider.findById(riderId);
  if (!rider) throw new AppError('Rider not found', 404);
  if (rider.status !== 'active') {
    throw new AppError('Only active riders can be assigned', 400);
  }

  const order = await CartOrder.findById(orderId);
  if (!order) throw new AppError('Order not found', 404);
  if (order.status === 'delivered' || order.status === 'cancelled') {
    throw new AppError('Closed orders cannot be assigned', 400);
  }

  const now = new Date();
  order.assignedRiderId = rider._id;
  order.assignedRiderName = rider.fullName || 'Rider';
  order.assignedRiderPhone = rider.phone || '';
  order.riderAcceptedAt = now;
  order.deliveryOfferOpen = false;
  if (order.status === 'placed' || order.status === 'confirming') {
    order.status = 'out_for_delivery';
    order.stampStatus('out_for_delivery', {
      role: 'admin',
      id: admin?._id ? String(admin._id) : '',
      name: admin?.name || admin?.email || 'Admin',
    });
  } else {
    order.statusUpdatedBy = {
      role: 'admin',
      id: admin?._id ? String(admin._id) : '',
      name: admin?.name || admin?.email || 'Admin',
      at: now,
    };
  }
  await order.save();
  return order.toPublicJSON();
}

async function unassignCartOrder({ orderId, reopenOffer = true, admin }) {
  const order = await CartOrder.findById(orderId);
  if (!order) throw new AppError('Order not found', 404);
  if (order.status === 'delivered' || order.status === 'cancelled') {
    throw new AppError('Closed orders cannot be unassigned', 400);
  }

  order.assignedRiderId = null;
  order.assignedRiderName = '';
  order.assignedRiderPhone = '';
  order.riderAcceptedAt = null;
  order.riderPickedAt = null;
  order.deliveryOfferOpen = !!reopenOffer;
  if (order.deliveryOfferOpen) {
    await stampVendorPickupOnOrder(order);
  }
  order.statusUpdatedBy = {
    role: 'admin',
    id: admin?._id ? String(admin._id) : '',
    name: admin?.name || admin?.email || 'Admin',
    at: new Date(),
  };
  await order.save();
  return order.toPublicJSON();
}

async function openDeliveryOffer({ orderId, admin }) {
  const order = await CartOrder.findById(orderId);
  if (!order) throw new AppError('Order not found', 404);
  if (order.status === 'delivered' || order.status === 'cancelled') {
    throw new AppError('Closed orders cannot open for delivery', 400);
  }
  if (order.assignedRiderId) {
    throw new AppError('Unassign rider before opening offer pool', 400);
  }

  if (order.status === 'placed') {
    order.status = 'confirming';
    order.stampStatus('confirming', {
      role: 'admin',
      id: admin?._id ? String(admin._id) : '',
      name: admin?.name || admin?.email || 'Admin',
    });
  }
  order.deliveryOfferOpen = true;
  order.declinedByRiderIds = [];
  await stampVendorPickupOnOrder(order);
  await order.save();
  return order.toPublicJSON();
}

async function getDeliveryOverview() {
  const RiderSettlement = require('../models/RiderSettlement');
  const dayStart = startOfDay();
  const [
    pendingRiders,
    activeRiders,
    onlineRiders,
    suspendedRiders,
    outForDelivery,
    openOffers,
    deliveredToday,
    deliveredTodayRows,
    riderPayoutAgg,
  ] = await Promise.all([
    Rider.countDocuments({ status: 'pending' }),
    Rider.countDocuments({ status: 'active' }),
    Rider.countDocuments({ status: 'active', isOnline: true }),
    Rider.countDocuments({ status: 'suspended' }),
    CartOrder.countDocuments({ status: 'out_for_delivery' }),
    CartOrder.countDocuments({
      deliveryOfferOpen: true,
      $or: [{ assignedRiderId: null }, { assignedRiderId: { $exists: false } }],
    }),
    CartOrder.countDocuments({
      status: 'delivered',
      'statusTimestamps.deliveredAt': {
        $gte: dayStart,
      },
    }),
    CartOrder.find({
      status: 'delivered',
      'statusTimestamps.deliveredAt': { $gte: dayStart },
    }).select('totalAmount subtotal platformFee doorPayment paymentMethod'),
    RiderSettlement.aggregate([
      {
        $match: {
          type: 'payout',
          settledAt: { $gte: dayStart },
        },
      },
      {
        $group: {
          _id: null,
          total: { $sum: '$amount' },
        },
      },
    ]),
  ]);

  let cashCollectedToday = 0;
  let upiCollectedToday = 0;
  for (const row of deliveredTodayRows) {
    const total = Number(row.totalAmount);
    const amount = Math.round(
      Number.isFinite(total) && total > 0
        ? total
        : (Number(row.subtotal) || 0) + (Number(row.platformFee) || 0)
    );
    const method = String(
      row.doorPayment?.method || row.paymentMethod || ''
    ).toLowerCase();
    if (method === 'online' || method === 'upi' || method === 'card') {
      upiCollectedToday += amount;
    } else {
      cashCollectedToday += amount;
    }
  }

  const paidToRidersToday = Math.round(riderPayoutAgg[0]?.total || 0);
  const {
    getMonthlyPaidToRidersHistory,
  } = require('./riderSettlement.service');
  const monthlyPaidToRiders = await getMonthlyPaidToRidersHistory({
    months: 12,
  });

  return {
    pendingRiders,
    activeRiders,
    onlineRiders,
    suspendedRiders,
    outForDelivery,
    openOffers,
    deliveredToday,
    cashCollectedToday,
    upiCollectedToday,
    moneyCollectedToday: cashCollectedToday + upiCollectedToday,
    riderEarningsToday: cashCollectedToday + upiCollectedToday,
    paidToRidersToday,
    monthlyPaidToRiders,
  };
}

async function getAdminEarningsSummary({ period = 'today' } = {}) {
  const {
    getAdminRiderCollectionsSummary,
  } = require('./riderSettlement.service');
  return getAdminRiderCollectionsSummary({ period });
}

module.exports = {
  listCartOrdersForRider,
  listAvailableOffersForRider,
  listAssignedOrdersForRider,
  listDeliveredForRider,
  acceptCartOrderByRider,
  rejectCartOrderOfferByRider,
  markCartOrderPickedByRider,
  markCartOrderDeliveredByRider,
  reportUnableToDeliverByRider,
  getDoorPaymentPreview,
  confirmDoorPaymentByRider,
  setRiderOnlinePresence,
  getRiderEarnings,
  listDeliveryOrdersForAdmin,
  assignCartOrderToRider,
  unassignCartOrder,
  openDeliveryOffer,
  getDeliveryOverview,
  getAdminEarningsSummary,
};
