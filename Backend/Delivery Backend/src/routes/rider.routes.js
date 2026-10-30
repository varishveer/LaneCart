const express = require('express');
const { requireRider } = require('../middleware/riderAuth');
const {
  postRegister,
  postLogin,
  postForgotPassword,
  getMe,
  patchMe,
  postChangePassword,
} = require('../controllers/rider.controller');
const {
  getRiderCartOrders,
  postRiderCartOrderAccept,
  postRiderCartOrderReject,
  postRiderCartOrderPicked,
  patchRiderCartOrderDelivered,
  postRiderUnableToDeliver,
  getRiderDoorPayment,
  postRiderDoorPayment,
  getRiderReturns,
  postRiderReturnAction,
  patchRiderPresence,
  getEarnings,
} = require('../controllers/riderOrders.controller');
const {
  postValidateCoupon,
  postRedeemCoupon,
} = require('../controllers/coupon.controller');
const { uploadDeliveryProof, uploadUpiQr, uploadPaymentProof } = require('../middleware/upload');

const router = express.Router();

router.post('/register', uploadUpiQr, postRegister);
router.post('/login', postLogin);
router.post('/forgot-password', postForgotPassword);
router.get('/me', requireRider, getMe);
router.patch('/me', requireRider, patchMe);
router.post('/change-password', requireRider, postChangePassword);
router.patch('/presence', requireRider, patchRiderPresence);
router.get('/earnings', requireRider, getEarnings);
router.post('/coupons/validate', requireRider, postValidateCoupon);
router.post('/coupons/redeem', requireRider, postRedeemCoupon);
router.get('/returns', requireRider, getRiderReturns);
router.post('/returns/:id/action', requireRider, postRiderReturnAction);
router.get('/cart-orders', requireRider, getRiderCartOrders);
router.post(
  '/cart-orders/:id/accept',
  requireRider,
  postRiderCartOrderAccept
);
router.post(
  '/cart-orders/:id/reject',
  requireRider,
  postRiderCartOrderReject
);
router.post(
  '/cart-orders/:id/picked',
  requireRider,
  postRiderCartOrderPicked
);
router.post(
  '/cart-orders/:id/unable-to-deliver',
  requireRider,
  postRiderUnableToDeliver
);
router.patch(
  '/cart-orders/:id/delivered',
  requireRider,
  uploadDeliveryProof,
  patchRiderCartOrderDelivered
);
router.get(
  '/cart-orders/:id/door-payment',
  requireRider,
  getRiderDoorPayment
);
router.post(
  '/cart-orders/:id/door-payment',
  requireRider,
  uploadPaymentProof,
  postRiderDoorPayment
);

module.exports = router;
