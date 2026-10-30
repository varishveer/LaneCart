const ReturnRequest = require('../models/ReturnRequest');
const CartOrder = require('../models/CartOrder');
const AppError = require('../utils/AppError');

/** Statuses where rider has a physical logistics role. */
const RIDER_ACTIONABLE = [
  'exchange_awaiting_receive',
  'exchange_sent',
];

const RIDER_VISIBLE = [
  'exchange_awaiting_receive',
  'exchange_received',
  'exchange_sent',
  'return_pay_pending',
  'return_pay_review',
];

function riderActionFor(status) {
  if (status === 'exchange_awaiting_receive') {
    return {
      key: 'handed_to_vendor',
      label: 'Handed damaged item to shop',
      hint: 'Pickup from customer → drop at vendor shop',
    };
  }
  if (status === 'exchange_sent') {
    return {
      key: 'delivered_to_customer',
      label: 'Replacement delivered to customer',
      hint: 'Pickup from shop → drop at customer',
    };
  }
  return null;
}

function statusLabel(status, type) {
  const map = {
    exchange_awaiting_receive: 'Exchange — pickup damaged item from customer',
    exchange_received: 'Exchange — shop received damaged item (waiting send)',
    exchange_sent: 'Exchange — deliver replacement to customer',
    return_pay_pending: 'Return & refund — vendor pays Lane Cart (no rider drop)',
    return_pay_review: 'Return & refund — admin verifying UTR',
    refunded: 'Refunded',
    exchanged: 'Exchange complete',
    cancelled: 'Cancelled',
    rejected: 'Rejected',
  };
  if (map[status]) return map[status];
  if (type === 'refund') return `Return & refund · ${status}`;
  if (type === 'exchange') return `Exchange · ${status}`;
  return status;
}

async function enrichWithOrder(row) {
  const json = row.toPublicJSON();
  let customerAddress = '';
  let vendorAddress = '';
  let vendorPhone = '';
  let market = '';
  let orderStatus = '';
  let cancelReason = '';
  let orderAssignedRiderId = '';

  if (row.cartOrderId) {
    const order = await CartOrder.findById(row.cartOrderId).lean();
    if (order) {
      customerAddress = order.deliveryAddress || '';
      vendorAddress = order.vendorAddress || order.market || '';
      vendorPhone = order.vendorPhone || '';
      market = order.market || '';
      orderStatus = order.status || '';
      cancelReason = order.cancelReason || '';
      orderAssignedRiderId = order.assignedRiderId
        ? String(order.assignedRiderId)
        : '';
      if (!json.customerMobile && order.customerMobile) {
        json.customerMobile = order.customerMobile;
      }
      if (!json.customerName && order.customerName) {
        json.customerName = order.customerName;
      }
    }
  }

  const action = riderActionFor(json.status);
  return {
    ...json,
    customerAddress,
    vendorAddress: vendorAddress || market || 'Shop',
    vendorPhone,
    market,
    orderStatus,
    cancelReason,
    orderAssignedRiderId,
    statusLabel: statusLabel(json.status, json.type),
    riderAction: action,
    isRiderActionable: RIDER_ACTIONABLE.includes(json.status),
  };
}

/**
 * Rider-scoped returns:
 * - Linked cart order was delivered by this rider, OR
 * - Return already claimed by this rider
 * Unassigned jobs for other riders' orders are hidden.
 */
async function listReturnsForRider({ rider, limit = 50 } = {}) {
  const riderId = String(rider?._id || '');
  if (!riderId) return [];

  const rows = await ReturnRequest.find({
    status: { $in: RIDER_VISIBLE },
    $or: [
      { assignedRiderId: rider._id },
      { assignedRiderId: null },
      { assignedRiderId: { $exists: false } },
    ],
  })
    .sort({ updatedAt: -1 })
    .limit(Math.min(100, Number(limit) || 50));

  const out = [];
  for (const row of rows) {
    const enriched = await enrichWithOrder(row);
    const claimedByMe =
      enriched.assignedRiderId &&
      String(enriched.assignedRiderId) === riderId;
    const claimedByOther =
      enriched.assignedRiderId &&
      String(enriched.assignedRiderId) !== riderId;
    const fromMyDelivery =
      enriched.orderAssignedRiderId &&
      enriched.orderAssignedRiderId === riderId;

    if (claimedByOther) continue;
    if (!claimedByMe && !fromMyDelivery) continue;

    out.push(enriched);
  }
  return out;
}

async function advanceReturnByRider({ rider, requestId, action }) {
  const key = String(action || '').trim().toLowerCase();
  if (!['handed_to_vendor', 'delivered_to_customer'].includes(key)) {
    throw new AppError(
      'action must be handed_to_vendor or delivered_to_customer',
      400
    );
  }

  const row = await ReturnRequest.findById(requestId);
  if (!row) throw new AppError('Return request not found', 404);

  const riderId = String(rider._id);
  if (row.assignedRiderId && String(row.assignedRiderId) !== riderId) {
    throw new AppError('This return is assigned to another rider', 409);
  }

  // Claim on first action if still open.
  if (!row.assignedRiderId) {
    if (row.cartOrderId) {
      const order = await CartOrder.findById(row.cartOrderId).lean();
      const orderRider = order?.assignedRiderId
        ? String(order.assignedRiderId)
        : '';
      if (orderRider && orderRider !== riderId) {
        throw new AppError(
          'Only the delivery rider for this order can handle the return',
          403
        );
      }
    }
    row.assignedRiderId = rider._id;
    row.assignedRiderName = rider.fullName || 'Rider';
  }

  const actor = {
    role: 'rider',
    id: riderId,
    name: rider.fullName || 'Rider',
  };

  if (!row.exchangeTimestamps) row.exchangeTimestamps = {};

  if (key === 'handed_to_vendor') {
    if (row.status !== 'exchange_awaiting_receive') {
      throw new AppError(
        'Hand to shop only when status is awaiting receive',
        400
      );
    }
    row.exchangeTimestamps.receivedAt = new Date();
    row.status = 'exchange_received';
  } else {
    if (row.status !== 'exchange_sent') {
      throw new AppError(
        'Mark customer delivery only after vendor marks product sent',
        400
      );
    }
    row.exchangeTimestamps.deliveredAt = new Date();
    row.status = 'exchanged';
    if (!row.statusTimestamps) row.statusTimestamps = {};
    row.statusTimestamps.closedAt = new Date();
  }

  row.markModified('exchangeTimestamps');
  row.statusUpdatedBy = {
    role: actor.role,
    id: actor.id,
    name: actor.name,
    at: new Date(),
  };
  row.markModified('statusUpdatedBy');
  if (row.statusTimestamps) row.markModified('statusTimestamps');
  await row.save();
  return enrichWithOrder(row);
}

module.exports = {
  listReturnsForRider,
  advanceReturnByRider,
  RIDER_ACTIONABLE,
  RIDER_VISIBLE,
};
