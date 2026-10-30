const mongoose = require('mongoose');

const APP_TARGETS = ['customer', 'vendor', 'rider'];

const redemptionSchema = new mongoose.Schema(
  {
    userId: { type: String, required: true, trim: true },
    userType: {
      type: String,
      enum: APP_TARGETS,
      required: true,
    },
    usedAt: { type: Date, default: Date.now },
    orderId: { type: String, trim: true, default: '' },
    note: { type: String, trim: true, default: '' },
  },
  { _id: false }
);

/**
 * Shared Mongo `coupons` collection — canonical admin + multi-app schema.
 * Also accepts legacy Customers fields (type/value/minSubtotal/usageLimit).
 */
const couponSchema = new mongoose.Schema(
  {
    code: {
      type: String,
      required: true,
      unique: true,
      uppercase: true,
      trim: true,
      maxlength: 32,
      index: true,
    },
    description: { type: String, trim: true, default: '', maxlength: 200 },
    apps: {
      type: [
        {
          type: String,
          enum: APP_TARGETS,
        },
      ],
      default: ['customer'],
      validate: {
        validator(value) {
          return Array.isArray(value) && value.length > 0;
        },
        message: 'Select at least one app',
      },
    },
    /** Total unique users who may redeem (e.g. 100). */
    maxRedemptions: {
      type: Number,
      required: true,
      min: 1,
      default: 100,
    },
    usedCount: { type: Number, default: 0, min: 0 },
    discountType: {
      type: String,
      enum: ['percent', 'fixed'],
      default: 'fixed',
    },
    discountValue: { type: Number, required: true, min: 0 },
    minOrderAmount: { type: Number, default: 0, min: 0 },
    /** Legacy aliases kept for older customer checkout docs */
    type: { type: String, trim: true, default: '' },
    value: { type: Number, default: 0, min: 0 },
    minSubtotal: { type: Number, default: 0, min: 0 },
    usageLimit: { type: Number, default: 0, min: 0 },
    maxDiscount: { type: Number, default: 0, min: 0 },
    startsAt: { type: Date, default: null },
    expiresAt: { type: Date, default: null },
    isActive: { type: Boolean, default: true, index: true },
    createdBy: { type: String, trim: true, default: '' },
    redemptions: { type: [redemptionSchema], default: [] },
  },
  { timestamps: true, strict: false }
);

couponSchema.virtual('remaining').get(function remaining() {
  const max = Number(this.maxRedemptions || this.usageLimit || 0);
  const used = Number(this.usedCount || 0);
  return Math.max(0, max - used);
});

couponSchema.methods.resolveDiscountMeta = function resolveDiscountMeta() {
  const typeRaw = this.discountType || this.type || 'fixed';
  const discountType =
    typeRaw === 'percent' ? 'percent' : typeRaw === 'flat' ? 'fixed' : 'fixed';
  const discountValue =
    Number(this.discountValue) > 0
      ? Number(this.discountValue)
      : Number(this.value) || 0;
  const minOrderAmount =
    Number(this.minOrderAmount) > 0
      ? Number(this.minOrderAmount)
      : Number(this.minSubtotal) || 0;
  const maxRedemptions =
    Number(this.maxRedemptions) > 0
      ? Number(this.maxRedemptions)
      : Number(this.usageLimit) > 0
        ? Number(this.usageLimit)
        : 100;
  return { discountType, discountValue, minOrderAmount, maxRedemptions };
};

couponSchema.methods.toPublicJSON = function toPublicJSON() {
  const meta = this.resolveDiscountMeta();
  const used = Number(this.usedCount || 0);
  const remaining = Math.max(0, meta.maxRedemptions - used);
  const type = meta.discountType === 'percent' ? 'percent' : 'flat';

  return {
    id: this._id.toString(),
    code: this.code,
    description: this.description || '',
    apps: Array.isArray(this.apps) && this.apps.length ? this.apps : ['customer'],
    maxRedemptions: meta.maxRedemptions,
    usedCount: used,
    remaining,
    discountType: meta.discountType,
    discountValue: meta.discountValue,
    minOrderAmount: meta.minOrderAmount,
    // Customer checkout aliases
    type,
    value: meta.discountValue,
    minSubtotal: meta.minOrderAmount,
    usageLimit: meta.maxRedemptions,
    maxDiscount: Number(this.maxDiscount) || 0,
    startsAt: this.startsAt || null,
    expiresAt: this.expiresAt || null,
    isActive: this.isActive !== false,
    createdBy: this.createdBy || '',
    createdAt: this.createdAt,
    updatedAt: this.updatedAt,
    recentRedemptions: (this.redemptions || [])
      .slice(-10)
      .reverse()
      .map((row) => ({
        userId: row.userId,
        userType: row.userType,
        usedAt: row.usedAt,
        orderId: row.orderId || '',
      })),
  };
};

module.exports =
  mongoose.models.Coupon || mongoose.model('Coupon', couponSchema);
module.exports.APP_TARGETS = APP_TARGETS;
