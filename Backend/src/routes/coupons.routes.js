const express = require('express');
const { requireVendor } = require('../middleware/auth');
const {
  validateCouponForApp,
  redeemCouponForApp,
} = require('../controllers/adminCoupon.controller');

const router = express.Router();

router.post('/validate', requireVendor, validateCouponForApp);
router.post('/redeem', requireVendor, redeemCouponForApp);

module.exports = router;
