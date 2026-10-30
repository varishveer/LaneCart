const {
  getMerchantConfig,
  createUpiPaymentRequest,
  markUpiRequestCustomerConfirmed,
  listUpiPaymentRequestsForAdmin,
  updateUpiPaymentRequestForAdmin,
} = require('../services/upiPayment.service');

function deviceIdFrom(req) {
  return (
    req.headers['x-device-id'] ||
    req.body?.deviceId ||
    req.query?.deviceId ||
    ''
  );
}

async function getUpiConfig(req, res, next) {
  try {
    const merchant = getMerchantConfig();
    res.json({
      success: true,
      data: {
        merchantVpa: merchant.merchantVpa,
        merchantName: merchant.merchantName,
        collectMode: 'upi_qr_scan',
        note:
          'Customer scans QR and pays the cart total. Customer VPA is stored for matching.',
      },
    });
  } catch (error) {
    next(error);
  }
}

async function postUpiPaymentRequest(req, res, next) {
  try {
    const result = await createUpiPaymentRequest({
      deviceId: deviceIdFrom(req),
      customerMobile: req.body?.customerMobile,
      customerVpa: req.body?.customerVpa || req.body?.upiId,
      amountInr: req.body?.amountInr ?? req.body?.amount,
      upiAppId: req.body?.upiAppId,
      upiAppName: req.body?.upiAppName,
    });
    res.status(201).json({
      success: true,
      message: 'UPI payment request created',
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

async function postUpiPaymentConfirm(req, res, next) {
  try {
    const request = await markUpiRequestCustomerConfirmed({
      deviceId: deviceIdFrom(req),
      transactionId: req.body?.transactionId,
    });
    res.json({
      success: true,
      message: 'Marked as customer confirmed',
      data: { request },
    });
  } catch (error) {
    next(error);
  }
}

async function getAdminUpiPayments(req, res, next) {
  try {
    const requests = await listUpiPaymentRequestsForAdmin({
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

async function patchAdminUpiPayment(req, res, next) {
  try {
    const request = await updateUpiPaymentRequestForAdmin({
      id: req.params.id,
      status: req.body?.status,
      cancelReason: req.body?.cancelReason,
    });
    res.json({
      success: true,
      message: 'UPI payment updated',
      data: { request },
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getUpiConfig,
  postUpiPaymentRequest,
  postUpiPaymentConfirm,
  getAdminUpiPayments,
  patchAdminUpiPayment,
};
