const {
  createEnquiry,
  listEnquiriesByDevice,
  getEnquiryForDevice,
  listEnquiriesForAdmin,
  updateEnquiryForAdmin,
} = require('../services/enquiry.service');
const AppError = require('../utils/AppError');
const { resolvePublicMediaUrl } = require('../utils/publicUrl');

function deviceIdFrom(req) {
  return (
    req.query?.deviceId?.toString() ||
    req.body?.deviceId?.toString() ||
    req.headers['x-device-id']?.toString() ||
    ''
  );
}

function requireDeviceIdHeader(req) {
  const deviceId = deviceIdFrom(req).trim();
  if (!deviceId || deviceId.length < 8) {
    throw new AppError('Valid deviceId is required', 400);
  }
  return deviceId;
}

async function uploadCustomerEnquiryPhoto(req, res, next) {
  try {
    requireDeviceIdHeader(req);
    if (!req.file) {
      throw new AppError('Enquiry photo file is required', 400);
    }

    const photoUrl = `/uploads/enquiry-photos/${req.file.filename}`;
    res.status(201).json({
      success: true,
      message: 'Enquiry photo uploaded',
      data: {
        photoUrl,
        publicUrl: resolvePublicMediaUrl(photoUrl) || photoUrl,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function createCustomerEnquiry(req, res, next) {
  try {
    const enquiry = await createEnquiry({
      ...req.body,
      deviceId: deviceIdFrom(req),
    });
    res.status(201).json({
      success: true,
      message: 'Enquiry submitted',
      data: { enquiry },
    });
  } catch (error) {
    next(error);
  }
}

async function getCustomerEnquiries(req, res, next) {
  try {
    const enquiries = await listEnquiriesByDevice(deviceIdFrom(req));
    res.json({ success: true, data: { enquiries } });
  } catch (error) {
    next(error);
  }
}

async function getCustomerEnquiry(req, res, next) {
  try {
    const enquiry = await getEnquiryForDevice({
      enquiryId: req.params.id,
      deviceId: deviceIdFrom(req),
    });
    res.json({ success: true, data: { enquiry } });
  } catch (error) {
    next(error);
  }
}

async function getAdminEnquiries(req, res, next) {
  try {
    const enquiries = await listEnquiriesForAdmin({
      status: req.query.status?.toString(),
      limit: req.query.limit,
    });
    res.json({
      success: true,
      data: { enquiries, total: enquiries.length },
    });
  } catch (error) {
    next(error);
  }
}

async function patchAdminEnquiry(req, res, next) {
  try {
    if (!req.params.id) throw new AppError('Enquiry id required', 400);
    const enquiry = await updateEnquiryForAdmin({
      enquiryId: req.params.id,
      status: req.body?.status,
      responseNote: req.body?.responseNote,
      orderPrice: req.body?.orderPrice,
      orderMatchNote: req.body?.orderMatchNote,
    });
    res.json({
      success: true,
      message: 'Enquiry updated',
      data: { enquiry },
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  uploadCustomerEnquiryPhoto,
  createCustomerEnquiry,
  getCustomerEnquiries,
  getCustomerEnquiry,
  getAdminEnquiries,
  patchAdminEnquiry,
};
