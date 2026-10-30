const Coupon = require('../models/Coupon');
const APP_TARGETS = Coupon.APP_TARGETS || ['customer', 'vendor', 'rider'];
const AppError = require('../utils/AppError');

function normalizeCode(value) {
  return String(value || '')
    .trim()
    .toUpperCase()
    .replace(/\s+/g, '');
}

function normalizeApps(apps) {
  const list = Array.isArray(apps) ? apps : [apps];
  const unique = [
    ...new Set(
      list
        .map((item) => String(item || '').trim().toLowerCase())
        .filter((item) => APP_TARGETS.includes(item))
    ),
  ];
  return unique;
}

function parseOptionalDate(value) {
  if (value == null || value === '') return undefined;
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) {
    throw new AppError('Invalid date', 400);
  }
  return date;
}

function assertCouponPayload(body, { partial = false } = {}) {
  const payload = {};

  if (!partial || body.code != null) {
    const code = normalizeCode(body.code);
    if (!code || code.length < 3) {
      throw new AppError('Coupon code must be at least 3 characters', 400);
    }
    if (!/^[A-Z0-9_-]+$/.test(code)) {
      throw new AppError(
        'Coupon code can only use letters, numbers, _ and -',
        400
      );
    }
    payload.code = code;
  }

  if (!partial || body.description != null) {
    payload.description = String(body.description || '')
      .trim()
      .slice(0, 500);
  }

  if (!partial || body.apps != null) {
    const apps = normalizeApps(body.apps);
    if (!apps.length) {
      throw new AppError('Select at least one app', 400);
    }
    payload.apps = apps;
  }

  if (!partial || body.maxRedemptions != null) {
    const max = Number(body.maxRedemptions);
    if (!Number.isFinite(max) || max < 1) {
      throw new AppError(
        'Total uses must be at least 1 (unique logged-in users)',
        400
      );
    }
    payload.maxRedemptions = Math.floor(max);
  }

  if (!partial || body.discountType != null) {
    const discountType = String(body.discountType || 'fixed').toLowerCase();
    if (!['percent', 'fixed'].includes(discountType)) {
      throw new AppError('Invalid discount type', 400);
    }
    payload.discountType = discountType;
  }

  if (!partial || body.discountValue != null) {
    const discountValue = Number(body.discountValue);
    if (!Number.isFinite(discountValue) || discountValue < 0) {
      throw new AppError('Discount value must be 0 or more', 400);
    }
    payload.discountValue = discountValue;
  }

  if (!partial || body.minOrderAmount != null) {
    const minOrderAmount = Number(body.minOrderAmount || 0);
    if (!Number.isFinite(minOrderAmount) || minOrderAmount < 0) {
      throw new AppError('Min order amount must be 0 or more', 400);
    }
    payload.minOrderAmount = minOrderAmount;
  }

  if (!partial || body.startsAt != null) {
    payload.startsAt = parseOptionalDate(body.startsAt) || null;
  }

  if (!partial || body.expiresAt != null) {
    payload.expiresAt = parseOptionalDate(body.expiresAt) || null;
  }

  if (!partial || body.isActive != null) {
    payload.isActive = body.isActive !== false && body.isActive !== 'false';
  }

  if (
    payload.discountType === 'percent' &&
    payload.discountValue != null &&
    payload.discountValue > 100
  ) {
    throw new AppError('Percent discount cannot exceed 100', 400);
  }

  return payload;
}

function withLegacyAliases(payload) {
  const discountType = payload.discountType === 'percent' ? 'percent' : 'fixed';
  const discountValue = Number(payload.discountValue) || 0;
  const minOrderAmount = Number(payload.minOrderAmount) || 0;
  const maxRedemptions = Number(payload.maxRedemptions) || 1;
  return {
    ...payload,
    discountType,
    discountValue,
    minOrderAmount,
    maxRedemptions,
    // Keep Customers Backend / old checkout readers happy
    type: discountType === 'percent' ? 'percent' : 'flat',
    value: discountValue,
    minSubtotal: minOrderAmount,
    usageLimit: maxRedemptions,
  };
}

async function listCoupons(req, res, next) {
  try {
    const status = String(req.query.status || '').toLowerCase();
    const app = String(req.query.app || '').toLowerCase();
    const q = String(req.query.q || '').trim();
    const limit = Math.min(200, Math.max(1, Number(req.query.limit) || 100));

    const filter = {};
    if (status === 'active') filter.isActive = true;
    if (status === 'inactive') filter.isActive = false;
    if (APP_TARGETS.includes(app)) filter.apps = app;
    if (q) {
      filter.$or = [
        { code: new RegExp(q.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'), 'i') },
        {
          description: new RegExp(
            q.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'),
            'i'
          ),
        },
      ];
    }

    const rows = await Coupon.find(filter).sort({ createdAt: -1 }).limit(limit);

    const [active, inactive, totalSlotsAgg, usedAgg] = await Promise.all([
      Coupon.countDocuments({ isActive: true }),
      Coupon.countDocuments({ isActive: false }),
      Coupon.aggregate([
        { $group: { _id: null, total: { $sum: '$maxRedemptions' } } },
      ]),
      Coupon.aggregate([
        { $group: { _id: null, total: { $sum: '$usedCount' } } },
      ]),
    ]);

    const totalSlots = totalSlotsAgg[0]?.total || 0;
    const totalUsed = usedAgg[0]?.total || 0;

    res.json({
      success: true,
      data: {
        coupons: rows.map((row) => row.toPublicJSON()),
        stats: {
          showing: rows.length,
          active,
          inactive,
          totalCodes: active + inactive,
          totalSlots,
          totalUsed,
          totalRemaining: Math.max(0, totalSlots - totalUsed),
        },
      },
    });
  } catch (error) {
    next(error);
  }
}

async function createCoupon(req, res, next) {
  try {
    const payload = withLegacyAliases(assertCouponPayload(req.body || {}));
    payload.createdBy = req.admin?.email || req.auth?.email || '';
    payload.usedCount = 0;
    payload.redemptions = [];

    const existing = await Coupon.findOne({ code: payload.code });
    if (existing) {
      throw new AppError('A coupon with this code already exists', 409);
    }

    // Optional: generate N unique codes from a base (BASE, BASE-2, …).
    const quantity = Math.floor(Number(req.body?.quantity || 1));
    if (!Number.isFinite(quantity) || quantity < 1 || quantity > 200) {
      throw new AppError('Quantity must be between 1 and 200', 400);
    }

    if (quantity === 1) {
      const coupon = await Coupon.create(payload);
      return res.status(201).json({
        success: true,
        message: 'Coupon created',
        data: { coupon: coupon.toPublicJSON(), coupons: [coupon.toPublicJSON()] },
      });
    }

    const base = payload.code;
    const created = [];
    for (let i = 1; i <= quantity; i += 1) {
      const code = i === 1 ? base : `${base}-${i}`;
      // Skip if already exists to avoid aborting the whole batch mid-way.
      // eslint-disable-next-line no-await-in-loop
      const clash = await Coupon.findOne({ code });
      if (clash) {
        throw new AppError(
          `Could not generate ${quantity} codes — ${code} already exists`,
          409
        );
      }
      // eslint-disable-next-line no-await-in-loop
      const coupon = await Coupon.create({ ...payload, code });
      created.push(coupon.toPublicJSON());
    }

    res.status(201).json({
      success: true,
      message: `${created.length} coupons created`,
      data: {
        coupon: created[0],
        coupons: created,
      },
    });
  } catch (error) {
    if (error?.code === 11000) {
      return next(new AppError('A coupon with this code already exists', 409));
    }
    next(error);
  }
}

async function updateCoupon(req, res, next) {
  try {
    const coupon = await Coupon.findById(req.params.id);
    if (!coupon) {
      throw new AppError('Coupon not found', 404);
    }

    const payload = assertCouponPayload(req.body || {}, { partial: true });

    if (payload.code && payload.code !== coupon.code) {
      const clash = await Coupon.findOne({ code: payload.code });
      if (clash) {
        throw new AppError('A coupon with this code already exists', 409);
      }
    }

    if (
      payload.maxRedemptions != null &&
      payload.maxRedemptions < Number(coupon.usedCount || 0)
    ) {
      throw new AppError(
        `Total uses cannot be less than already used (${coupon.usedCount})`,
        400
      );
    }

    Object.assign(coupon, payload);
    const discountType =
      coupon.discountType === 'percent' ? 'percent' : 'fixed';
    coupon.discountType = discountType;
    coupon.type = discountType === 'percent' ? 'percent' : 'flat';
    coupon.value = Number(coupon.discountValue) || 0;
    coupon.minSubtotal = Number(coupon.minOrderAmount) || 0;
    coupon.usageLimit = Number(coupon.maxRedemptions) || 1;
    await coupon.save();

    res.json({
      success: true,
      message: 'Coupon updated',
      data: { coupon: coupon.toPublicJSON() },
    });
  } catch (error) {
    if (error?.code === 11000) {
      return next(new AppError('A coupon with this code already exists', 409));
    }
    next(error);
  }
}

async function deleteCoupon(req, res, next) {
  try {
    const coupon = await Coupon.findById(req.params.id);
    if (!coupon) {
      throw new AppError('Coupon not found', 404);
    }
    if (Number(coupon.usedCount || 0) > 0) {
      throw new AppError(
        'Cannot delete a coupon that has already been used. Deactivate it instead.',
        400
      );
    }
    await coupon.deleteOne();
    res.json({
      success: true,
      message: 'Coupon deleted',
      data: { id: req.params.id },
    });
  } catch (error) {
    next(error);
  }
}

async function validateCouponForApp(req, res, next) {
  try {
    const code = req.body?.code || req.query?.code;
    const app = String(req.body?.app || req.query?.app || 'vendor')
      .trim()
      .toLowerCase();
    const userId =
      String(req.body?.userId || '').trim() ||
      (req.vendor?._id ? String(req.vendor._id) : '');
    const orderAmount = Number(req.body?.orderAmount || req.query?.orderAmount || 0);

    const {
      validateCouponForApp: validate,
    } = require('../services/couponApp.service');
    const data = await validate({ code, app, userId, orderAmount });

    res.json({
      success: true,
      data,
    });
  } catch (error) {
    next(error);
  }
}

async function redeemCouponForApp(req, res, next) {
  try {
    const code = req.body?.code;
    const app = String(req.body?.app || 'vendor')
      .trim()
      .toLowerCase();
    const userId =
      String(req.body?.userId || '').trim() ||
      (req.vendor?._id ? String(req.vendor._id) : '');
    const orderId = String(req.body?.orderId || '').trim().slice(0, 64);

    const {
      redeemCouponForApp: redeem,
    } = require('../services/couponApp.service');
    const coupon = await redeem({ code, app, userId, orderId });

    res.json({
      success: true,
      message: 'Coupon applied',
      data: { coupon },
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  listCoupons,
  createCoupon,
  updateCoupon,
  deleteCoupon,
  validateCouponForApp,
  redeemCouponForApp,
};
