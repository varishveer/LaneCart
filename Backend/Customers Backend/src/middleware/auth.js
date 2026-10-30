const jwt = require('jsonwebtoken');
const env = require('../config/env');
const AppError = require('../utils/AppError');
const Admin = require('../models/Admin');

function extractToken(req) {
  const header = req.headers.authorization;
  if (!header || !header.startsWith('Bearer ')) return null;
  return header.slice(7);
}

async function requireAdmin(req, res, next) {
  try {
    const token = extractToken(req);
    if (!token) throw new AppError('Authentication required', 401);

    const payload = jwt.verify(token, env.adminJwtSecret);
    if (payload.role !== 'admin') {
      throw new AppError('Admin access only', 403);
    }

    const admin = await Admin.findById(payload.sub);
    // Token is issued by vendor Backend — accept valid JWT even if this
    // service has no local Admin copy (shared secret trust).
    if (!admin) {
      req.admin = {
        _id: payload.sub,
        email: payload.email,
        role: 'admin',
        isActive: true,
      };
      req.auth = payload;
      return next();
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

module.exports = { requireAdmin };
