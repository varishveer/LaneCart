const {
  listCartOrders,
  updateCartOrderStatus,
  updateCartOrderPaymentStatus,
  sendCartOrderToVendor,
} = require('../services/cart.service');

async function getAdminCartOrders(req, res, next) {
  try {
    const status = req.query.status?.toString();
    const month = req.query.month?.toString();
    const year = req.query.year?.toString();
    const paymentMethod = req.query.paymentMethod?.toString();
    const result = await listCartOrders({
      status,
      month,
      year,
      paymentMethod,
      limit: req.query.limit,
    });
    res.json({
      success: true,
      data: {
        orders: result.orders,
        total: result.total,
        month: month || null,
        year: year || null,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function patchAdminCartOrderStatus(req, res, next) {
  try {
    const order = await updateCartOrderStatus({
      orderId: req.params.id,
      status: req.body?.status,
      cancelReason: req.body?.cancelReason,
    });
    res.json({
      success: true,
      message: 'Order status updated',
      data: { order },
    });
  } catch (error) {
    next(error);
  }
}

async function patchAdminCartOrderPayment(req, res, next) {
  try {
    const order = await updateCartOrderPaymentStatus({
      orderId: req.params.id,
      paymentStatus: req.body?.paymentStatus,
      cancelReason: req.body?.cancelReason,
    });
    res.json({
      success: true,
      message: 'Payment status updated',
      data: { order },
    });
  } catch (error) {
    next(error);
  }
}

async function postAdminCartOrderSendToVendor(req, res, next) {
  try {
    const vendorIds = Array.isArray(req.body?.vendorIds)
      ? req.body.vendorIds
      : req.body?.vendorId
        ? [req.body.vendorId]
        : undefined;

    const result = await sendCartOrderToVendor({
      orderId: req.params.id,
      vendorIds,
      channel: req.body?.channel || 'in_app',
      force: Boolean(req.body?.force),
      actor: {
        role: 'admin',
        id: req.admin?.id || req.admin?._id?.toString?.() || '',
        name: req.admin?.name || 'Admin',
      },
    });

    res.json({
      success: true,
      message:
        result.sentVendorIds.length > 1
          ? 'Order sent to vendors'
          : 'Order sent to vendor',
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getAdminCartOrders,
  patchAdminCartOrderStatus,
  patchAdminCartOrderPayment,
  postAdminCartOrderSendToVendor,
};
