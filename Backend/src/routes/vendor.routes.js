const express = require('express');
const { registerShop } = require('../controllers/vendor.controller');
const {
  getHome,
  getCategories,
  createCategory,
  deleteCategory,
  getProducts,
} = require('../controllers/home.controller');
const {
  listInventory,
  createProduct,
  updateProduct,
  deleteProduct,
} = require('../controllers/inventory.controller');
const {
  listOrders,
  getOrderStats,
  getOrder,
  updateOrderStatus,
} = require('../controllers/order.controller');
const {
  getVendorCartOrders,
  patchVendorCartOrderStatus,
} = require('../controllers/cartOrderVendor.controller');
const {
  getVendorPriceRequests,
  patchVendorPriceRequest,
} = require('../controllers/priceRequest.controller');
const {
  getProfile,
  getProfileSales,
  updateProfile,
  changePassword,
  updateProfilePhoto,
  updateProfilePaymentQr,
} = require('../controllers/profile.controller');
const {
  getSubscriptionRequest,
  getSubscriptionPaymentPreview,
  requestSubscriptionChange,
  submitSubscriptionPaymentUtr,
  cancelSubscriptionRequest,
} = require('../controllers/subscription.controller');
const {
  getVendorReturns,
  getVendorReturnPaymentPreview,
  postVendorReturnChoose,
  postVendorReturnUtr,
  postVendorExchangeStep,
} = require('../controllers/vendorReturn.controller');
const {
  uploadShopPhoto,
  uploadProductPhotos,
  uploadRegisterPhotos,
  uploadPaymentQr,
} = require('../middleware/upload');
const { requireVendor } = require('../middleware/auth');

const router = express.Router();

router.post('/register', (req, res, next) => {
  uploadRegisterPhotos(req, res, (err) => {
    if (err) {
      if (err.code === 'LIMIT_FILE_SIZE') {
        return next(
          Object.assign(
            new Error('Each image (shop photo / payment QR) must be under 5MB'),
            {
              statusCode: 400,
              isOperational: true,
            }
          )
        );
      }
      return next(err);
    }
    return registerShop(req, res, next);
  });
});

router.get('/home', requireVendor, getHome);
router.get('/categories', requireVendor, getCategories);
router.post('/categories', requireVendor, createCategory);
router.delete('/categories/:categoryId', requireVendor, deleteCategory);
router.get('/products', requireVendor, getProducts);

// Inventory (Vendors tab in app)
router.get('/inventory', requireVendor, listInventory);
router.post('/inventory', requireVendor, (req, res, next) => {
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
    return createProduct(req, res, next);
  });
});
router.patch('/inventory/:id', requireVendor, (req, res, next) => {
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
    return updateProduct(req, res, next);
  });
});
router.delete('/inventory/:id', requireVendor, deleteProduct);

// Customer-app cart orders (shared Mongo CartOrder) — before /orders/:id
router.get('/cart-orders', requireVendor, getVendorCartOrders);
router.patch(
  '/cart-orders/:id/status',
  requireVendor,
  patchVendorCartOrderStatus
);

// Orders (Orders tab in app)
router.get('/orders', requireVendor, listOrders);
router.get('/orders/stats', requireVendor, getOrderStats);
router.get('/orders/:id', requireVendor, getOrder);
router.patch('/orders/:id/status', requireVendor, updateOrderStatus);

// Price bargain requests from customers
router.get('/price-requests', requireVendor, getVendorPriceRequests);
router.patch('/price-requests/:id', requireVendor, patchVendorPriceRequest);

// Return / exchange requests (shared ReturnRequest collection)
router.get('/returns', requireVendor, getVendorReturns);
router.get(
  '/returns/:id/payment-preview',
  requireVendor,
  getVendorReturnPaymentPreview
);
router.post('/returns/:id/choose', requireVendor, postVendorReturnChoose);
router.post('/returns/:id/utr', requireVendor, postVendorReturnUtr);
router.post(
  '/returns/:id/exchange-step',
  requireVendor,
  postVendorExchangeStep
);

// Profile (Profile tab in app)
router.get('/profile', requireVendor, getProfile);
router.get('/profile/sales', requireVendor, getProfileSales);
router.patch('/profile', requireVendor, updateProfile);
router.get('/profile/subscription/preview', requireVendor, getSubscriptionPaymentPreview);
router.get('/profile/subscription/request', requireVendor, getSubscriptionRequest);
router.post('/profile/subscription/request', requireVendor, requestSubscriptionChange);
router.patch('/profile/subscription/request/utr', requireVendor, submitSubscriptionPaymentUtr);
router.delete('/profile/subscription/request', requireVendor, cancelSubscriptionRequest);
router.patch('/profile/password', requireVendor, changePassword);
router.patch('/profile/photo', requireVendor, (req, res, next) => {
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
    return updateProfilePhoto(req, res, next);
  });
});
router.delete('/profile/photo', requireVendor, updateProfilePhoto);
router.patch('/profile/payment-qr', requireVendor, (req, res, next) => {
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
    return updateProfilePaymentQr(req, res, next);
  });
});
router.delete('/profile/payment-qr', requireVendor, updateProfilePaymentQr);

module.exports = router;
