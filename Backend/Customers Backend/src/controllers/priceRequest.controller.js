const {
  createPriceRequest,
  listPriceRequestsByDevice,
  listPriceRequestsForAdmin,
  listPriceRequestUsersForAdmin,
  getPriceRequestUserForAdmin,
  updatePriceRequestForAdmin,
  cancelPriceRequestsForProduct,
  withdrawPendingToListed,
  getBidSummary,
} = require('../services/priceRequest.service');
const AppError = require('../utils/AppError');

function deviceIdFrom(req) {
  return (
    req.query?.deviceId?.toString() ||
    req.body?.deviceId?.toString() ||
    req.headers['x-device-id']?.toString() ||
    ''
  );
}

async function postCustomerPriceRequest(req, res, next) {
  try {
    const request = await createPriceRequest({
      ...req.body,
      deviceId: deviceIdFrom(req),
    });
    res.status(201).json({
      success: true,
      message: 'Price request sent',
      data: { request },
    });
  } catch (error) {
    next(error);
  }
}

async function getCustomerPriceRequests(req, res, next) {
  try {
    const requests = await listPriceRequestsByDevice(deviceIdFrom(req));
    res.json({ success: true, data: { requests } });
  } catch (error) {
    next(error);
  }
}

async function getCustomerPriceBidSummary(req, res, next) {
  try {
    const productId = req.query?.productId?.toString() || '';
    if (!productId) throw new AppError('productId is required', 400);
    const summary = await getBidSummary(deviceIdFrom(req), productId);
    res.json({ success: true, data: { summary } });
  } catch (error) {
    next(error);
  }
}

async function deleteCustomerPriceRequestForProduct(req, res, next) {
  try {
    const productId =
      req.params?.productId?.toString() ||
      req.body?.productId?.toString() ||
      '';
    const result = await cancelPriceRequestsForProduct({
      deviceId: deviceIdFrom(req),
      productId,
    });
    res.json({
      success: true,
      message: 'Price request removed',
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

async function postCustomerWithdrawPriceRequest(req, res, next) {
  try {
    const productId =
      req.params?.productId?.toString() ||
      req.body?.productId?.toString() ||
      '';
    const result = await withdrawPendingToListed({
      deviceId: deviceIdFrom(req),
      productId,
    });
    res.json({
      success: true,
      message: 'Switched to listed price',
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

async function getAdminPriceRequests(req, res, next) {
  try {
    const grouped = String(req.query.grouped || '').toLowerCase() === '1' ||
      String(req.query.grouped || '').toLowerCase() === 'true';
    if (grouped) {
      const users = await listPriceRequestUsersForAdmin({
        limit: req.query.limit,
      });
      return res.json({
        success: true,
        data: {
          users,
          totalUsers: users.length,
          totalPending: users.reduce((sum, u) => sum + (u.pendingCount || 0), 0),
        },
      });
    }
    const requests = await listPriceRequestsForAdmin({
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

async function getAdminPriceRequestUser(req, res, next) {
  try {
    const user = await getPriceRequestUserForAdmin(req.params.deviceId);
    res.json({ success: true, data: { user } });
  } catch (error) {
    next(error);
  }
}

async function patchAdminPriceRequest(req, res, next) {
  try {
    if (!req.params.id) throw new AppError('Request id required', 400);
    const request = await updatePriceRequestForAdmin({
      requestId: req.params.id,
      status: req.body?.status,
      adminNote: req.body?.adminNote,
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
  postCustomerPriceRequest,
  getCustomerPriceRequests,
  getCustomerPriceBidSummary,
  deleteCustomerPriceRequestForProduct,
  postCustomerWithdrawPriceRequest,
  getAdminPriceRequests,
  getAdminPriceRequestUser,
  patchAdminPriceRequest,
};
