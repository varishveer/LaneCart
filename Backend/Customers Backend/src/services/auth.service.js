const crypto = require('crypto');
const CustomerAccount = require('../models/CustomerAccount');
const CustomerProfile = require('../models/CustomerProfile');
const PasswordResetRequest = require('../models/PasswordResetRequest');
const AppError = require('../utils/AppError');
const { requireIndianMobile } = require('../utils/phone');
const { bindCustomerResources } = require('./customerBind.service');

function hashPassword(password) {
  const salt = crypto.randomBytes(16).toString('hex');
  const hash = crypto.scryptSync(String(password), salt, 64).toString('hex');
  return `${salt}:${hash}`;
}

function verifyPassword(password, stored) {
  if (!stored || !String(stored).includes(':')) return false;
  const [salt, hash] = String(stored).split(':');
  if (!salt || !hash) return false;
  const next = crypto.scryptSync(String(password), salt, 64).toString('hex');
  try {
    return crypto.timingSafeEqual(
      Buffer.from(hash, 'hex'),
      Buffer.from(next, 'hex')
    );
  } catch (_) {
    return false;
  }
}

function normalizeEmail(value) {
  return String(value || '')
    .trim()
    .toLowerCase();
}

function optionalEmail(value) {
  const email = normalizeEmail(value);
  if (!email) return '';
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    throw new AppError('Enter a valid email address', 400);
  }
  if (email.length > 120) {
    throw new AppError('Email is too long', 400);
  }
  return email;
}

function requirePassword(value) {
  const password = String(value || '');
  if (password.length < 6) {
    throw new AppError('Password must be at least 6 characters', 400);
  }
  if (password.length > 72) {
    throw new AppError('Password is too long', 400);
  }
  return password;
}

function deviceNameFromEmail(email) {
  const local = String(email || '').split('@')[0] || 'Customer';
  const cleaned = local.replace(/[._-]+/g, ' ').trim();
  if (cleaned.length >= 2) {
    return cleaned.slice(0, 80);
  }
  return 'Customer';
}

async function syncDeviceProfile({ deviceId, name, mobile }) {
  const id = String(deviceId || '').trim();
  if (!id || id.length < 8) return;
  await CustomerProfile.findOneAndUpdate(
    { deviceId: id },
    {
      deviceId: id,
      customerName: String(name || '').trim().slice(0, 80) || 'Customer',
      customerMobile: mobile,
    },
    { upsert: true, new: true, setDefaultsOnInsert: true }
  );
}

/** Force every device signed in with this mobile to clear on next refresh. */
async function clearSessionsForMobile(mobile) {
  await CustomerProfile.deleteMany({ customerMobile: mobile });
}

async function checkMobile(mobileRaw) {
  const mobile = requireIndianMobile(mobileRaw);
  const existing = await CustomerAccount.exists({ mobile });
  return {
    mobile,
    exists: Boolean(existing),
  };
}

async function registerAccount({
  mobile: mobileRaw,
  email: emailRaw,
  password: passwordRaw,
  name: nameRaw,
  deviceId,
}) {
  const mobile = requireIndianMobile(mobileRaw);
  const email = optionalEmail(emailRaw);
  const password = requirePassword(passwordRaw);

  const existingMobile = await CustomerAccount.findOne({ mobile }).lean();
  if (existingMobile) {
    throw new AppError(
      'An account already exists with this mobile number. Please log in.',
      409
    );
  }

  if (email) {
    const existingEmail = await CustomerAccount.findOne({ email }).lean();
    if (existingEmail) {
      throw new AppError(
        'An account already exists with this email. Please log in.',
        409
      );
    }
  }

  const name =
    String(nameRaw || '').trim().slice(0, 80) ||
    (email ? deviceNameFromEmail(email) : 'Customer');

  const account = await CustomerAccount.create({
    mobile,
    email: email || undefined,
    name,
    passwordHash: hashPassword(password),
    passwordRevision: 1,
  });

  await syncDeviceProfile({
    deviceId,
    name: account.name,
    mobile: account.mobile,
  });

  await bindCustomerResources({
    customerId: account._id.toString(),
    deviceId,
  });

  return account.toPublicJSON();
}

async function loginAccount({
  mobile: mobileRaw,
  password: passwordRaw,
  deviceId,
}) {
  const mobile = requireIndianMobile(mobileRaw);
  const password = String(passwordRaw || '');
  if (!password) {
    throw new AppError('Password is required', 400);
  }

  const account = await CustomerAccount.findOne({ mobile }).select(
    '+passwordHash'
  );
  if (!account || !verifyPassword(password, account.passwordHash)) {
    throw new AppError('Incorrect mobile number or password', 401);
  }

  await syncDeviceProfile({
    deviceId,
    name: account.name,
    mobile: account.mobile,
  });

  await bindCustomerResources({
    customerId: account._id.toString(),
    deviceId,
  });

  return account.toPublicJSON();
}

async function requestPasswordReset({ mobile: mobileRaw, deviceId }) {
  const mobile = requireIndianMobile(mobileRaw);
  const account = await CustomerAccount.findOne({ mobile });
  if (!account) {
    throw new AppError('No account found with this mobile number', 404);
  }

  const existingPending = await PasswordResetRequest.findOne({
    mobile,
    status: 'pending',
  }).sort({ createdAt: -1 });

  if (existingPending) {
    return {
      request: existingPending.toPublicJSON(),
      alreadyPending: true,
    };
  }

  const request = await PasswordResetRequest.create({
    mobile,
    accountId: account._id,
    customerName: account.name || '',
    customerEmail: account.email || '',
    deviceId: String(deviceId || '').trim(),
    status: 'pending',
  });

  return {
    request: request.toPublicJSON(),
    alreadyPending: false,
  };
}

async function changePassword({
  mobile: mobileRaw,
  oldPassword,
  newPassword,
  deviceId,
}) {
  const mobile = requireIndianMobile(mobileRaw);
  const current = String(oldPassword || '');
  if (!current) {
    throw new AppError('Enter your current password', 400);
  }
  const nextPassword = requirePassword(newPassword);

  const account = await CustomerAccount.findOne({ mobile }).select(
    '+passwordHash'
  );
  if (!account || !verifyPassword(current, account.passwordHash)) {
    throw new AppError('Current password is incorrect', 401);
  }

  if (verifyPassword(nextPassword, account.passwordHash)) {
    throw new AppError('New password must be different from the old password', 400);
  }

  account.passwordHash = hashPassword(nextPassword);
  account.passwordRevision = (account.passwordRevision || 1) + 1;
  await account.save();

  await clearSessionsForMobile(mobile);
  // Re-bind this device after password change so user stays signed in here?
  // Product asked: change password then continue — keep this device logged in.
  await syncDeviceProfile({
    deviceId,
    name: account.name,
    mobile: account.mobile,
  });

  await bindCustomerResources({
    customerId: account._id.toString(),
    deviceId,
  });

  return account.toPublicJSON();
}

async function listPasswordResetRequests({ status, limit = 50 } = {}) {
  const capped = Math.min(200, Math.max(1, Number(limit) || 50));
  const filter = {};
  if (status && ['pending', 'completed', 'rejected'].includes(status)) {
    filter.status = status;
  }
  const rows = await PasswordResetRequest.find(filter)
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

  const request = await PasswordResetRequest.findById(id);
  if (!request) throw new AppError('Reset request not found', 404);
  if (request.status !== 'pending') {
    throw new AppError('This reset request is already handled', 400);
  }

  if (reject) {
    request.status = 'rejected';
    request.adminNote = String(adminNote || '').trim().slice(0, 200);
    request.completedAt = new Date();
    await request.save();
    return request.toPublicJSON();
  }

  const password = requirePassword(newPassword);
  const account = await CustomerAccount.findById(request.accountId).select(
    '+passwordHash'
  );
  if (!account) {
    throw new AppError('Customer account no longer exists', 404);
  }

  account.passwordHash = hashPassword(password);
  account.passwordRevision = (account.passwordRevision || 1) + 1;
  await account.save();

  await clearSessionsForMobile(account.mobile);

  request.status = 'completed';
  request.adminNote = String(adminNote || '').trim().slice(0, 200);
  request.completedAt = new Date();
  await request.save();

  return {
    request: request.toPublicJSON(),
    account: account.toPublicJSON(),
    credentials: {
      mobile: account.mobile,
      password,
    },
  };
}

async function getSessionStatus({ mobile: mobileRaw, passwordRevision }) {
  const mobile = requireIndianMobile(mobileRaw);
  const account = await CustomerAccount.findOne({ mobile }).lean();
  if (!account) {
    return { valid: false, reason: 'account_missing' };
  }
  const current = account.passwordRevision || 1;
  const client = Number(passwordRevision) || 0;
  if (client > 0 && client !== current) {
    return {
      valid: false,
      reason: 'password_changed',
      passwordRevision: current,
    };
  }
  return {
    valid: true,
    passwordRevision: current,
    account: {
      id: account._id.toString(),
      mobile: account.mobile,
      email: account.email || '',
      name: account.name || '',
      passwordRevision: current,
    },
  };
}

module.exports = {
  checkMobile,
  registerAccount,
  loginAccount,
  requestPasswordReset,
  changePassword,
  listPasswordResetRequests,
  completePasswordReset,
  getSessionStatus,
};
