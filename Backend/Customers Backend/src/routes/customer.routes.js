const express = require('express');
const {
  getMarketplaceProducts,
  getMarketplaceShops,
  getMarketplaceProduct,
  getMarketplaceMarkets,
} = require('../controllers/marketplace.controller');
const {
  createCustomerEnquiry,
  getCustomerEnquiries,
  getCustomerEnquiry,
  uploadCustomerEnquiryPhoto,
} = require('../controllers/enquiry.controller');
const { uploadEnquiryPhoto } = require('../middleware/upload');
const AppError = require('../utils/AppError');
const {
  postEnquiryOrder,
  getCustomerEnquiryOrders,
} = require('../controllers/enquiryOrder.controller');
const {
  getCustomerProfile,
  putCustomerProfile,
  deleteCustomerProfile,
} = require('../controllers/profile.controller');
const {
  postCheckMobile,
  postRegister,
  postLogin,
  postForgotPassword,
  postChangePassword,
  getSession,
} = require('../controllers/auth.controller');
const {
  postSupportMessage,
  getMySupportMessages,
} = require('../controllers/support.controller');
const {
  postCustomerPriceRequest,
  getCustomerPriceRequests,
  getCustomerPriceBidSummary,
  deleteCustomerPriceRequestForProduct,
  postCustomerWithdrawPriceRequest,
} = require('../controllers/priceRequest.controller');
const {
  getCart,
  putCart,
  postCartItem,
  patchCartItem,
  deleteCartItem,
  deleteCart,
  postCheckout,
  getCustomerCartOrders,
  getCheckoutQuote,
} = require('../controllers/cart.controller');
const {
  getWishlist,
  putWishlist,
  postWishlistItem,
  deleteWishlistItem,
  postWishlistToggle,
} = require('../controllers/wishlist.controller');
const {
  getRecentViews,
  putRecentViews,
  postRecentView,
  deleteRecentViews,
} = require('../controllers/recentViews.controller');
const {
  getAddresses,
  putAddresses,
  postAddress,
  patchDefaultAddress,
  removeAddress,
} = require('../controllers/address.controller');
const {
  getUpiConfig,
  postUpiPaymentRequest,
  postUpiPaymentConfirm,
} = require('../controllers/upiPayment.controller');
const {
  getEligibility,
  postReturn,
  getCustomerReturns,
} = require('../controllers/returnRequest.controller');
const {
  createReview,
  listReviews,
  listMyReviews,
} = require('../controllers/review.controller');

const router = express.Router();

router.get('/products', getMarketplaceProducts);
router.get('/products/:id', getMarketplaceProduct);
router.get('/products/:productId/reviews', listReviews);
router.post('/products/:productId/reviews', createReview);
router.get('/reviews/my', listMyReviews);
router.get('/shops', getMarketplaceShops);
router.get('/markets', getMarketplaceMarkets);

router.post('/enquiries', createCustomerEnquiry);
router.post('/enquiries/photo', (req, res, next) => {
  uploadEnquiryPhoto(req, res, (err) => {
    if (err) {
      if (err.code === 'LIMIT_FILE_SIZE') {
        return next(new AppError('Enquiry photo must be under 5MB', 400));
      }
      return next(err);
    }
    return uploadCustomerEnquiryPhoto(req, res, next);
  });
});
router.get('/enquiries', getCustomerEnquiries);
router.get('/enquiries/:id', getCustomerEnquiry);

router.post('/price-requests', postCustomerPriceRequest);
router.get('/price-requests', getCustomerPriceRequests);
router.get('/price-requests/summary', getCustomerPriceBidSummary);
router.post(
  '/price-requests/product/:productId/withdraw-listed',
  postCustomerWithdrawPriceRequest
);
router.delete(
  '/price-requests/product/:productId',
  deleteCustomerPriceRequestForProduct
);

router.post('/enquiry-orders', postEnquiryOrder);
router.get('/enquiry-orders', getCustomerEnquiryOrders);

router.get('/profile', getCustomerProfile);
router.put('/profile', putCustomerProfile);
router.delete('/profile', deleteCustomerProfile);

router.post('/auth/check-mobile', postCheckMobile);
router.post('/auth/register', postRegister);
router.post('/auth/login', postLogin);
router.post('/auth/forgot-password', postForgotPassword);
router.post('/auth/change-password', postChangePassword);
router.get('/auth/session', getSession);

router.post('/support-messages', postSupportMessage);
router.get('/support-messages', getMySupportMessages);

router.get('/cart', getCart);
router.put('/cart', putCart);
router.post('/cart/items', postCartItem);
router.patch('/cart/items/:productId', patchCartItem);
router.delete('/cart/items/:productId', deleteCartItem);
router.delete('/cart', deleteCart);
router.get('/cart/checkout-quote', getCheckoutQuote);
router.post('/cart/checkout', postCheckout);
router.get('/cart-orders', getCustomerCartOrders);

router.get('/wishlist', getWishlist);
router.put('/wishlist', putWishlist);
router.post('/wishlist/items', postWishlistItem);
router.post('/wishlist/toggle', postWishlistToggle);
router.delete('/wishlist/items/:productId', deleteWishlistItem);

router.get('/recent-views', getRecentViews);
router.put('/recent-views', putRecentViews);
router.post('/recent-views', postRecentView);
router.delete('/recent-views', deleteRecentViews);

router.get('/addresses', getAddresses);
router.put('/addresses', putAddresses);
router.post('/addresses', postAddress);
router.patch('/addresses/:addressId/default', patchDefaultAddress);
router.delete('/addresses/:addressId', removeAddress);

router.get('/payments/upi-config', getUpiConfig);
router.post('/payments/upi-request', postUpiPaymentRequest);
router.post('/payments/upi-confirm', postUpiPaymentConfirm);

router.get('/returns', getCustomerReturns);
router.get('/cart-orders/:orderId/return-eligibility', getEligibility);
router.post('/cart-orders/:orderId/returns', postReturn);

module.exports = router;
