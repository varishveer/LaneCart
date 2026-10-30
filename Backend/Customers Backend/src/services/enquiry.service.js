const Enquiry = require('../models/Enquiry');
const AppError = require('../utils/AppError');
const { requireIndianMobile } = require('../utils/phone');

async function generateEnquiryNumber() {
  const count = await Enquiry.countDocuments();
  return `#ENQ-${String(count + 1).padStart(5, '0')}`;
}

function requireDeviceId(value) {
  const deviceId = String(value || '').trim();
  if (!deviceId || deviceId.length < 8) {
    throw new AppError('Valid deviceId is required', 400);
  }
  return deviceId;
}

async function createEnquiry(payload = {}) {
  const productName = String(payload.productName || '').trim();
  if (!productName) {
    throw new AppError('Product name is required', 400);
  }

  const deviceId = requireDeviceId(payload.deviceId);
  const photoUrl = String(payload.photoUrl || '').trim().slice(0, 500);
  if (!photoUrl) {
    throw new AppError('Enquiry photo is required', 400);
  }

  const description = String(payload.description || '').trim();
  if (description.length < 10) {
    throw new AppError('Description must be at least 10 characters', 400);
  }

  const customerMobile = requireIndianMobile(
    payload.customerMobile || ''
  );

  const enquiry = await Enquiry.create({
    enquiryNumber: await generateEnquiryNumber(),
    deviceId,
    productName: productName.slice(0, 120),
    description: description.slice(0, 1000),
    market:
      String(payload.market || 'Aminabad').trim().slice(0, 80) || 'Aminabad',
    photoUrl,
    customerName:
      String(payload.customerName || 'Customer').trim().slice(0, 80) ||
      'Customer',
    customerMobile,
    status: 'searching',
    source: 'customer_app',
    updates: [
      {
        title: 'Enquiry received',
        detail: 'Lane Cart will search local shops for this product.',
        at: new Date(),
      },
      {
        title: 'Searching market',
        detail: 'Looking across Aminabad vendors.',
        at: new Date(),
      },
    ],
  });

  return enquiry.toPublicJSON();
}

async function listEnquiriesByDevice(deviceId) {
  const id = requireDeviceId(deviceId);
  const rows = await Enquiry.find({ deviceId: id }).sort({ createdAt: -1 });
  return rows.map((row) => row.toPublicJSON());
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

async function getEnquiryForDevice({ enquiryId, deviceId }) {
  const id = requireDeviceId(deviceId);
  const enquiry = await findEnquiryByRef(enquiryId);
  if (!enquiry || enquiry.deviceId !== id) {
    throw new AppError('Enquiry not found', 404);
  }
  return enquiry.toPublicJSON();
}

async function listEnquiriesForAdmin({ status, limit = 50 } = {}) {
  const filter = {};
  if (status) filter.status = status;
  const rows = await Enquiry.find(filter)
    .sort({ createdAt: -1 })
    .limit(Math.min(100, Number(limit) || 50));
  return rows.map((row) => row.toPublicJSON());
}

async function updateEnquiryForAdmin({
  enquiryId,
  status,
  responseNote,
  orderPrice,
  orderMatchNote,
}) {
  const enquiry = await findEnquiryByRef(enquiryId);
  if (!enquiry) {
    throw new AppError('Enquiry not found', 404);
  }

  if (status) {
    if (!['searching', 'found', 'not_found'].includes(status)) {
      throw new AppError('Invalid enquiry status', 400);
    }
    if (enquiry.status !== status) {
      enquiry.status = status;
      const title =
        status === 'found'
          ? 'Match found'
          : status === 'not_found'
            ? 'Not found'
            : 'Searching again';
      const detail =
        status === 'found'
          ? 'A matching product was found in the market.'
          : status === 'not_found'
            ? 'No matching product could be found right now.'
            : 'Lane Cart is searching local shops again.';
      enquiry.updates.push({ title, detail, at: new Date() });
    }
  }

  if (responseNote != null) {
    enquiry.responseNote = String(responseNote).trim().slice(0, 1000);
  }

  if (orderPrice !== undefined) {
    if (orderPrice === null || orderPrice === '') {
      enquiry.orderPrice = null;
    } else {
      const price = Number(orderPrice);
      if (!Number.isFinite(price) || price < 0) {
        throw new AppError('Invalid orderPrice', 400);
      }
      enquiry.orderPrice = price;
    }
  }

  if (orderMatchNote != null) {
    enquiry.orderMatchNote = String(orderMatchNote).trim().slice(0, 500);
  }

  if (enquiry.status === 'found') {
    if (enquiry.orderPrice == null || enquiry.orderPrice <= 0) {
      throw new AppError(
        'Order price is required when enquiry status is found',
        400
      );
    }
  }

  if (
    enquiry.status === 'found' &&
    enquiry.orderPrice != null &&
    enquiry.orderPrice > 0
  ) {
    const already = (enquiry.updates || []).some(
      (row) => row.title === 'Ready to order'
    );
    if (!already) {
      enquiry.updates.push({
        title: 'Ready to order',
        detail: `Confirmed price ₹${enquiry.orderPrice}. Customer can request to order.`,
        at: new Date(),
      });
    }
  }

  await enquiry.save();
  return enquiry.toPublicJSON();
}

module.exports = {
  createEnquiry,
  listEnquiriesByDevice,
  getEnquiryForDevice,
  listEnquiriesForAdmin,
  updateEnquiryForAdmin,
};
