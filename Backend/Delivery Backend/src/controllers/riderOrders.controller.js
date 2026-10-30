const {
  listCartOrdersForRider,
  acceptCartOrderByRider,
  rejectCartOrderOfferByRider,
  markCartOrderPickedByRider,
  markCartOrderDeliveredByRider,
  reportUnableToDeliverByRider,
  getDoorPaymentPreview,
  confirmDoorPaymentByRider,
  setRiderOnlinePresence,
  getRiderEarnings,
} = require('../services/deliveryOrder.service');
const {
  listReturnsForRider,
  advanceReturnByRider,
} = require('../services/riderReturns.service');
const AppError = require('../utils/AppError');

async function getRiderCartOrders(req, res, next) {
  try {
    const orders = await listCartOrdersForRider({
      rider: req.rider,
      status: req.query.status?.toString(),
      scope: req.query.scope?.toString(),
      limit: req.query.limit,
      since: req.query.since?.toString(),
    });
    res.json({
      success: true,
      data: { orders, total: orders.length },
    });
  } catch (error) {
    next(error);
  }
}

async function postRiderCartOrderAccept(req, res, next) {
  try {
    const order = await acceptCartOrderByRider({
      rider: req.rider,
      orderId: req.params.id,
    });
    res.json({
      success: true,
      message: 'Order accepted — you will deliver this order',
      data: { order },
    });
  } catch (error) {
    next(error);
  }
}

async function postRiderCartOrderReject(req, res, next) {
  try {
    const data = await rejectCartOrderOfferByRider({
      rider: req.rider,
      orderId: req.params.id,
    });
    res.json({
      success: true,
      message: 'Offer declined',
      data,
    });
  } catch (error) {
    next(error);
  }
}

async function postRiderCartOrderPicked(req, res, next) {
  try {
    const order = await markCartOrderPickedByRider({
      rider: req.rider,
      orderId: req.params.id,
    });
    res.json({
      success: true,
      message: 'Order marked as picked',
      data: { order },
    });
  } catch (error) {
    next(error);
  }
}

async function patchRiderCartOrderDelivered(req, res, next) {
  try {
    if (!req.file) {
      throw new AppError('Delivery proof photo is required', 400);
    }
    const proofImageUrl = `/uploads/delivery-proofs/${req.file.filename}`;
    const order = await markCartOrderDeliveredByRider({
      rider: req.rider,
      orderId: req.params.id,
      proofImageUrl,
      latitude: req.body?.latitude,
      longitude: req.body?.longitude,
    });
    res.json({
      success: true,
      message: 'Order delivered with proof — collect door payment next',
      data: { order },
    });
  } catch (error) {
    next(error);
  }
}

async function postRiderUnableToDeliver(req, res, next) {
  try {
    const order = await reportUnableToDeliverByRider({
      rider: req.rider,
      orderId: req.params.id,
      reason: req.body?.reason,
      note: req.body?.note,
    });
    res.json({
      success: true,
      message:
        'Marked unable to deliver — order released for other riders',
      data: { order, released: true },
    });
  } catch (error) {
    next(error);
  }
}

async function getRiderDoorPayment(req, res, next) {
  try {
    const preview = await getDoorPaymentPreview({
      rider: req.rider,
      orderId: req.params.id,
    });
    res.json({ success: true, data: preview });
  } catch (error) {
    next(error);
  }
}

async function postRiderDoorPayment(req, res, next) {
  try {
    const method = String(req.body?.method || '').trim().toLowerCase();
    let proofImageUrl = '';
    if (req.file) {
      proofImageUrl = `/uploads/payment-proofs/${req.file.filename}`;
    }
    if (method === 'online' && !proofImageUrl) {
      throw new AppError(
        'Payment proof photo is required for online collection',
        400
      );
    }
    const order = await confirmDoorPaymentByRider({
      rider: req.rider,
      orderId: req.params.id,
      method,
      proofImageUrl,
    });
    res.json({
      success: true,
      message:
        method === 'cash'
          ? 'Cash collected — order complete'
          : 'Online payment confirmed with proof — order complete',
      data: { order },
    });
  } catch (error) {
    next(error);
  }
}

async function getRiderReturns(req, res, next) {
  try {
    const returns = await listReturnsForRider({
      rider: req.rider,
      limit: req.query.limit,
    });
    res.json({
      success: true,
      data: { returns, total: returns.length },
    });
  } catch (error) {
    next(error);
  }
}

async function postRiderReturnAction(req, res, next) {
  try {
    const row = await advanceReturnByRider({
      rider: req.rider,
      requestId: req.params.id,
      action: req.body?.action,
    });
    res.json({
      success: true,
      message: 'Return / exchange updated',
      data: { returnRequest: row },
    });
  } catch (error) {
    next(error);
  }
}

async function patchRiderPresence(req, res, next) {
  try {
    if (typeof req.body?.isOnline !== 'boolean') {
      throw new AppError('isOnline (boolean) is required', 400);
    }
    const presence = await setRiderOnlinePresence({
      rider: req.rider,
      isOnline: req.body.isOnline,
    });
    res.json({
      success: true,
      data: presence,
    });
  } catch (error) {
    next(error);
  }
}

async function getEarnings(req, res, next) {
  try {
    const data = await getRiderEarnings({ riderId: req.rider._id });
    const promoCreditBalance = Math.round(
      Number(req.rider.promoCreditBalance) || 0
    );
    res.json({
      success: true,
      data: {
        ...data,
        promoCreditBalance,
        promoCredits: (req.rider.promoCredits || [])
          .slice(-20)
          .reverse()
          .map((row) => ({
            code: row.code || '',
            amount: Number(row.amount) || 0,
            redeemedAt: row.redeemedAt || null,
          })),
      },
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getRiderCartOrders,
  postRiderCartOrderAccept,
  postRiderCartOrderReject,
  postRiderCartOrderPicked,
  patchRiderCartOrderDelivered,
  postRiderUnableToDeliver,
  getRiderDoorPayment,
  postRiderDoorPayment,
  getRiderReturns,
  postRiderReturnAction,
  patchRiderPresence,
  getEarnings,
};
