const {
  listRidersForAdmin,
  getRiderDetailForAdmin,
  adminUpdateRiderProfile,
  approveRider,
  rejectRider,
  suspendRider,
  unsuspendRider,
  listPasswordResetRequests,
  completePasswordReset,
  adminResetRiderPassword,
  resolveRiderPasswordResetByRiderId,
} = require('../services/rider.service');
const {
  listDeliveryOrdersForAdmin,
  getDeliveryOverview,
  assignCartOrderToRider,
  unassignCartOrder,
  openDeliveryOffer,
  getAdminEarningsSummary,
} = require('../services/deliveryOrder.service');
const {
  recordRiderSettlement,
  listRiderSettlementsForAdmin,
} = require('../services/riderSettlement.service');

async function getAdminRiders(req, res, next) {
  try {
    const riders = await listRidersForAdmin({
      status: req.query.status?.toString(),
    });
    res.json({ success: true, data: { riders } });
  } catch (error) {
    next(error);
  }
}

async function getAdminRiderDetail(req, res, next) {
  try {
    const data = await getRiderDetailForAdmin(req.params.id);
    res.json({ success: true, data });
  } catch (error) {
    next(error);
  }
}

async function patchAdminRiderProfile(req, res, next) {
  try {
    const data = await adminUpdateRiderProfile({
      riderId: req.params.id,
      payload: req.body || {},
    });
    res.json({
      success: true,
      message: 'Rider profile updated',
      data,
    });
  } catch (error) {
    next(error);
  }
}

async function patchAdminRiderPassword(req, res, next) {
  try {
    const result = await adminResetRiderPassword({
      riderId: req.params.id,
      newPassword: req.body?.newPassword,
    });
    res.json({
      success: true,
      message: 'Rider password updated',
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

async function getAdminRiderPasswordReset(req, res, next) {
  try {
    const data = await getRiderDetailForAdmin(req.params.id);
    res.json({
      success: true,
      data: { request: data.passwordReset },
    });
  } catch (error) {
    next(error);
  }
}

async function patchAdminRiderPasswordReset(req, res, next) {
  try {
    const reject = req.body?.reject === true || req.body?.status === 'rejected';
    const result = await resolveRiderPasswordResetByRiderId({
      riderId: req.params.id,
      newPassword: req.body?.newPassword,
      adminNote: req.body?.adminNote,
      reject,
    });
    res.json({
      success: true,
      message: reject
        ? 'Reset request rejected'
        : 'Password updated from reset request',
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

async function postApproveRider(req, res, next) {
  try {
    const rider = await approveRider({
      riderId: req.params.id,
      adminId: req.admin?._id,
    });
    res.json({
      success: true,
      message: 'Rider approved',
      data: { rider },
    });
  } catch (error) {
    next(error);
  }
}

async function postRejectRider(req, res, next) {
  try {
    const rider = await rejectRider({
      riderId: req.params.id,
      rejectionReason: req.body?.rejectionReason,
    });
    res.json({
      success: true,
      message: 'Rider rejected',
      data: { rider },
    });
  } catch (error) {
    next(error);
  }
}

async function postSuspendRider(req, res, next) {
  try {
    const rider = await suspendRider({
      riderId: req.params.id,
      reason: req.body?.reason,
    });
    res.json({
      success: true,
      message: 'Rider suspended',
      data: { rider },
    });
  } catch (error) {
    next(error);
  }
}

async function postUnsuspendRider(req, res, next) {
  try {
    const rider = await unsuspendRider({ riderId: req.params.id });
    res.json({
      success: true,
      message: 'Rider reactivated',
      data: { rider },
    });
  } catch (error) {
    next(error);
  }
}

async function getAdminDeliveryOrders(req, res, next) {
  try {
    const orders = await listDeliveryOrdersForAdmin({
      status: req.query.status?.toString(),
      limit: req.query.limit,
    });
    res.json({
      success: true,
      data: { orders, total: orders.length },
    });
  } catch (error) {
    next(error);
  }
}

async function getAdminDeliveryOverview(req, res, next) {
  try {
    const overview = await getDeliveryOverview();
    res.json({ success: true, data: overview });
  } catch (error) {
    next(error);
  }
}

async function postAssignOrder(req, res, next) {
  try {
    const order = await assignCartOrderToRider({
      orderId: req.params.id,
      riderId: req.body?.riderId,
      admin: req.admin,
    });
    res.json({
      success: true,
      message: 'Order assigned to rider',
      data: { order },
    });
  } catch (error) {
    next(error);
  }
}

async function postUnassignOrder(req, res, next) {
  try {
    const order = await unassignCartOrder({
      orderId: req.params.id,
      reopenOffer: req.body?.reopenOffer !== false,
      admin: req.admin,
    });
    res.json({
      success: true,
      message: 'Rider unassigned',
      data: { order },
    });
  } catch (error) {
    next(error);
  }
}

async function postOpenOffer(req, res, next) {
  try {
    const order = await openDeliveryOffer({
      orderId: req.params.id,
      admin: req.admin,
    });
    res.json({
      success: true,
      message: 'Order opened for riders',
      data: { order },
    });
  } catch (error) {
    next(error);
  }
}

async function getAdminEarnings(req, res, next) {
  try {
    const data = await getAdminEarningsSummary({
      period: req.query.period?.toString() || 'today',
    });
    res.json({ success: true, data });
  } catch (error) {
    next(error);
  }
}

async function postAdminRiderSettlement(req, res, next) {
  try {
    const settlement = await recordRiderSettlement({
      riderId: req.params.id,
      type: req.body?.type,
      amount: req.body?.amount,
      note: req.body?.note,
      adminId: req.admin?._id,
      settledAt: req.body?.settledAt,
    });
    res.status(201).json({
      success: true,
      message:
        settlement.type === 'remittance'
          ? 'Rider remittance recorded (money paid to Lane Cart)'
          : 'Rider payout recorded (money paid by Lane Cart)',
      data: { settlement },
    });
  } catch (error) {
    next(error);
  }
}

async function getAdminRiderSettlements(req, res, next) {
  try {
    const settlements = await listRiderSettlementsForAdmin({
      riderId: req.query.riderId || req.params.id,
      limit: req.query.limit,
    });
    res.json({ success: true, data: { settlements } });
  } catch (error) {
    next(error);
  }
}

async function getAdminPasswordResets(req, res, next) {
  try {
    const requests = await listPasswordResetRequests({
      status: req.query?.status,
      limit: req.query?.limit,
    });
    res.json({ success: true, data: { requests } });
  } catch (error) {
    next(error);
  }
}

async function patchAdminPasswordReset(req, res, next) {
  try {
    const reject = req.body?.reject === true || req.body?.status === 'rejected';
    const result = await completePasswordReset({
      requestId: req.params.id,
      newPassword: req.body?.newPassword,
      adminNote: req.body?.adminNote,
      reject,
    });
    res.json({
      success: true,
      message: reject
        ? 'Reset request rejected'
        : 'Password reset completed — inform the rider manually with the new password.',
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getAdminRiders,
  getAdminRiderDetail,
  patchAdminRiderProfile,
  patchAdminRiderPassword,
  getAdminRiderPasswordReset,
  patchAdminRiderPasswordReset,
  postApproveRider,
  postRejectRider,
  postSuspendRider,
  postUnsuspendRider,
  getAdminDeliveryOrders,
  getAdminDeliveryOverview,
  postAssignOrder,
  postUnassignOrder,
  postOpenOffer,
  getAdminEarnings,
  postAdminRiderSettlement,
  getAdminRiderSettlements,
  getAdminPasswordResets,
  patchAdminPasswordReset,
};
