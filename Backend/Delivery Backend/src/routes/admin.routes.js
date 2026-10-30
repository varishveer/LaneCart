const express = require('express');
const { requireAdmin } = require('../middleware/auth');
const {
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
} = require('../controllers/admin.controller');

const router = express.Router();

router.get('/overview', requireAdmin, getAdminDeliveryOverview);
router.get('/earnings', requireAdmin, getAdminEarnings);
router.get('/settlements', requireAdmin, getAdminRiderSettlements);
router.post('/riders/:id/settlements', requireAdmin, postAdminRiderSettlement);
router.get('/riders/:id/settlements', requireAdmin, getAdminRiderSettlements);
router.get('/rider-password-resets', requireAdmin, getAdminPasswordResets);
router.patch('/rider-password-resets/:id', requireAdmin, patchAdminPasswordReset);
router.get('/riders', requireAdmin, getAdminRiders);
router.get('/riders/:id/password-reset', requireAdmin, getAdminRiderPasswordReset);
router.patch(
  '/riders/:id/password-reset',
  requireAdmin,
  patchAdminRiderPasswordReset
);
router.patch('/riders/:id/password', requireAdmin, patchAdminRiderPassword);
router.patch('/riders/:id', requireAdmin, patchAdminRiderProfile);
router.get('/riders/:id', requireAdmin, getAdminRiderDetail);
router.post('/riders/:id/approve', requireAdmin, postApproveRider);
router.post('/riders/:id/reject', requireAdmin, postRejectRider);
router.post('/riders/:id/suspend', requireAdmin, postSuspendRider);
router.post('/riders/:id/unsuspend', requireAdmin, postUnsuspendRider);
router.get('/delivery-orders', requireAdmin, getAdminDeliveryOrders);
router.post(
  '/delivery-orders/:id/assign',
  requireAdmin,
  postAssignOrder
);
router.post(
  '/delivery-orders/:id/unassign',
  requireAdmin,
  postUnassignOrder
);
router.post(
  '/delivery-orders/:id/open-offer',
  requireAdmin,
  postOpenOffer
);

module.exports = router;
