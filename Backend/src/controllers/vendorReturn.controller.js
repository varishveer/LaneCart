const AppError = require('../utils/AppError');
const {
  listReturnsForVendor,
  getReturnPaymentPreview,
  vendorChoosePath,
  vendorSubmitReturnUtr,
  vendorMarkExchangeStep,
} = require('../services/vendorReturn.service');

async function getVendorReturns(req, res, next) {
  try {
    const requests = await listReturnsForVendor(req.vendor, {
      status: req.query.status?.toString(),
      limit: req.query.limit,
    });
    res.json({
      success: true,
      data: { requests, total: requests.length },
    });
  } catch (error) {
    next(error);
  }
}

async function getVendorReturnPaymentPreview(req, res, next) {
  try {
    if (!req.params.id) throw new AppError('Return request id required', 400);
    const preview = await getReturnPaymentPreview(req.vendor, req.params.id);
    res.json({
      success: true,
      data: { preview },
    });
  } catch (error) {
    next(error);
  }
}

async function postVendorReturnChoose(req, res, next) {
  try {
    if (!req.params.id) throw new AppError('Return request id required', 400);
    const request = await vendorChoosePath({
      vendor: req.vendor,
      requestId: req.params.id,
      choice: req.body?.choice,
    });
    res.json({
      success: true,
      message: 'Return path selected',
      data: { request },
    });
  } catch (error) {
    next(error);
  }
}

async function postVendorReturnUtr(req, res, next) {
  try {
    if (!req.params.id) throw new AppError('Return request id required', 400);
    const request = await vendorSubmitReturnUtr({
      vendor: req.vendor,
      requestId: req.params.id,
      utr: req.body?.utr,
    });
    res.json({
      success: true,
      message: 'UTR submitted for review',
      data: { request },
    });
  } catch (error) {
    next(error);
  }
}

async function postVendorExchangeStep(req, res, next) {
  try {
    if (!req.params.id) throw new AppError('Return request id required', 400);
    const request = await vendorMarkExchangeStep({
      vendor: req.vendor,
      requestId: req.params.id,
      step: req.body?.step,
    });
    res.json({
      success: true,
      message: 'Exchange step updated',
      data: { request },
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getVendorReturns,
  getVendorReturnPaymentPreview,
  postVendorReturnChoose,
  postVendorReturnUtr,
  postVendorExchangeStep,
};
