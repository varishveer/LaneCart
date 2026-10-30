const {
  placeEnquiryOrder,
  listEnquiryOrdersByDevice,
  listEnquiryOrdersForAdmin,
  updateEnquiryOrderStatus,
} = require('../services/enquiryOrder.service');

function deviceIdFrom(req) {
  return (
    req.query?.deviceId?.toString() ||
    req.body?.deviceId?.toString() ||
    req.headers['x-device-id']?.toString() ||
    ''
  );
}

async function postEnquiryOrder(req, res, next) {
  try {
    const order = await placeEnquiryOrder({
      ...req.body,
      deviceId: deviceIdFrom(req),
    });
    res.status(201).json({
      success: true,
      message: 'Enquiry order placed',
      data: { order },
    });
  } catch (error) {
    next(error);
  }
}

async function getCustomerEnquiryOrders(req, res, next) {
  try {
    const orders = await listEnquiryOrdersByDevice(deviceIdFrom(req));
    res.json({ success: true, data: { orders } });
  } catch (error) {
    next(error);
  }
}

async function getAdminEnquiryOrders(req, res, next) {
  try {
    const orders = await listEnquiryOrdersForAdmin({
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

async function patchAdminEnquiryOrderStatus(req, res, next) {
  try {
    const order = await updateEnquiryOrderStatus({
      orderId: req.params.id,
      status: req.body?.status,
    });
    res.json({
      success: true,
      message: 'Enquiry order updated',
      data: { order },
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  postEnquiryOrder,
  getCustomerEnquiryOrders,
  getAdminEnquiryOrders,
  patchAdminEnquiryOrderStatus,
};
