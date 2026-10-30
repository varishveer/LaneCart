const Coupon = require('../models/Coupon');
const AppError = require('../utils/AppError');

const APP_TARGETS = Coupon.APP_TARGETS || ['customer', 'vendor', 'rider'];

function normalizeCode(raw) {
  return String(raw || '')
    .trim()
    .toUpperCase()
    .replace(/\s+/g, '')
    .slice(0, 32);
}

function computeDiscountAmount(coupon, amountInr) {
  const amount = Math.max(0, Math.round(Number(amountInr) || 0));
  if (amount <= 0) return 0;
  const meta =
    typeof coupon.resolveDiscountMeta === 'function'
      ? coupon.resolveDiscountMeta()
      : {
          discountType: coupon.discountType === 'percent' ? 'percent' : 'fixed',
          discountValue: Number(coupon.discountValue || coupon.value) || 0,
        };
  const type = meta.discountType === 'percent' ? 'percent' : 'fixed';
  const value = Number(meta.discountValue) || 0;
  let discount =
    type === 'percent' ? Math.round((amount * value) / 100) : Math.round(value);
  return Math.max(0, Math.min(discount, amount));
}

function remainingUses(coupon) {
  if (typeof coupon.resolveDiscountMeta === 'function') {
    const meta = coupon.resolveDiscountMeta();
    return Math.max(0, meta.maxRedemptions - Number(coupon.usedCount || 0));
  }
  const max =
    Number(coupon.maxRedemptions || coupon.usageLimit || 0) || 0;
  return Math.max(0, max - Number(coupon.usedCount || 0));
}

function assertCouponUsable(coupon, { app, userId, orderAmount } = {}) {
  if (!coupon || coupon.isActive === false) {
    throw new AppError('Coupon not found or inactive', 404);
  }
  const apps = Array.isArray(coupon.apps) ? coupon.apps : [];
  if (!apps.includes(app)) {
    throw new AppError('This coupon is not valid for this app', 400);
  }
  const now = new Date();
  if (coupon.startsAt && now < coupon.startsAt) {
    throw new AppError('Coupon is not active yet', 400);
  }
  if (coupon.expiresAt && now > coupon.expiresAt) {
    throw new AppError('Coupon has expired', 400);
  }
  if (remainingUses(coupon) <= 0) {
    throw new AppError('Coupon usage limit reached', 400);
  }
  const minOrder =
    typeof coupon.resolveDiscountMeta === 'function'
      ? coupon.resolveDiscountMeta().minOrderAmount
      : Number(coupon.minOrderAmount || coupon.minSubtotal || 0);
  if (
    orderAmount != null &&
    Number(orderAmount) > 0 &&
    Number(orderAmount) < Number(minOrder || 0)
  ) {
    throw new AppError(`Minimum amount is ₹${minOrder}`, 400);
  }
  if (
    userId &&
    (coupon.redemptions || []).some(
      (row) => row.userId === userId && row.userType === app
    )
  ) {
    throw new AppError('You have already used this coupon', 400);
  }
}

async function validateCouponForApp({
  code,
  app,
  userId,
  orderAmount,
}) {
  if (!APP_TARGETS.includes(app)) {
    throw new AppError('Valid app required (customer|vendor|rider)', 400);
  }
  const normalized = normalizeCode(code);
  if (!normalized) throw new AppError('Coupon code required', 400);

  const coupon = await Coupon.findOne({ code: normalized });
  assertCouponUsable(coupon, { app, userId, orderAmount });
  const discountAmount = computeDiscountAmount(coupon, orderAmount || 0);
  const meta =
    typeof coupon.resolveDiscountMeta === 'function'
      ? coupon.resolveDiscountMeta()
      : {
          discountType: coupon.discountType,
          discountValue: Number(coupon.discountValue) || 0,
        };

  return {
    valid: true,
    coupon: coupon.toPublicJSON(),
    discountAmount,
    discountType: meta.discountType,
    discountValue: Number(meta.discountValue) || 0,
  };
}

async function redeemCouponForApp({
  code,
  app,
  userId,
  orderId = '',
  note = '',
}) {
  if (!APP_TARGETS.includes(app)) {
    throw new AppError('Valid app required (customer|vendor|rider)', 400);
  }
  const uid = String(userId || '').trim();
  if (!uid) throw new AppError('Logged-in user id required', 400);
  const normalized = normalizeCode(code);
  if (!normalized) throw new AppError('Coupon code required', 400);

  const now = new Date();
  const updated = await Coupon.findOneAndUpdate(
    {
      code: normalized,
      isActive: true,
      apps: app,
      $expr: {
        $lt: [
          { $ifNull: ['$usedCount', 0] },
          {
            $ifNull: [
              '$maxRedemptions',
              { $ifNull: ['$usageLimit', 100] },
            ],
          },
        ],
      },
      redemptions: {
        $not: { $elemMatch: { userId: uid, userType: app } },
      },
    },
    {
      $inc: { usedCount: 1 },
      $push: {
        redemptions: {
          userId: uid,
          userType: app,
          usedAt: now,
          orderId: String(orderId || '').slice(0, 64),
          note: String(note || '').slice(0, 120),
        },
      },
    },
    { new: true }
  );

  if (!updated) {
    const existing = await Coupon.findOne({ code: normalized });
    assertCouponUsable(existing, { app, userId: uid });
    throw new AppError('Coupon could not be applied', 409);
  }

  return updated.toPublicJSON();
}

async function releaseCouponRedemption({ code, app, userId }) {
  const normalized = normalizeCode(code);
  const uid = String(userId || '').trim();
  if (!normalized || !uid) return null;

  const coupon = await Coupon.findOne({ code: normalized });
  if (!coupon) return null;

  const before = (coupon.redemptions || []).length;
  coupon.redemptions = (coupon.redemptions || []).filter(
    (row) => !(row.userId === uid && row.userType === app)
  );
  if (coupon.redemptions.length === before) return null;

  coupon.usedCount = Math.max(0, Number(coupon.usedCount || 0) - 1);
  await coupon.save();
  return coupon.toPublicJSON();
}

module.exports = {
  normalizeCode,
  computeDiscountAmount,
  validateCouponForApp,
  redeemCouponForApp,
  releaseCouponRedemption,
  APP_TARGETS,
};
