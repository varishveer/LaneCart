const {
  listCartOrdersForRider,
  markCartOrderDeliveredByRider,
} = require('../services/cartOrderFulfillment.service');

async function getRiderCartOrders(req, res, next) {
  try {
    const orders = await listCartOrdersForRider({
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

async function patchRiderCartOrderDelivered(req, res, next) {
  try {
    const order = await markCartOrderDeliveredByRider({
      rider: req.rider,
      orderId: req.params.id,
    });
    res.json({
      success: true,
      message: 'Order marked delivered',
      data: { order },
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getRiderCartOrders,
  patchRiderCartOrderDelivered,
};
