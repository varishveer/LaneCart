const crypto = require('crypto');
const jwt = require('jsonwebtoken');
const Rider = require('../models/Rider');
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
    env.jwtSecret,
    { expiresIn: env.jwtExpiresIn || '30d' }
  );
}

function normalizePhone(value) {
  return String(value || '').replace(/\D/g, '');
}

async function registerRider(req, res, next) {
  try {
    const body = req.body || {};
    const phone = normalizePhone(body.phone);
    if (phone.length !== 10) {
      throw new AppError('Enter a valid 10-digit phone number', 400);
    }
    if (!body.fullName?.trim()) {
      throw new AppError('Full name is required', 400);
    }

    const existing = await Rider.findOne({ phone });
    if (existing) {
      throw new AppError('An account with this phone number already exists', 409);
    }

    const password = generatePassword(phone);
    const passwordHash = await Rider.hashPassword(password);

    const rider = await Rider.create({
      fullName: body.fullName.trim(),
      phone,
      email: body.email?.trim() || '',
      city: body.city?.trim() || 'Lucknow',
      aadhaar: body.aadhaar?.trim() || '',
      pan: body.pan?.trim()?.toUpperCase() || '',
      vehicleType: body.vehicleType?.trim() || 'Bike',
      vehicleNumber: body.vehicleNumber?.trim()?.toUpperCase() || '',
      vehicleModel: body.vehicleModel?.trim() || '',
      vehicleColor: body.vehicleColor?.trim() || '',
      licence: body.licence?.trim()?.toUpperCase() || '',
      rcStatus: body.rcStatus?.trim() || 'Pending',
      insurance: body.insurance?.trim() || 'Active',
      accountHolder: body.accountHolder?.trim() || '',
      bankName: body.bankName?.trim() || '',
      accountNumber: body.accountNumber?.trim() || '',
      ifsc: body.ifsc?.trim()?.toUpperCase() || '',
      upiId: body.upiId?.trim() || '',
      payoutMode: body.payoutMode?.trim() || 'Daily settlement',
      passwordHash,
      status: 'pending',
    });

    const token = signRiderToken(rider);

    res.status(201).json({
      success: true,
      message: 'Registration submitted. Waiting for admin approval.',
      data: {
        rider: rider.toPublicJSON(),
        credentials: {
          phone,
          password,
        },
        token,
        accessMode: 'preview',
      },
    });
  } catch (error) {
    next(error);
  }
}

async function loginRider(req, res, next) {
  try {
    const phone = normalizePhone(req.body?.phone);
    const password = String(req.body?.password || '');
    if (phone.length !== 10 || !password) {
      throw new AppError('Phone and password are required', 400);
    }

    const rider = await Rider.findOne({ phone });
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

    const ok = await rider.comparePassword(password);
    if (!ok) {
      throw new AppError('Incorrect password', 401);
    }

    const token = signRiderToken(rider);
    res.json({
      success: true,
      message: 'Login successful',
      data: {
        rider: rider.toPublicJSON(),
        token,
        accessMode: rider.status === 'active' ? 'live' : 'preview',
      },
    });
  } catch (error) {
    next(error);
  }
}

async function getRiderMe(req, res, next) {
  try {
    const rider = await Rider.findById(req.riderId);
    if (!rider) {
      throw new AppError('Rider not found', 404);
    }
    if (rider.status === 'rejected' || rider.status === 'suspended') {
      throw new AppError('Your account is not active', 403);
    }
    res.json({
      success: true,
      data: {
        rider: rider.toPublicJSON(),
        accessMode: rider.status === 'active' ? 'live' : 'preview',
      },
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  registerRider,
  loginRider,
  getRiderMe,
};
