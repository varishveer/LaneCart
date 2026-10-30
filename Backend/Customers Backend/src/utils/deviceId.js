const AppError = require('./AppError');

function requireDeviceId(req) {
  const deviceId =
    req.query?.deviceId?.toString() ||
    req.body?.deviceId?.toString() ||
    req.headers['x-device-id']?.toString();
  if (!deviceId || deviceId.trim().length < 8) {
    throw new AppError('deviceId is required', 400);
  }
  return deviceId.trim();
}

module.exports = { requireDeviceId };
