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

function normalizeApps(raw) {
  if (!Array.isArray(raw) || !raw.length) {
    throw new AppError('Select at least one app', 400);
  }
  const apps = [
    ...new Set(
      raw
        .map((row) => String(row || '').trim().toLowerCase())
        .filter((row) => APP_TARGETS.includes(row))
    ),
  ];
  if (!apps.length) {
    throw new AppError('Select at least one valid app', 400);
  }
  return apps;
}

/**
 * Accepts admin UI shape + legacy customer shape.
 */
function normalizeCouponPayload(payload = {}, { partial = false } = {}) {
  const out = {};

  if (!partial || payload.code != null) {
    const code = normalizeCode(payload.code);
    if (!partial && code.length < 3) {
      throw new AppError('Coupon code must be at least 3 characters', 400);
    }
    if (code && !/^[A-Z0-9_-]+$/.test(code)) {
      throw new AppError(
        'Coupon code can only use letters, numbers, _ and -',
        400
      );
    }
    if (code) out.code = code;
  }

  if (!partial || payload.description != null) {
    out.description = String(payload.description ?? '')
      .trim()
      .slice(0, 200);
  }

  if (!partial || payload.apps != null) {
    out.apps = normalizeApps(payload.apps);
  }

  if (!partial || payload.discountType != null || payload.type != null) {
    const typeRaw = payload.discountType || payload.type || 'fixed';
    out.discountType =
      typeRaw === 'percent' ? 'percent' : typeRaw === 'flat' ? 'fixed' : 'fixed';
    out.type = out.discountType === 'percent' ? 'percent' : 'flat';
  }

  if (
    !partial ||
    payload.discountValue != null ||
    payload.value != null
  ) {
    const value = Math.max(
      0,
      Number(
        payload.discountValue != null && payload.discountValue !== ''
          ? payload.discountValue
          : payload.value
      ) || 0
    );
    if (!partial && value <= 0) {
      throw new AppError('Discount value must be greater than 0', 400);
    }
    if (value > 0) {
      out.discountValue = value;
      out.value = value;
    }
  }

  if (
    !partial ||
    payload.minOrderAmount != null ||
    payload.minSubtotal != null
  ) {
    const min = Math.max(
      0,
      Number(
        payload.minOrderAmount != null && payload.minOrderAmount !== ''
          ? payload.minOrderAmount
          : payload.minSubtotal
      ) || 0
    );
    out.minOrderAmount = min;
    out.minSubtotal = min;
  }

  if (
    !partial ||
    payload.maxRedemptions != null ||
    payload.usageLimit != null
  ) {
    const max = Math.max(
      1,
      Math.round(
        Number(
          payload.maxRedemptions != null && payload.maxRedemptions !== ''
            ? payload.maxRedemptions
            : payload.usageLimit
        ) || 100
      )
    );
    out.maxRedemptions = max;
    out.usageLimit = max;
  }

  if (!partial || payload.maxDiscount != null) {
    out.maxDiscount = Math.max(0, Math.round(Number(payload.maxDiscount) || 0));
  }

  if (!partial || payload.isActive != null) {
    out.isActive = payload.isActive !== false;
  }

  if (!partial || payload.expiresAt !== undefined) {
    if (payload.expiresAt == null || String(payload.expiresAt).trim() === '') {
      out.expiresAt = null;
    } else {
      const parsed = new Date(payload.expiresAt);
      if (Number.isNaN(parsed.getTime())) {
        throw new AppError('Invalid expiry date', 400);
      }
      out.expiresAt = parsed;
    }
  }

  if (!partial || payload.startsAt !== undefined) {
    if (payload.startsAt == null || String(payload.startsAt).trim() === '') {
      out.startsAt = null;
    } else {
      const parsed = new Date(payload.startsAt);
      if (Number.isNaN(parsed.getTime())) {
        throw new AppError('Invalid start date', 400);
      }
      out.startsAt = parsed;
    }
  }

  if (out.discountType === 'percent' && out.discountValue > 100) {
    throw new AppError('Percent coupon cannot exceed 100%', 400);
  }

  return out;
}

function computeDiscountAmount(couponLike, amountInr) {
  const amount = Math.max(0, Math.round(Number(amountInr) || 0));
  if (amount <= 0) return 0;

  const meta =
    typeof couponLike.resolveDiscountMeta === 'function'
      ? couponLike.resolveDiscountMeta()
      : {
          discountType:
            couponLike.discountType === 'percent' ||
            couponLike.type === 'percent'
              ? 'percent'
              : 'fixed',
          discountValue:
            Number(couponLike.discountValue) > 0
              ? Number(couponLike.discountValue)
              : Number(couponLike.value) || 0,
        };

  let discount = 0;
  if (meta.discountType === 'percent') {
    discount = Math.round((amount * meta.discountValue) / 100);
    const cap = Math.round(Number(couponLike.maxDiscount) || 0);
    if (cap > 0) discount = Math.min(discount, cap);
  } else {
    discount = Math.round(meta.discountValue);
  }

  return Math.max(0, Math.min(discount, amount));
}

function assertCouponUsable(coupon, { app, userId, orderAmount } = {}) {
  if (!coupon || coupon.isActive === false) {
    throw new AppError('Coupon not found or inactive', 404);
  }

  const apps = Array.isArray(coupon.apps) ? coupon.apps : [];
  if (apps.length && app && !apps.includes(app)) {
    throw new AppError('This coupon is not valid for this app', 400);
  }

  const now = new Date();
  if (coupon.startsAt && now < new Date(coupon.startsAt)) {
    throw new AppError('Coupon is not active yet', 400);
  }
  if (coupon.expiresAt && now > new Date(coupon.expiresAt)) {
    throw new AppError('Coupon has expired', 400);
  }

  const meta = coupon.resolveDiscountMeta();
  const used = Number(coupon.usedCount || 0);
  if (used >= meta.maxRedemptions) {
    throw new AppError('Coupon usage limit reached', 400);
  }

  const min = meta.minOrderAmount;
  if (orderAmount != null && Number(orderAmount) > 0 && Number(orderAmount) < min) {
    throw new AppError(`Minimum amount is ₹${min}`, 400);
  }

  if (
    userId &&
    (coupon.redemptions || []).some(
      (row) => row.userId === userId && row.userType === app
    )
  ) {
    throw new AppError('You have already used this coupon', 400);
  }

  return meta;
}

/**
 * Validates a coupon for customer checkout. Empty code → null.
 */
async function resolveCouponForCheckout(
  rawCode,
  subtotalInr,
  { customerId, deviceId } = {}
) {
  const code = normalizeCode(rawCode);
  if (!code) return null;

  const coupon = await Coupon.findOne({ code });
  const userId = String(customerId || deviceId || '').trim();
  const meta = assertCouponUsable(coupon, {
    app: 'customer',
    userId,
    orderAmount: subtotalInr,
  });

  const discountAmount = computeDiscountAmount(coupon, subtotalInr);
  if (discountAmount <= 0) {
    throw new AppError('Coupon does not apply to this order', 400);
  }

  return {
    couponId: coupon._id.toString(),
    code: coupon.code,
    type: meta.discountType === 'percent' ? 'percent' : 'flat',
    value: Math.round(meta.discountValue),
    discountAmount,
    description: coupon.description || '',
  };
}

/**
 * Atomic redeem — one unique user per (code + userType).
 */
async function redeemCouponForUser({
  couponId,
  code,
  app,
  userId,
  orderId = '',
  note = '',
}) {
  const uid = String(userId || '').trim();
  if (!uid) throw new AppError('Logged-in user id required', 400);
  if (!APP_TARGETS.includes(app)) {
    throw new AppError('Valid app required (customer|vendor|rider)', 400);
  }

  const filter = {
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
      $not: {
        $elemMatch: { userId: uid, userType: app },
      },
    },
  };
  if (couponId) filter._id = couponId;
  else filter.code = normalizeCode(code);

  const now = new Date();
  const updated = await Coupon.findOneAndUpdate(
    filter,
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
    const existing = await Coupon.findOne(
      couponId ? { _id: couponId } : { code: normalizeCode(code) }
    );
    assertCouponUsable(existing, { app, userId: uid });
    throw new AppError('Coupon could not be applied', 409);
  }

  return updated.toPublicJSON();
}

async function incrementCouponUsage(couponId, { customerId, deviceId, orderId } = {}) {
  if (!couponId) return;
  const userId = String(customerId || deviceId || '').trim();
  if (!userId) {
    await Coupon.findByIdAndUpdate(couponId, { $inc: { usedCount: 1 } });
    return;
  }
  try {
    await redeemCouponForUser({
      couponId,
      app: 'customer',
      userId,
      orderId,
    });
  } catch (_) {
    // Non-fatal for checkout — order already placed.
  }
}

async function listCouponsForAdmin({ status, q, limit = 100 } = {}) {
  const filter = {};
  if (status === 'active') filter.isActive = true;
  if (status === 'inactive') filter.isActive = false;

  const capped = Math.min(200, Math.max(1, Number(limit) || 100));
  let rows = await Coupon.find(filter).sort({ createdAt: -1 }).limit(capped);
  const query = String(q || '')
    .trim()
    .toLowerCase();
  if (query) {
    rows = rows.filter(
      (row) =>
        String(row.code || '')
          .toLowerCase()
          .includes(query) ||
        String(row.description || '')
          .toLowerCase()
          .includes(query)
    );
  }
  return rows.map((row) => row.toPublicJSON());
}

async function createCoupon(payload = {}, { createdBy = '' } = {}) {
  const data = normalizeCouponPayload(payload);
  const quantity = Math.floor(Number(payload.quantity || 1));
  if (!Number.isFinite(quantity) || quantity < 1 || quantity > 200) {
    throw new AppError('Quantity must be between 1 and 200', 400);
  }

  const base = data.code;
  const existing = await Coupon.findOne({ code: base });
  if (existing) {
    throw new AppError('A coupon with this code already exists', 409);
  }

  const created = [];
  for (let i = 1; i <= quantity; i += 1) {
    const code = i === 1 ? base : `${base}-${i}`;
    // eslint-disable-next-line no-await-in-loop
    const clash = await Coupon.findOne({ code });
    if (clash) {
      throw new AppError(
        `Could not generate ${quantity} codes — ${code} already exists`,
        409
      );
    }
    // eslint-disable-next-line no-await-in-loop
    const row = await Coupon.create({
      ...data,
      code,
      createdBy,
      usedCount: 0,
      redemptions: [],
    });
    created.push(row.toPublicJSON());
  }

  return {
    coupon: created[0],
    coupons: created,
  };
}

async function updateCoupon(couponId, payload = {}) {
  const row = await Coupon.findById(couponId);
  if (!row) throw new AppError('Coupon not found', 404);

  const next = normalizeCouponPayload(
    {
      code: payload.code != null ? payload.code : row.code,
      description:
        payload.description != null ? payload.description : row.description,
      apps: payload.apps != null ? payload.apps : row.apps,
      discountType:
        payload.discountType != null
          ? payload.discountType
          : row.discountType || row.type,
      discountValue:
        payload.discountValue != null
          ? payload.discountValue
          : row.discountValue || row.value,
      minOrderAmount:
        payload.minOrderAmount != null
          ? payload.minOrderAmount
          : row.minOrderAmount || row.minSubtotal,
      maxRedemptions:
        payload.maxRedemptions != null
          ? payload.maxRedemptions
          : row.maxRedemptions || row.usageLimit,
      maxDiscount:
        payload.maxDiscount != null ? payload.maxDiscount : row.maxDiscount,
      isActive: payload.isActive != null ? payload.isActive : row.isActive,
      expiresAt:
        payload.expiresAt !== undefined ? payload.expiresAt : row.expiresAt,
      startsAt: payload.startsAt !== undefined ? payload.startsAt : row.startsAt,
    },
    { partial: false }
  );

  if (next.maxRedemptions < Number(row.usedCount || 0)) {
    throw new AppError(
      `Total uses cannot be less than already used (${row.usedCount})`,
      400
    );
  }

  if (next.code !== row.code) {
    const clash = await Coupon.findOne({ code: next.code });
    if (clash) throw new AppError('A coupon with this code already exists', 409);
  }

  Object.assign(row, next);
  await row.save();
  return row.toPublicJSON();
}

async function deleteCoupon(couponId) {
  const row = await Coupon.findById(couponId);
  if (!row) throw new AppError('Coupon not found', 404);
  if (Number(row.usedCount || 0) > 0) {
    throw new AppError(
      'Cannot delete a coupon that has already been used. Deactivate it instead.',
      400
    );
  }
  await Coupon.findByIdAndDelete(couponId);
  return { deleted: true, id: row._id.toString() };
}

async function validateCouponForApp({
  code,
  app,
  userId,
  orderAmount,
}) {
  const coupon = await Coupon.findOne({ code: normalizeCode(code) });
  const meta = assertCouponUsable(coupon, { app, userId, orderAmount });
  const discountAmount = computeDiscountAmount(coupon, orderAmount || 0);
  return {
    valid: true,
    coupon: coupon.toPublicJSON(),
    discountAmount,
    discountType: meta.discountType,
    discountValue: meta.discountValue,
  };
}

module.exports = {
  normalizeCode,
  computeDiscountAmount,
  resolveCouponForCheckout,
  incrementCouponUsage,
  redeemCouponForUser,
  listCouponsForAdmin,
  createCoupon,
  updateCoupon,
  deleteCoupon,
  validateCouponForApp,
  APP_TARGETS,
};
