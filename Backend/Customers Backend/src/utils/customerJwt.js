const jwt = require('jsonwebtoken');
const env = require('../config/env');
const AppError = require('./AppError');

function customerJwtSecret() {
  return (
    process.env.CUSTOMER_JWT_SECRET ||
    env.adminJwtSecret ||
    'lane-cart-customer-dev-secret'
  );
}

function signCustomerToken(account, { deviceId } = {}) {
  if (!account?._id) {
    throw new AppError('Cannot issue customer token', 500);
  }
  return jwt.sign(
    {
      sub: account._id.toString(),
      role: 'customer',
      mobile: account.mobile || '',
      deviceId: String(deviceId || '').trim(),
      passwordRevision: account.passwordRevision || 1,
    },
    customerJwtSecret(),
    { expiresIn: process.env.CUSTOMER_JWT_EXPIRES_IN || '30d' }
  );
}

function verifyCustomerToken(token) {
  return jwt.verify(String(token || ''), customerJwtSecret());
}

module.exports = {
  signCustomerToken,
  verifyCustomerToken,
  customerJwtSecret,
};
