const express = require('express');
const {
  adminLogin,
  adminMe,
  getDashboardStats,
  listVendors,
  approveVendor,
  rejectVendor,
  deleteVendor,
} = require('../controllers/admin.controller');
const {
  getVendorProfileForAdmin,
  revealVendorPasswordForAdmin,
  updateVendorProfileForAdmin,
  updateVendorSubscriptionForAdmin,
  updateVendorBillingModeForAdmin,
  adminResetVendorPassword,
  updateVendorStatusForAdmin,
  updateVendorPhotoForAdmin,
  updateVendorPaymentQrForAdmin,
} = require('../controllers/profile.controller');
const {
  adminListSubscriptionRequests,
  adminApproveSubscriptionRequest,
  adminRejectSubscriptionRequest,
} = require('../controllers/subscription.controller');
const {
  uploadShopPhoto,
  uploadProductPhotos,
  uploadPaymentQr,
} = require('../middleware/upload');
const {
  getVendorHome,
  updateVendorShop,
  createVendorCategory,
  deleteVendorCategory,
  createVendorProduct,
  updateVendorProduct,
  deleteVendorProduct,
  createVendorOrder,
  listVendorOrdersForAdmin,
  updateVendorOrderStatusForAdmin,
} = require('../controllers/adminCatalog.controller');
const {
  getAdminMarketplaceOverview,
  listMarketplaceOrdersForAdmin,
} = require('../controllers/marketplace.controller');
const {
  listEnquiriesForAdmin,
  updateEnquiryForAdmin,
} = require('../controllers/enquiry.controller');
const { requireAdmin } = require('../middleware/auth');
const {
  listRiders,
  getRiderDetail,
  approveRider,
  rejectRider,
  suspendRider,
  unsuspendRider,
  resetRiderPassword,
  getRiderPasswordReset,
  resolveRiderPasswordReset,
} = require('../controllers/adminRider.controller');
const {
  listPasswordResets,
  resolvePasswordReset,
} = require('../controllers/adminPasswordReset.controller');
const {
  listSupportMessages,
  updateSupportMessage,
} = require('../controllers/adminSupport.controller');
const {
  listCoupons,
  createCoupon,
  updateCoupon,
  deleteCoupon,
} = require('../controllers/adminCoupon.controller');
const {
  getAdminVendorEarnings,
  getAdminVendorEarningsById,
} = require('../controllers/adminVendorEarnings.controller');
const {
  getAdminReviews,
  patchAdminReviewStatus,
} = require('../controllers/review.controller');

const router = express.Router();

router.post('/login', adminLogin);

router.use(requireAdmin);

router.get('/me', adminMe);
router.get('/dashboard', getDashboardStats);
router.get('/marketplace', getAdminMarketplaceOverview);
router.get('/marketplace/orders', listMarketplaceOrdersForAdmin);
router.get('/enquiries', listEnquiriesForAdmin);
router.patch('/enquiries/:id', updateEnquiryForAdmin);
router.get('/vendors', listVendors);
router.get('/vendors/earnings', getAdminVendorEarnings);
router.get('/riders', listRiders);
router.get('/riders/:id/password-reset', getRiderPasswordReset);
router.patch('/riders/:id/password-reset', resolveRiderPasswordReset);
router.get('/riders/:id', getRiderDetail);
router.post('/riders/:id/approve', approveRider);
router.post('/riders/:id/reject', rejectRider);
router.post('/riders/:id/suspend', suspendRider);
router.post('/riders/:id/unsuspend', unsuspendRider);
router.patch('/riders/:id/password', resetRiderPassword);
router.get('/password-resets', listPasswordResets);
router.patch('/password-resets/:id', resolvePasswordReset);
router.get('/support-messages', listSupportMessages);
router.patch('/support-messages/:id', updateSupportMessage);
const {
  listAdminCategories,
  createCategory: adminCreateCategory,
  updateCategory: adminUpdateCategory,
  deleteCategory: adminDeleteCategory,
} = require('../controllers/category.controller');
const {
  listAdminMarkets,
  createMarket: adminCreateMarket,
  updateMarket: adminUpdateMarket,
  deleteMarket: adminDeleteMarket,
} = require('../controllers/market.controller');

router.get('/coupons', listCoupons);
router.post('/coupons', createCoupon);
router.patch('/coupons/:id', updateCoupon);
router.delete('/coupons/:id', deleteCoupon);

router.get('/categories', listAdminCategories);
router.post('/categories', adminCreateCategory);
router.patch('/categories/:id', adminUpdateCategory);
router.delete('/categories/:id', adminDeleteCategory);

router.get('/markets', listAdminMarkets);
router.post('/markets', adminCreateMarket);
router.patch('/markets/:id', adminUpdateMarket);
router.delete('/markets/:id', adminDeleteMarket);
router.get('/subscriptions', adminListSubscriptionRequests);
router.post('/subscriptions/:id/approve', adminApproveSubscriptionRequest);
router.post('/subscriptions/:id/reject', adminRejectSubscriptionRequest);
router.post('/vendors/:id/approve', approveVendor);
router.post('/vendors/:id/reject', rejectVendor);
router.delete('/vendors/:id', deleteVendor);

// Vendor home / catalog management (powers vendor app Home screen)
router.get('/vendors/:id/earnings', getAdminVendorEarningsById);
router.get('/vendors/:id/home', getVendorHome);
router.get('/vendors/:id/profile', getVendorProfileForAdmin);
router.post('/vendors/:id/profile/reveal-password', revealVendorPasswordForAdmin);
router.patch('/vendors/:id/profile', updateVendorProfileForAdmin);
router.patch('/vendors/:id/profile/subscription', updateVendorSubscriptionForAdmin);
router.patch('/vendors/:id/profile/billing-mode', updateVendorBillingModeForAdmin);
router.patch('/vendors/:id/profile/password', adminResetVendorPassword);
router.patch('/vendors/:id/profile/status', updateVendorStatusForAdmin);
router.patch('/vendors/:id/profile/photo', (req, res, next) => {
  uploadShopPhoto(req, res, (err) => {
    if (err) {
      if (err.code === 'LIMIT_FILE_SIZE') {
        return next(
          Object.assign(new Error('Shop photo must be under 5MB'), {
            statusCode: 400,
            isOperational: true,
          })
        );
      }
      return next(err);
    }
    return updateVendorPhotoForAdmin(req, res, next);
  });
});
router.delete('/vendors/:id/profile/photo', updateVendorPhotoForAdmin);
router.patch('/vendors/:id/profile/payment-qr', (req, res, next) => {
  uploadPaymentQr(req, res, (err) => {
    if (err) {
      if (err.code === 'LIMIT_FILE_SIZE') {
        return next(
          Object.assign(new Error('Payment QR must be under 5MB'), {
            statusCode: 400,
            isOperational: true,
          })
        );
      }
      return next(err);
    }
    return updateVendorPaymentQrForAdmin(req, res, next);
  });
});
router.delete('/vendors/:id/profile/payment-qr', updateVendorPaymentQrForAdmin);
router.patch('/vendors/:id/shop', updateVendorShop);
router.post('/vendors/:id/categories', createVendorCategory);
router.delete('/vendors/:id/categories/:categoryId', deleteVendorCategory);
function handleProductPhotoUpload(req, res, next) {
  uploadProductPhotos(req, res, (err) => {
    if (err) {
      if (err.code === 'LIMIT_FILE_SIZE') {
        return next(
          Object.assign(new Error('Each product photo must be under 5MB'), {
            statusCode: 400,
            isOperational: true,
          })
        );
      }
      if (err.code === 'LIMIT_UNEXPECTED_FILE') {
        return next(
          Object.assign(new Error('Maximum 4 product photos allowed'), {
            statusCode: 400,
            isOperational: true,
          })
        );
      }
      return next(err);
    }
    return next();
  });
}

router.post(
  '/vendors/:id/products',
  handleProductPhotoUpload,
  createVendorProduct
);
router.patch(
  '/vendors/:id/products/:productId',
  handleProductPhotoUpload,
  updateVendorProduct
);
router.delete('/vendors/:id/products/:productId', deleteVendorProduct);
router.post('/vendors/:id/orders', createVendorOrder);
router.get('/vendors/:id/orders', listVendorOrdersForAdmin);
router.patch('/vendors/:id/orders/:orderId/status', updateVendorOrderStatusForAdmin);

router.get('/reviews', getAdminReviews);
router.patch('/reviews/:reviewId/status', patchAdminReviewStatus);

module.exports = router;
