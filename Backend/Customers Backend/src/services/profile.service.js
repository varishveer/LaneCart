const CustomerProfile = require('../models/CustomerProfile');
const AppError = require('../utils/AppError');
const { requireIndianMobile } = require('../utils/phone');

function requireDeviceId(value) {
  const deviceId = String(value || '').trim();
  if (!deviceId || deviceId.length < 8) {
    throw new AppError('Valid deviceId is required', 400);
  }
  return deviceId;
}

async function upsertProfile(payload = {}) {
  const deviceId = requireDeviceId(payload.deviceId);
  const customerName = String(payload.customerName || '').trim().slice(0, 80);
  const customerMobile = requireIndianMobile(payload.customerMobile);

  if (customerName.length < 2) {
    throw new AppError('Name must be at least 2 characters', 400);
  }

  const profile = await CustomerProfile.findOneAndUpdate(
    { deviceId },
    { deviceId, customerName, customerMobile },
    { upsert: true, new: true, setDefaultsOnInsert: true }
  );

  return profile.toPublicJSON();
}

async function getProfile(deviceId) {
  const id = requireDeviceId(deviceId);
  const profile = await CustomerProfile.findOne({ deviceId: id });
  if (!profile) {
    return {
      deviceId: id,
      customerName: '',
      customerMobile: '',
    };
  }
  return profile.toPublicJSON();
}

async function clearProfile(deviceId) {
  const id = requireDeviceId(deviceId);
  await CustomerProfile.findOneAndDelete({ deviceId: id });
  return { deviceId: id, customerName: '', customerMobile: '' };
}

module.exports = {
  upsertProfile,
  getProfile,
  clearProfile,
};
