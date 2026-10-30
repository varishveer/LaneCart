const express = require('express');
const { requireAdmin } = require('../middleware/auth');
const {
  getAdminMarketplaceOverview,
} = require('../controllers/adminMarketplace.controller');
const {
  getAdminCartOrders,
  patchAdminCartOrderStatus,
  patchAdminCartOrderPayment,
  postAdminCartOrderSendToVendor,
} = require('../controllers/adminCart.controller');
const {
  getAdminEnquiries,
  patchAdminEnquiry,
} = require('../controllers/enquiry.controller');
const {
  getAdminEnquiryOrders,
  patchAdminEnquiryOrderStatus,
} = require('../controllers/enquiryOrder.controller');
const {
  getAdminSupportMessages,
  patchAdminSupportMessage,
} = require('../controllers/support.controller');
const {
  getAdminPriceRequests,
  getAdminPriceRequestUser,
  patchAdminPriceRequest,
} = require('../controllers/priceRequest.controller');
const { getAdminWishlists } = require('../controllers/wishlist.controller');
const { getAdminAddresses } = require('../controllers/address.controller');
const {
  getAdminPasswordResets,
  patchAdminPasswordReset,
} = require('../controllers/auth.controller');

const {
  getAdminCheckoutCharges,
  postAdminCheckoutCharge,
  patchAdminCheckoutCharge,
  deleteAdminCheckoutCharge,
} = require('../controllers/checkoutCharge.controller');
const {
  getAdminCoupons,
  postAdminCoupon,
  patchAdminCoupon,
  deleteAdminCoupon,
} = require('../controllers/coupon.controller');
const {
  getAdminUpiPayments,
  patchAdminUpiPayment,
} = require('../controllers/upiPayment.controller');
const {
  getAdminReturns,
  patchAdminReturn,
} = require('../controllers/returnRequest.controller');
const {
  getAdminReviews,
  patchAdminReviewStatus,
} = require('../controllers/review.controller');

const router = express.Router();

router.get('/marketplace', requireAdmin, getAdminMarketplaceOverview);

router.get('/cart-orders', requireAdmin, getAdminCartOrders);
router.patch(
  '/cart-orders/:id/status',
  requireAdmin,
  patchAdminCartOrderStatus
);
router.patch(
  '/cart-orders/:id/payment',
  requireAdmin,
  patchAdminCartOrderPayment
);
router.post(
  '/cart-orders/:id/send-to-vendor',
  requireAdmin,
  postAdminCartOrderSendToVendor
);

router.get('/enquiries', requireAdmin, getAdminEnquiries);
router.patch('/enquiries/:id', requireAdmin, patchAdminEnquiry);

router.get('/enquiry-orders', requireAdmin, getAdminEnquiryOrders);
router.patch(
  '/enquiry-orders/:id/status',
  requireAdmin,
  patchAdminEnquiryOrderStatus
);

router.get('/price-requests', requireAdmin, getAdminPriceRequests);
router.get(
  '/price-requests/users/:deviceId',
  requireAdmin,
  getAdminPriceRequestUser
);
router.patch('/price-requests/:id', requireAdmin, patchAdminPriceRequest);

router.get('/support-messages', requireAdmin, getAdminSupportMessages);
router.patch('/support-messages/:id', requireAdmin, patchAdminSupportMessage);

router.get('/wishlists', requireAdmin, getAdminWishlists);
router.get('/addresses', requireAdmin, getAdminAddresses);
router.get('/password-resets', requireAdmin, getAdminPasswordResets);
router.patch('/password-resets/:id', requireAdmin, patchAdminPasswordReset);

router.get('/checkout-charges', requireAdmin, getAdminCheckoutCharges);
router.post('/checkout-charges', requireAdmin, postAdminCheckoutCharge);
router.patch('/checkout-charges/:id', requireAdmin, patchAdminCheckoutCharge);
router.delete('/checkout-charges/:id', requireAdmin, deleteAdminCheckoutCharge);

router.get('/coupons', requireAdmin, getAdminCoupons);
router.post('/coupons', requireAdmin, postAdminCoupon);
router.patch('/coupons/:id', requireAdmin, patchAdminCoupon);
router.delete('/coupons/:id', requireAdmin, deleteAdminCoupon);

router.get('/upi-payments', requireAdmin, getAdminUpiPayments);
router.patch('/upi-payments/:id', requireAdmin, patchAdminUpiPayment);

router.get('/returns', requireAdmin, getAdminReturns);
router.patch('/returns/:id', requireAdmin, patchAdminReturn);

router.get('/reviews', requireAdmin, getAdminReviews);
router.patch('/reviews/:reviewId/status', requireAdmin, patchAdminReviewStatus);

module.exports = router;
