const Enquiry = require('../models/Enquiry');
const EnquiryOrder = require('../models/EnquiryOrder');
const AppError = require('../utils/AppError');
const { requireIndianMobile } = require('../utils/phone');

function requireDeviceId(value) {
  const deviceId = String(value || '').trim();
  if (!deviceId || deviceId.length < 8) {
    throw new AppError('Valid deviceId is required', 400);
  }
  return deviceId;
}

async function findEnquiryByRef(enquiryRef) {
  const ref = String(enquiryRef || '').trim();
  if (!ref) return null;
  if (/^[a-f\d]{24}$/i.test(ref)) {
    const byId = await Enquiry.findById(ref);
    if (byId) return byId;
  }
  return Enquiry.findOne({
    $or: [{ enquiryNumber: ref }, { enquiryNumber: `#${ref.replace(/^#/, '')}` }],
  });
}

async function generateOrderNumber() {
  const count = await EnquiryOrder.countDocuments();
  return `EO-${String(count + 1).padStart(5, '0')}`;
}

async function placeEnquiryOrder(payload = {}) {
  const deviceId = requireDeviceId(payload.deviceId);
  const enquiryId = String(payload.enquiryId || '').trim();
  if (!enquiryId) {
    throw new AppError('enquiryId is required', 400);
  }

  const enquiry = await findEnquiryByRef(enquiryId);
  if (!enquiry || enquiry.deviceId !== deviceId) {
    throw new AppError('Enquiry not found', 404);
  }
  if (enquiry.status !== 'found') {
    throw new AppError('Enquiry is not ready for ordering', 400);
  }
  if (enquiry.orderPrice == null || enquiry.orderPrice <= 0) {
    throw new AppError('Enquiry price is not confirmed yet', 400);
  }

  const quantity = Math.min(99, Math.max(1, Number(payload.quantity) || 1));
  const price = enquiry.orderPrice;
  const lineTotal = price * quantity;

  const existing = await EnquiryOrder.findOne({
    enquiryId: enquiry._id,
    deviceId,
    status: { $nin: ['cancelled'] },
  });
  if (existing) {
    throw new AppError('An order already exists for this enquiry', 409);
  }

  const order = await EnquiryOrder.create({
    orderNumber: await generateOrderNumber(),
    deviceId,
    enquiryId: enquiry._id,
    enquiryNumber: enquiry.enquiryNumber,
    productName: enquiry.productName,
    price,
    quantity,
    lineTotal,
    market: enquiry.market || 'Aminabad',
    photoUrl: enquiry.photoUrl || '',
    customerName:
      String(payload.customerName || enquiry.customerName || 'Customer')
        .trim()
        .slice(0, 80) || 'Customer',
    customerMobile: requireIndianMobile(
      payload.customerMobile || enquiry.customerMobile || ''
    ),
    deliveryNote: String(payload.deliveryNote || '').trim().slice(0, 500),
    status: 'placed',
    source: 'customer_app',
  });

  enquiry.updates.push({
    title: 'Order requested',
    detail: `Customer requested order ×${quantity} (₹${lineTotal}).`,
    at: new Date(),
  });
  await enquiry.save();

  return order.toPublicJSON();
}

async function listEnquiryOrdersByDevice(deviceId) {
  const id = requireDeviceId(deviceId);
  const rows = await EnquiryOrder.find({ deviceId: id }).sort({
    createdAt: -1,
  });
  return rows.map((row) => row.toPublicJSON());
}

async function listEnquiryOrdersForAdmin({ status, limit = 50 } = {}) {
  const filter = {};
  if (status) filter.status = status;
  const rows = await EnquiryOrder.find(filter)
    .sort({ createdAt: -1 })
    .limit(Math.min(100, Number(limit) || 50));
  return rows.map((row) => row.toPublicJSON());
}

async function updateEnquiryOrderStatus({ orderId, status }) {
  const allowed = [
    'placed',
    'confirming',
    'out_for_delivery',
    'delivered',
    'cancelled',
  ];
  if (status) {
    if (!allowed.includes(status)) {
      throw new AppError('Invalid order status', 400);
    }
  }
  const order = await EnquiryOrder.findById(orderId);
  if (!order) {
    throw new AppError('Enquiry order not found', 404);
  }
  const previousStatus = order.status;
  if (status) {
    order.status = status;
  }
  await order.save();

  if (status === 'confirming' && previousStatus === 'placed') {
    const Enquiry = require('../models/Enquiry');
    const enquiry = await Enquiry.findById(order.enquiryId);
    if (enquiry) {
      enquiry.updates.push({
        title: 'Order approved',
        detail:
          'Lane Cart approved your enquiry order. You can now complete checkout from cart.',
        at: new Date(),
      });
      await enquiry.save();
    }
  }

  return order.toPublicJSON();
}

module.exports = {
  placeEnquiryOrder,
  listEnquiryOrdersByDevice,
  listEnquiryOrdersForAdmin,
  updateEnquiryOrderStatus,
};
