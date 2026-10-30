const {
  listVendorPriceRequests,
  updateVendorPriceRequest,
} = require('../services/priceRequest.service');
const AppError = require('../utils/AppError');

async function getVendorPriceRequests(req, res, next) {
  try {
    const requests = await listVendorPriceRequests(req.vendor._id, {
      status: req.query.status?.toString(),
    });
    res.json({
      success: true,
      data: { requests, total: requests.length },
    });
  } catch (error) {
    next(error);
  }
}

async function patchVendorPriceRequest(req, res, next) {
  try {
    if (!req.params.id) throw new AppError('Request id required', 400);
    const request = await updateVendorPriceRequest({
      vendorId: req.vendor._id,
      requestId: req.params.id,
      status: req.body?.status,
      vendorNote: req.body?.vendorNote,
    });
    res.json({
      success: true,
      message: 'Price request updated',
      data: { request },
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getVendorPriceRequests,
  patchVendorPriceRequest,
};
