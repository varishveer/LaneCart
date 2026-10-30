const AppError = require('./AppError');

function readCustomerScope(req) {
  const customerId = String(req.customerId || '').trim();
  if (!customerId) {
    throw new AppError('Sign in required', 401);
  }
  return {
    customerId,
    deviceId: String(req.deviceId || '').trim(),
  };
}

module.exports = { readCustomerScope };
