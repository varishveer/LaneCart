const {
  listCouponsForAdmin,
  createCoupon,
  updateCoupon,
  deleteCoupon,
} = require('../services/coupon.service');

async function getAdminCoupons(req, res, next) {
  try {
    // Prefer Main Backend admin UI (/api/admin/coupons on :2000).
    // This Customers route remains for compatibility; same Mongo `coupons`.
    const coupons = await listCouponsForAdmin({
      status: req.query.status,
      q: req.query.q,
      limit: req.query.limit,
    });
    res.json({ success: true, data: { coupons } });
  } catch (error) {
    next(error);
  }
}

async function postAdminCoupon(req, res, next) {
  try {
    const result = await createCoupon(req.body || {}, {
      createdBy: req.admin?.email || req.auth?.email || '',
    });
    res.status(201).json({
      success: true,
      message:
        result.coupons.length > 1
          ? `${result.coupons.length} coupons created`
          : 'Coupon created',
      data: result,
    });
  } catch (error) {
    if (error?.code === 11000) {
      error.statusCode = 409;
      error.message = 'A coupon with this code already exists';
    }
    next(error);
  }
}

async function patchAdminCoupon(req, res, next) {
  try {
    const coupon = await updateCoupon(req.params.id, req.body || {});
    res.json({
      success: true,
      message: 'Coupon updated',
      data: { coupon },
    });
  } catch (error) {
    next(error);
  }
}

async function deleteAdminCoupon(req, res, next) {
  try {
    const result = await deleteCoupon(req.params.id);
    res.json({ success: true, data: result });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getAdminCoupons,
  postAdminCoupon,
  patchAdminCoupon,
  deleteAdminCoupon,
};
