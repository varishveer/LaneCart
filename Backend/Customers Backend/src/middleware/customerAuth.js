const CustomerAccount = require('../models/CustomerAccount');
const AppError = require('../utils/AppError');
const { verifyCustomerToken } = require('../utils/customerJwt');

function extractToken(req) {
  const header = req.headers.authorization;
  if (!header || !header.startsWith('Bearer ')) return null;
  return header.slice(7).trim();
}

async function requireCustomer(req, res, next) {
  try {
    const token = extractToken(req);
    if (!token) {
      throw new AppError('Sign in required', 401);
    }

    const payload = verifyCustomerToken(token);
    if (payload.role !== 'customer' || !payload.sub) {
      throw new AppError('Invalid session', 401);
    }

    const account = await CustomerAccount.findById(payload.sub);
    if (!account) {
      throw new AppError('Account not found. Please sign in again.', 401);
    }

    const currentRevision = account.passwordRevision || 1;
    const tokenRevision = Number(payload.passwordRevision) || 0;
    if (tokenRevision !== currentRevision) {
      throw new AppError('Session expired. Please sign in again.', 401);
    }

    req.customer = account;
    req.customerAuth = payload;
    req.customerId = account._id.toString();
    req.deviceId = String(payload.deviceId || '').trim();
    next();
  } catch (error) {
    if (
      error.name === 'JsonWebTokenError' ||
      error.name === 'TokenExpiredError'
    ) {
      next(new AppError('Session expired. Please sign in again.', 401));
      return;
    }
    next(error);
  }
}

module.exports = { requireCustomer, extractToken };
