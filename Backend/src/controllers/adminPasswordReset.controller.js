const crypto = require('crypto');
const mongoose = require('mongoose');
const PasswordResetRequest = require('../models/PasswordResetRequest');
const CustomerAccount = require('../models/CustomerAccount');
const AppError = require('../utils/AppError');

function hashCustomerPassword(password) {
  const salt = crypto.randomBytes(16).toString('hex');
  const hash = crypto.scryptSync(String(password), salt, 64).toString('hex');
  return `${salt}:${hash}`;
}

async function listPasswordResets(req, res, next) {
  try {
    const status = String(req.query.status || '').toLowerCase();
    const limit = Math.min(200, Math.max(1, Number(req.query.limit) || 100));
    const filter = {};
    if (['pending', 'completed', 'rejected'].includes(status)) {
      filter.status = status;
    }

    const rows = await PasswordResetRequest.find(filter)
      .sort({ createdAt: -1 })
      .limit(limit);

    const allPending = await PasswordResetRequest.countDocuments({
      status: 'pending',
    });

    res.json({
      success: true,
      data: {
        requests: rows.map((row) => row.toPublicJSON()),
        stats: {
          showing: rows.length,
          pending: allPending,
        },
      },
    });
  } catch (error) {
    next(error);
  }
}

async function resolvePasswordReset(req, res, next) {
  try {
    const request = await PasswordResetRequest.findById(req.params.id);
    if (!request) {
      throw new AppError('Reset request not found', 404);
    }
    if (request.status !== 'pending') {
      throw new AppError('This reset request is already handled', 400);
    }

    const reject =
      req.body?.reject === true || req.body?.status === 'rejected';

    if (reject) {
      request.status = 'rejected';
      request.adminNote = String(req.body?.adminNote || '')
        .trim()
        .slice(0, 200);
      request.completedAt = new Date();
      await request.save();
      return res.json({
        success: true,
        message: 'Reset request rejected',
        data: { request: request.toPublicJSON() },
      });
    }

    const password = String(req.body?.newPassword || '').trim();
    if (password.length < 6) {
      throw new AppError('New password must be at least 6 characters', 400);
    }

    const account = await CustomerAccount.findById(request.accountId).select(
      '+passwordHash'
    );
    if (!account) {
      throw new AppError('Customer account no longer exists', 404);
    }

    account.passwordHash = hashCustomerPassword(password);
    account.passwordRevision = (account.passwordRevision || 1) + 1;
    await account.save();

    // Best-effort session clear (same collection Customers Backend uses).
    try {
      await mongoose.connection.db
        .collection('customerprofiles')
        .deleteMany({ customerMobile: account.mobile });
    } catch {
      // ignore
    }

    request.status = 'completed';
    request.adminNote = String(req.body?.adminNote || '').trim().slice(0, 200);
    request.completedAt = new Date();
    await request.save();

    res.json({
      success: true,
      message: 'Password updated',
      data: {
        request: request.toPublicJSON(),
        credentials: {
          mobile: account.mobile,
          password,
        },
      },
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  listPasswordResets,
  resolvePasswordReset,
};
