const {
  validateRiderCoupon,
  redeemRiderCoupon,
} = require('../services/coupon.service');

async function postValidateCoupon(req, res, next) {
  try {
    const data = await validateRiderCoupon({
      code: req.body?.code,
      riderId: String(req.rider._id),
    });
    res.json({ success: true, data });
  } catch (error) {
    next(error);
  }
}

async function postRedeemCoupon(req, res, next) {
  try {
    const data = await redeemRiderCoupon({
      code: req.body?.code,
      rider: req.rider,
    });
    res.json({
      success: true,
      message: data.message,
      data,
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  postValidateCoupon,
  postRedeemCoupon,
};
