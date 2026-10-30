const crypto = require('crypto');
const jwt = require('jsonwebtoken');
const Rider = require('../models/Rider');
const RiderPasswordResetRequest = require('../models/RiderPasswordResetRequest');
const AppError = require('../utils/AppError');
const env = require('../config/env');

function generatePassword(phone) {
  const tail = String(phone).slice(-4);
  const suffix = String(crypto.randomInt(0, 10000)).padStart(4, '0');
  return `LC${tail}${suffix}`;
}

function signRiderToken(rider) {
  return jwt.sign(
    { sub: rider._id.toString(), role: 'rider', phone: rider.phone },
    env.riderJwtSecret,
    { expiresIn: env.riderJwtExpiresIn || '30d' }
  );
}

function normalizePhone(value) {
  return String(value || '').replace(/\D/g, '');
}

async function registerRider(payload = {}) {
  const phone = normalizePhone(payload.phone);
  if (phone.length !== 10) {
    throw new AppError('Enter a valid 10-digit phone number', 400);
  }
  if (!payload.fullName?.trim()) {
    throw new AppError('Full name is required', 400);
  }

  const existing = await Rider.findOne({ phone });
  if (existing) {
    throw new AppError('An account with this phone number already exists', 409);
  }

  const password = generatePassword(phone);
  const passwordHash = await Rider.hashPassword(password);

  const upiId = String(payload.upiId || '').trim();
  if (!upiId) {
    throw new AppError('UPI ID is required', 400);
  }

  const upiQrImageUrl = String(payload.upiQrImageUrl || '').trim();
  if (!upiQrImageUrl) {
    throw new AppError('UPI QR code image is required', 400);
  }

  const rider = await Rider.create({
    fullName: payload.fullName.trim(),
    phone,
    email: payload.email?.trim() || '',
    city: payload.city?.trim() || 'Lucknow',
    aadhaar: payload.aadhaar?.trim() || '',
    pan: payload.pan?.trim()?.toUpperCase() || '',
    vehicleType: payload.vehicleType?.trim() || 'Bike',
    vehicleNumber: payload.vehicleNumber?.trim()?.toUpperCase() || '',
    vehicleModel: payload.vehicleModel?.trim() || '',
    vehicleColor: payload.vehicleColor?.trim() || '',
    licence: payload.licence?.trim()?.toUpperCase() || '',
    rcStatus: payload.rcStatus?.trim() || 'Pending',
    insurance: payload.insurance?.trim() || 'Active',
    accountHolder: payload.accountHolder?.trim() || '',
    bankName: payload.bankName?.trim() || '',
    accountNumber: payload.accountNumber?.trim() || '',
    ifsc: payload.ifsc?.trim()?.toUpperCase() || '',
    upiId,
    upiQrImageUrl,
    payoutMode: payload.payoutMode?.trim() || 'Daily settlement',
    passwordHash,
    status: 'pending',
  });

  return {
    rider: rider.toPublicJSON(),
    credentials: { phone, password },
    token: signRiderToken(rider),
    accessMode: 'preview',
  };
}

async function loginRider({ phone, password }) {
  const normalized = normalizePhone(phone);
  const pass = String(password || '');
  if (normalized.length !== 10 || !pass) {
    throw new AppError('Phone and password are required', 400);
  }

  const rider = await Rider.findOne({ phone: normalized });
  if (!rider) {
    throw new AppError('No account found for this phone number', 404);
  }
  if (rider.status === 'rejected' || rider.status === 'suspended') {
    throw new AppError(
      rider.rejectionReason ||
        'Your account is not allowed to login. Contact support.',
      403
    );
  }

  const ok = await rider.comparePassword(pass);
  if (!ok) {
    throw new AppError('Incorrect password', 401);
  }

  return {
    rider: rider.toPublicJSON(),
    token: signRiderToken(rider),
    accessMode: rider.status === 'active' ? 'live' : 'preview',
  };
}

async function getRiderById(riderId) {
  const rider = await Rider.findById(riderId);
  if (!rider) {
    throw new AppError('Rider not found', 404);
  }
  if (rider.status === 'rejected' || rider.status === 'suspended') {
    throw new AppError('Your account is not active', 403);
  }
  return {
    rider: rider.toPublicJSON(),
    accessMode: rider.status === 'active' ? 'live' : 'preview',
  };
}

const PROFILE_FIELDS = [
  'fullName',
  'email',
  'city',
  'aadhaar',
  'pan',
  'vehicleType',
  'vehicleNumber',
  'vehicleModel',
  'vehicleColor',
  'licence',
  'rcStatus',
  'insurance',
  'accountHolder',
  'bankName',
  'accountNumber',
  'ifsc',
  'upiId',
  'upiQrImageUrl',
  'payoutMode',
];

function applyRiderProfileFields(rider, payload = {}) {
  for (const key of PROFILE_FIELDS) {
    if (payload[key] === undefined || payload[key] === null) continue;
    let value = String(payload[key]).trim();
    if (key === 'pan' || key === 'vehicleNumber' || key === 'licence' || key === 'ifsc') {
      value = value.toUpperCase();
    }
    if (key === 'fullName' && !value) {
      throw new AppError('Full name is required', 400);
    }
    rider[key] = value;
  }
}

async function updateRiderProfile({ riderId, payload = {} }) {
  const rider = await Rider.findById(riderId);
  if (!rider) throw new AppError('Rider not found', 404);
  if (rider.status === 'rejected' || rider.status === 'suspended') {
    throw new AppError('Your account is not active', 403);
  }

  applyRiderProfileFields(rider, payload);
  await rider.save();
  return {
    rider: rider.toPublicJSON(),
    accessMode: rider.status === 'active' ? 'live' : 'preview',
  };
}

/** Admin can correct KYC / vehicle / bank even if rider is suspended or pending. */
async function adminUpdateRiderProfile({ riderId, payload = {} }) {
  const rider = await Rider.findById(riderId);
  if (!rider) throw new AppError('Rider not found', 404);

  applyRiderProfileFields(rider, payload);
  await rider.save();
  return { rider: rider.toPublicJSON() };
}

/**
 * Logged-in rider changes password: current must match, then set new.
 */
async function changeRiderPassword({
  riderId,
  currentPassword,
  newPassword,
}) {
  const rider = await Rider.findById(riderId);
  if (!rider) throw new AppError('Rider not found', 404);
  if (rider.status === 'rejected' || rider.status === 'suspended') {
    throw new AppError('Your account is not active', 403);
  }

  const current = String(currentPassword || '');
  const next = String(newPassword || '');
  if (!current) {
    throw new AppError('Current password is required', 400);
  }
  if (next.length < 6) {
    throw new AppError('New password must be at least 6 characters', 400);
  }
  if (current === next) {
    throw new AppError(
      'New password must be different from the current password',
      400
    );
  }

  const ok = await rider.comparePassword(current);
  if (!ok) {
    throw new AppError('Current password is incorrect', 401);
  }

  rider.passwordHash = await Rider.hashPassword(next);
  await rider.save();
  return { changed: true };
}

async function listRidersForAdmin({ status = 'pending' } = {}) {
  const value = String(status || 'pending').toLowerCase();
  const filter =
    value === 'all'
      ? {}
      : {
          status: ['pending', 'active', 'rejected', 'suspended'].includes(value)
            ? value
            : 'pending',
        };

  const riders = await Rider.find(filter).sort({ createdAt: -1 });
  return riders.map((rider) => rider.toPublicJSON());
}

async function getRiderDetailForAdmin(riderId) {
  const rider = await Rider.findById(riderId);
  if (!rider) throw new AppError('Rider not found', 404);

  const pendingReset = await RiderPasswordResetRequest.findOne({
    riderId: rider._id,
    status: 'pending',
  }).sort({ createdAt: -1 });

  return {
    rider: rider.toPublicJSON(),
    passwordReset: pendingReset ? pendingReset.toPublicJSON() : null,
  };
}

async function adminResetRiderPassword({ riderId, newPassword }) {
  const rider = await Rider.findById(riderId);
  if (!rider) throw new AppError('Rider not found', 404);

  const password = String(newPassword || '').trim();
  if (password.length < 6) {
    throw new AppError('New password must be at least 6 characters', 400);
  }

  rider.passwordHash = await Rider.hashPassword(password);
  await rider.save();

  await RiderPasswordResetRequest.updateMany(
    { riderId: rider._id, status: 'pending' },
    {
      $set: {
        status: 'completed',
        adminNote: 'Completed via admin rider details',
        completedAt: new Date(),
      },
    }
  );

  return {
    rider: rider.toPublicJSON(),
    credentials: { phone: rider.phone, password },
  };
}

async function resolveRiderPasswordResetByRiderId({
  riderId,
  newPassword,
  adminNote,
  reject = false,
}) {
  const rider = await Rider.findById(riderId);
  if (!rider) throw new AppError('Rider not found', 404);

  const request = await RiderPasswordResetRequest.findOne({
    riderId: rider._id,
    status: 'pending',
  }).sort({ createdAt: -1 });

  if (!request) {
    throw new AppError('No pending password reset request', 404);
  }

  if (reject) {
    request.status = 'rejected';
    request.adminNote = String(adminNote || '').trim().slice(0, 200);
    request.completedAt = new Date();
    await request.save();
    return { request: request.toPublicJSON() };
  }

  return completePasswordReset({
    requestId: request._id.toString(),
    newPassword,
    adminNote,
    reject: false,
  });
}

async function approveRider({ riderId, adminId }) {
  const rider = await Rider.findById(riderId);
  if (!rider) throw new AppError('Rider not found', 404);
  if (rider.status !== 'pending') {
    throw new AppError('Only pending riders can be approved', 400);
  }

  rider.status = 'active';
  rider.approvedBy = adminId || null;
  rider.approvedAt = new Date();
  rider.rejectionReason = null;
  await rider.save();
  return rider.toPublicJSON();
}

async function rejectRider({ riderId, rejectionReason }) {
  const rider = await Rider.findById(riderId);
  if (!rider) throw new AppError('Rider not found', 404);
  if (rider.status !== 'pending') {
    throw new AppError('Only pending riders can be rejected', 400);
  }

  rider.status = 'rejected';
  rider.rejectionReason =
    String(rejectionReason || '').trim() || 'Registration rejected by admin';
  rider.isOnline = false;
  await rider.save();
  return rider.toPublicJSON();
}

async function suspendRider({ riderId, reason }) {
  const rider = await Rider.findById(riderId);
  if (!rider) throw new AppError('Rider not found', 404);
  if (rider.status !== 'active') {
    throw new AppError('Only active riders can be suspended', 400);
  }

  rider.status = 'suspended';
  rider.isOnline = false;
  rider.rejectionReason =
    String(reason || '').trim() || 'Suspended by admin';
  await rider.save();
  return rider.toPublicJSON();
}

async function unsuspendRider({ riderId }) {
  const rider = await Rider.findById(riderId);
  if (!rider) throw new AppError('Rider not found', 404);
  if (rider.status !== 'suspended') {
    throw new AppError('Only suspended riders can be reactivated', 400);
  }

  rider.status = 'active';
  rider.rejectionReason = null;
  await rider.save();
  return rider.toPublicJSON();
}

async function requestPasswordReset({ phone }) {
  const normalized = normalizePhone(phone);
  if (normalized.length !== 10) {
    throw new AppError('Enter a valid 10-digit phone number', 400);
  }

  const rider = await Rider.findOne({ phone: normalized });
  if (!rider) {
    throw new AppError('No account found with this phone number', 404);
  }
  if (rider.status === 'rejected') {
    throw new AppError(
      rider.rejectionReason ||
        'This account was rejected. Contact Lane Cart support.',
      403
    );
  }

  const existingPending = await RiderPasswordResetRequest.findOne({
    phone: normalized,
    status: 'pending',
  }).sort({ createdAt: -1 });

  if (existingPending) {
    return {
      request: existingPending.toPublicJSON(),
      alreadyPending: true,
    };
  }

  const request = await RiderPasswordResetRequest.create({
    phone: normalized,
    riderId: rider._id,
    riderName: rider.fullName || '',
    status: 'pending',
  });

  return {
    request: request.toPublicJSON(),
    alreadyPending: false,
  };
}

async function listPasswordResetRequests({ status, limit = 50 } = {}) {
  const capped = Math.min(200, Math.max(1, Number(limit) || 50));
  const filter = {};
  if (status && ['pending', 'completed', 'rejected'].includes(status)) {
    filter.status = status;
  }
  const rows = await RiderPasswordResetRequest.find(filter)
    .sort({ createdAt: -1 })
    .limit(capped);
  return rows.map((row) => row.toPublicJSON());
}

async function completePasswordReset({
  requestId,
  newPassword,
  adminNote,
  reject = false,
}) {
  const id = String(requestId || '').trim();
  if (!id) throw new AppError('Request id is required', 400);

  const request = await RiderPasswordResetRequest.findById(id);
  if (!request) throw new AppError('Reset request not found', 404);
  if (request.status !== 'pending') {
    throw new AppError('This reset request is already handled', 400);
  }

  if (reject) {
    request.status = 'rejected';
    request.adminNote = String(adminNote || '').trim().slice(0, 200);
    request.completedAt = new Date();
    await request.save();
    return { request: request.toPublicJSON() };
  }

  const password = String(newPassword || '').trim();
  if (password.length < 6) {
    throw new AppError('New password must be at least 6 characters', 400);
  }

  const rider = await Rider.findById(request.riderId);
  if (!rider) {
    throw new AppError('Rider account no longer exists', 404);
  }

  rider.passwordHash = await Rider.hashPassword(password);
  await rider.save();

  request.status = 'completed';
  request.adminNote = String(adminNote || '').trim().slice(0, 200);
  request.completedAt = new Date();
  await request.save();

  return {
    request: request.toPublicJSON(),
    rider: rider.toPublicJSON(),
    credentials: {
      phone: rider.phone,
      password,
    },
  };
}

module.exports = {
  registerRider,
  loginRider,
  getRiderById,
  updateRiderProfile,
  adminUpdateRiderProfile,
  changeRiderPassword,
  listRidersForAdmin,
  getRiderDetailForAdmin,
  approveRider,
  rejectRider,
  suspendRider,
  unsuspendRider,
  requestPasswordReset,
  listPasswordResetRequests,
  completePasswordReset,
  adminResetRiderPassword,
  resolveRiderPasswordResetByRiderId,
  generatePassword,
};
