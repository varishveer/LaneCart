const {
  listCartOrdersForVendor,
  updateCartOrderStatusByVendor,
} = require('../services/cartOrderFulfillment.service');

async function getVendorCartOrders(req, res, next) {
  try {
    const orders = await listCartOrdersForVendor(req.vendor, {
      status: req.query.status?.toString(),
      limit: req.query.limit,
    });
    res.json({
      success: true,
      data: { orders, total: orders.length },
    });
  } catch (error) {
    next(error);
  }
}

async function patchVendorCartOrderStatus(req, res, next) {
  try {
    const order = await updateCartOrderStatusByVendor({
      vendor: req.vendor,
      orderId: req.params.id,
      status: req.body?.status,
    });
    res.json({
      success: true,
      message: 'Customer order status updated',
      data: { order },
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getVendorCartOrders,
  patchVendorCartOrderStatus,
};
