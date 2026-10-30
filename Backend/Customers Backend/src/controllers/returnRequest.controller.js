const {
  getReturnEligibility,
  createReturnRequest,
  listReturnsByDevice,
  listReturnsForAdmin,
  updateReturnStatus,
  adminVerifyReturnPayment,
  adminMarkExchangeDelivered,
} = require('../services/returnRequest.service');

function deviceIdFrom(req) {
  return (
    req.headers['x-device-id'] ||
    req.query.deviceId ||
    req.body?.deviceId ||
    ''
  );
}

async function getEligibility(req, res, next) {
  try {
    const data = await getReturnEligibility({
      deviceId: deviceIdFrom(req),
      orderId: req.params.orderId,
    });
    res.json({ success: true, data });
  } catch (error) {
    next(error);
  }
}

async function postReturn(req, res, next) {
  try {
    const data = await createReturnRequest({
      deviceId: deviceIdFrom(req),
      orderId: req.params.orderId,
      productIds: req.body?.productIds,
      reasonNote: req.body?.reasonNote,
      selectedExchangeProductId: req.body?.selectedExchangeProductId,
    });
    res.status(201).json({ success: true, data: { request: data } });
  } catch (error) {
    next(error);
  }
}

async function getCustomerReturns(req, res, next) {
  try {
    const requests = await listReturnsByDevice(deviceIdFrom(req));
    res.json({ success: true, data: { requests } });
  } catch (error) {
    next(error);
  }
}

async function getAdminReturns(req, res, next) {
  try {
    const requests = await listReturnsForAdmin({
      status: req.query.status,
      limit: req.query.limit,
    });
    res.json({ success: true, data: { requests } });
  } catch (error) {
    next(error);
  }
}

async function patchAdminReturn(req, res, next) {
  try {
    const admin = req.admin || {};
    const actor = {
      role: 'admin',
      id: admin.id || admin._id || '',
      name: admin.name || admin.email || 'Admin',
    };

    const action = String(req.body?.action || '').trim().toLowerCase();
    if (action === 'verify_payment') {
      const data = await adminVerifyReturnPayment({
        requestId: req.params.id,
        approve: req.body?.approve !== false,
        failNote: req.body?.failNote,
        actor,
      });
      return res.json({ success: true, data: { request: data } });
    }
    if (action === 'mark_exchange_delivered') {
      const data = await adminMarkExchangeDelivered({
        requestId: req.params.id,
        actor,
      });
      return res.json({ success: true, data: { request: data } });
    }

    const data = await updateReturnStatus({
      requestId: req.params.id,
      status: req.body?.status,
      adminNote: req.body?.adminNote,
      selectedExchangeProductId: req.body?.selectedExchangeProductId,
      actor,
    });
    res.json({ success: true, data: { request: data } });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getEligibility,
  postReturn,
  getCustomerReturns,
  getAdminReturns,
  patchAdminReturn,
};
