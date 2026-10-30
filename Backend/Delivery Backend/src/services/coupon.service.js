const Coupon = require('../models/Coupon');
const Rider = require('../models/Rider');
const AppError = require('../utils/AppError');

function normalizeCode(raw) {
  return String(raw || '')
    .trim()
    .toUpperCase()
    .replace(/\s+/g, '')
    .slice(0, 32);
}

function resolveDiscountMeta(coupon) {
  if (typeof coupon.resolveDiscountMeta === 'function') {
    return coupon.resolveDiscountMeta();
  }
  const typeRaw = coupon.discountType || coupon.type || 'fixed';
  const discountType =
    typeRaw === 'percent' ? 'percent' : typeRaw === 'flat' ? 'fixed' : 'fixed';
  const discountValue =
    Number(coupon.discountValue) > 0
      ? Number(coupon.discountValue)
      : Number(coupon.value) || 0;
  const maxRedemptions =
    Number(coupon.maxRedemptions) > 0
      ? Number(coupon.maxRedemptions)
      : Number(coupon.usageLimit) > 0
        ? Number(coupon.usageLimit)
        : 100;
  return { discountType, discountValue, maxRedemptions };
}

function computePromoCredit(coupon) {
  const meta = resolveDiscountMeta(coupon);
  // Rider coupons are promotional credits (₹). Percent → treat as flat ₹ for credit.
  if (meta.discountType === 'percent') {
    return Math.max(1, Math.round(meta.discountValue));
  }
  return Math.max(0, Math.round(meta.discountValue));
}

function assertRiderCouponUsable(coupon, riderId) {
  if (!coupon || coupon.isActive === false) {
    throw new AppError('Coupon not found or inactive', 404);
  }
  const apps = Array.isArray(coupon.apps) ? coupon.apps : [];
  if (!apps.includes('rider')) {
    throw new AppError('This coupon is not valid for the delivery app', 400);
  }
  const now = new Date();
  if (coupon.startsAt && now < new Date(coupon.startsAt)) {
    throw new AppError('Coupon is not active yet', 400);
  }
  if (coupon.expiresAt && now > new Date(coupon.expiresAt)) {
    throw new AppError('Coupon has expired', 400);
  }
  const meta = resolveDiscountMeta(coupon);
  if (Number(coupon.usedCount || 0) >= meta.maxRedemptions) {
    throw new AppError('Coupon usage limit reached', 400);
  }
  const uid = String(riderId);
  if (
    (coupon.redemptions || []).some(
      (row) => row.userId === uid && row.userType === 'rider'
    )
  ) {
    throw new AppError('You have already used this coupon', 400);
  }
}

async function validateRiderCoupon({ code, riderId }) {
  const normalized = normalizeCode(code);
  if (!normalized) throw new AppError('Coupon code required', 400);

  const coupon = await Coupon.findOne({ code: normalized });
  assertRiderCouponUsable(coupon, riderId);
  const creditAmount = computePromoCredit(coupon);

  return {
    valid: true,
    coupon: coupon.toPublicJSON(),
    creditAmount,
    message: `₹${creditAmount} promo credit will be added`,
  };
}

async function redeemRiderCoupon({ code, rider }) {
  const riderId = String(rider._id);
  const normalized = normalizeCode(code);
  if (!normalized) throw new AppError('Coupon code required', 400);

  const coupon = await Coupon.findOne({ code: normalized });
  assertRiderCouponUsable(coupon, riderId);
  const creditAmount = computePromoCredit(coupon);
  if (creditAmount <= 0) {
    throw new AppError('Coupon has no redeemable value', 400);
  }

  const now = new Date();

  const updated = await Coupon.findOneAndUpdate(
    {
      _id: coupon._id,
      isActive: true,
      apps: 'rider',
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
        $not: { $elemMatch: { userId: riderId, userType: 'rider' } },
      },
    },
    {
      $inc: { usedCount: 1 },
      $push: {
        redemptions: {
          userId: riderId,
          userType: 'rider',
          usedAt: now,
          note: `promo_credit:${creditAmount}`,
        },
      },
    },
    { new: true }
  );

  if (!updated) {
    assertRiderCouponUsable(
      await Coupon.findOne({ code: normalized }),
      riderId
    );
    throw new AppError('Coupon could not be applied', 409);
  }

  const riderDoc = await Rider.findById(rider._id);
  if (!riderDoc) throw new AppError('Rider not found', 404);

  riderDoc.promoCreditBalance =
    Math.round(Number(riderDoc.promoCreditBalance) || 0) + creditAmount;
  riderDoc.promoCredits = [
    ...(riderDoc.promoCredits || []),
    {
      code: updated.code,
      amount: creditAmount,
      redeemedAt: now,
    },
  ];
  await riderDoc.save();

  return {
    coupon: updated.toPublicJSON(),
    creditAmount,
    promoCreditBalance: Math.round(Number(riderDoc.promoCreditBalance) || 0),
    message: `₹${creditAmount} promo credit added`,
  };
}

module.exports = {
  validateRiderCoupon,
  redeemRiderCoupon,
  computePromoCredit,
};
