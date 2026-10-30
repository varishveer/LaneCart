const Rider = require('../models/Rider');
const RiderPasswordResetRequest = require('../models/RiderPasswordResetRequest');
const AppError = require('../utils/AppError');

function toAdminRider(rider) {
  return {
    ...rider.toPublicJSON(),
    upiQrImageUrl: rider.upiQrImageUrl || '',
    isOnline: !!rider.isOnline,
    lastOnlineAt: rider.lastOnlineAt || null,
  };
}

async function listRiders(req, res, next) {
  try {
    const status = String(req.query.status || 'pending').toLowerCase();
    const filter =
      status === 'all'
        ? {}
        : {
            status: ['pending', 'active', 'rejected', 'suspended'].includes(
              status
            )
              ? status
              : 'pending',
          };

    const riders = await Rider.find(filter).sort({ createdAt: -1 });
    res.json({
      success: true,
      data: {
        riders: riders.map(toAdminRider),
      },
    });
  } catch (error) {
    next(error);
  }
}

async function getRiderDetail(req, res, next) {
  try {
    const rider = await Rider.findById(req.params.id);
    if (!rider) {
      throw new AppError('Rider not found', 404);
    }

    const pendingReset = await RiderPasswordResetRequest.findOne({
      riderId: rider._id,
      status: 'pending',
    }).sort({ createdAt: -1 });

    res.json({
      success: true,
      data: {
        rider: toAdminRider(rider),
        passwordReset: pendingReset ? pendingReset.toPublicJSON() : null,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function approveRider(req, res, next) {
  try {
    const rider = await Rider.findById(req.params.id);
    if (!rider) {
      throw new AppError('Rider not found', 404);
    }
    if (rider.status !== 'pending') {
      throw new AppError('Only pending riders can be approved', 400);
    }

    rider.status = 'active';
    rider.approvedBy = req.admin._id;
    rider.approvedAt = new Date();
    rider.rejectionReason = null;
    await rider.save();

    res.json({
      success: true,
      message: 'Rider approved',
      data: { rider: toAdminRider(rider) },
    });
  } catch (error) {
    next(error);
  }
}

async function rejectRider(req, res, next) {
  try {
    const rider = await Rider.findById(req.params.id);
    if (!rider) {
      throw new AppError('Rider not found', 404);
    }
    if (rider.status !== 'pending') {
      throw new AppError('Only pending riders can be rejected', 400);
    }

    rider.status = 'rejected';
    rider.rejectionReason =
      String(req.body?.rejectionReason || '').trim() ||
      'Registration rejected by admin';
    rider.isOnline = false;
    await rider.save();

    res.json({
      success: true,
      message: 'Rider rejected',
      data: { rider: toAdminRider(rider) },
    });
  } catch (error) {
    next(error);
  }
}

async function suspendRider(req, res, next) {
  try {
    const rider = await Rider.findById(req.params.id);
    if (!rider) {
      throw new AppError('Rider not found', 404);
    }
    if (rider.status !== 'active') {
      throw new AppError('Only active riders can be suspended', 400);
    }

    rider.status = 'suspended';
    rider.rejectionReason =
      String(req.body?.reason || '').trim() || 'Suspended by admin';
    rider.isOnline = false;
    await rider.save();

    res.json({
      success: true,
      message: 'Rider suspended',
      data: { rider: toAdminRider(rider) },
    });
  } catch (error) {
    next(error);
  }
}

async function unsuspendRider(req, res, next) {
  try {
    const rider = await Rider.findById(req.params.id);
    if (!rider) {
      throw new AppError('Rider not found', 404);
    }
    if (rider.status !== 'suspended') {
      throw new AppError('Only suspended riders can be reactivated', 400);
    }

    rider.status = 'active';
    rider.rejectionReason = null;
    await rider.save();

    res.json({
      success: true,
      message: 'Rider reactivated',
      data: { rider: toAdminRider(rider) },
    });
  } catch (error) {
    next(error);
  }
}

async function resetRiderPassword(req, res, next) {
  try {
    const rider = await Rider.findById(req.params.id);
    if (!rider) {
      throw new AppError('Rider not found', 404);
    }

    const password = String(req.body?.newPassword || '').trim();
    if (password.length < 6) {
      throw new AppError('New password must be at least 6 characters', 400);
    }

    rider.passwordHash = await Rider.hashPassword(password);
    await rider.save();

    // Close any pending reset requests for this rider.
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

    res.json({
      success: true,
      message: 'Rider password updated',
      data: {
        rider: toAdminRider(rider),
        credentials: {
          phone: rider.phone,
          password,
        },
      },
    });
  } catch (error) {
    next(error);
  }
}

async function getRiderPasswordReset(req, res, next) {
  try {
    const rider = await Rider.findById(req.params.id).select('_id phone');
    if (!rider) {
      throw new AppError('Rider not found', 404);
    }

    const pending = await RiderPasswordResetRequest.findOne({
      riderId: rider._id,
      status: 'pending',
    }).sort({ createdAt: -1 });

    res.json({
      success: true,
      data: {
        request: pending ? pending.toPublicJSON() : null,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function resolveRiderPasswordReset(req, res, next) {
  try {
    const rider = await Rider.findById(req.params.id);
    if (!rider) {
      throw new AppError('Rider not found', 404);
    }

    const request = await RiderPasswordResetRequest.findOne({
      riderId: rider._id,
      status: 'pending',
    }).sort({ createdAt: -1 });

    if (!request) {
      throw new AppError('No pending password reset request', 404);
    }

    const reject = req.body?.reject === true || req.body?.status === 'rejected';
    if (reject) {
      request.status = 'rejected';
      request.adminNote = String(req.body?.adminNote || '').trim().slice(0, 200);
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

    rider.passwordHash = await Rider.hashPassword(password);
    await rider.save();

    request.status = 'completed';
    request.adminNote = String(req.body?.adminNote || '').trim().slice(0, 200);
    request.completedAt = new Date();
    await request.save();

    res.json({
      success: true,
      message: 'Password updated from reset request',
      data: {
        request: request.toPublicJSON(),
        credentials: {
          phone: rider.phone,
          password,
        },
      },
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  listRiders,
  getRiderDetail,
  approveRider,
  rejectRider,
  suspendRider,
  unsuspendRider,
  resetRiderPassword,
  getRiderPasswordReset,
  resolveRiderPasswordReset,
};
