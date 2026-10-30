const {
  upsertProfile,
  getProfile,
  clearProfile,
} = require('../services/profile.service');

function deviceIdFrom(req) {
  return (
    req.query?.deviceId?.toString() ||
    req.body?.deviceId?.toString() ||
    req.headers['x-device-id']?.toString() ||
    ''
  );
}

async function getCustomerProfile(req, res, next) {
  try {
    const profile = await getProfile(deviceIdFrom(req));
    res.json({ success: true, data: { profile } });
  } catch (error) {
    next(error);
  }
}

async function putCustomerProfile(req, res, next) {
  try {
    const profile = await upsertProfile({
      ...req.body,
      deviceId: deviceIdFrom(req),
    });
    res.json({
      success: true,
      message: 'Profile saved',
      data: { profile },
    });
  } catch (error) {
    next(error);
  }
}

async function deleteCustomerProfile(req, res, next) {
  try {
    const profile = await clearProfile(deviceIdFrom(req));
    res.json({
      success: true,
      message: 'Profile cleared',
      data: { profile },
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getCustomerProfile,
  putCustomerProfile,
  deleteCustomerProfile,
};
