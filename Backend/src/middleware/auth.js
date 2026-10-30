const jwt = require('jsonwebtoken');
const env = require('../config/env');
const AppError = require('../utils/AppError');
const Vendor = require('../models/Vendor');
const Admin = require('../models/Admin');
const { syncSubscriptionStatus } = require('../services/billing.service');

function extractToken(req) {
  const header = req.headers.authorization;
  if (!header || !header.startsWith('Bearer ')) return null;
  return header.slice(7);
}

async function loadVendorFromToken(req) {
  const token = extractToken(req);
  if (!token) throw new AppError('Authentication required', 401);

  const payload = jwt.verify(token, env.jwtSecret);
  if (payload.role !== 'vendor') {
    throw new AppError('Vendor access only', 403);
  }

  const vendor = await Vendor.findById(payload.sub);
  if (!vendor) {
    throw new AppError('Session expired. Please login again.', 401);
  }

  await syncSubscriptionStatus(vendor);
  return vendor;
}

async function requireVendorSession(req, res, next) {
  try {
    const vendor = await loadVendorFromToken(req);

    if (vendor.status === 'rejected') {
      throw new AppError(
        'Your registration was rejected. Contact support for help.',
        403
      );
    }
    if (vendor.status === 'suspended') {
      throw new AppError('Your account is suspended. Contact support.', 403);
    }
    if (!['pending', 'active'].includes(vendor.status)) {
      throw new AppError('Vendor account is not available', 403);
    }

    req.vendor = vendor;
    next();
  } catch (error) {
    if (
      error.name === 'JsonWebTokenError' ||
      error.name === 'TokenExpiredError'
    ) {
      next(new AppError('Session expired. Please login again.', 401));
      return;
    }
    next(error);
  }
}

async function requireActiveVendor(req, res, next) {
  try {
    const vendor = await loadVendorFromToken(req);

    if (vendor.status !== 'active') {
      throw new AppError(
        'Your shop is pending approval. Full access unlocks after admin approval.',
        403
      );
    }

    req.vendor = vendor;
    next();
  } catch (error) {
    if (
      error.name === 'JsonWebTokenError' ||
      error.name === 'TokenExpiredError'
    ) {
      next(new AppError('Session expired. Please login again.', 401));
      return;
    }
    next(error);
  }
}

// Backwards-compatible alias used by vendor business routes.
const requireVendor = requireActiveVendor;

async function requireAdmin(req, res, next) {
  try {
    const token = extractToken(req);
    if (!token) throw new AppError('Authentication required', 401);

    const payload = jwt.verify(token, env.adminJwtSecret);
    if (payload.role !== 'admin') {
      throw new AppError('Admin access only', 403);
    }

    const admin = await Admin.findById(payload.sub);
    if (!admin) {
      throw new AppError('Session expired. Please login again.', 401);
    }
    if (!admin.isActive) {
      throw new AppError('Admin account is not active', 403);
    }

    req.admin = admin;
    req.auth = payload;
    next();
  } catch (error) {
    if (
      error.name === 'JsonWebTokenError' ||
      error.name === 'TokenExpiredError'
    ) {
      next(new AppError('Session expired. Please login again.', 401));
      return;
    }
    next(error);
  }
}

module.exports = {
  requireVendorSession,
  requireActiveVendor,
  requireVendor,
  requireAdmin,
};
