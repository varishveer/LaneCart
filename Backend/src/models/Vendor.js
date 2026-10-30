const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');

const vendorSchema = new mongoose.Schema(
  {
    shopId: {
      type: String,
      required: true,
      unique: true,
      uppercase: true,
      trim: true,
      index: true,
    },
    shopName: { type: String, required: true, trim: true },
    shopTagline: {
      type: String,
      trim: true,
      default: "Lucknow's authentic heritage craftsmanship",
    },
    ownerName: { type: String, required: true, trim: true },
    mobile: {
      type: String,
      required: true,
      unique: true,
      trim: true,
      index: true,
    },
    category: { type: String, required: false, trim: true, default: '' },
    market: { type: String, required: false, trim: true, default: '' },
    location: { type: String, trim: true, default: '' },
    description: { type: String, trim: true, default: '' },
    subscriptionPlan: {
      type: String,
      enum: ['basic', 'standard', 'gold'],
      default: 'basic',
    },
    billingMode: {
      type: String,
      enum: ['free', 'subscription'],
      default: 'free',
      index: true,
    },
    /** When true, admin forced free mode — do not auto-switch to subscription. */
    billingModeForcedFree: {
      type: Boolean,
      default: false,
    },
    /**
     * When true, admin bypassed the 10-unit unlock for this vendor.
     * Subscription can be set/activated without waiting for units sold.
     */
    subscriptionUnlockBypassed: {
      type: Boolean,
      default: false,
      index: true,
    },
    subscriptionActive: {
      type: Boolean,
      default: false,
    },
    subscriptionActivatedAt: {
      type: Date,
      default: null,
    },
    subscriptionExpiresAt: {
      type: Date,
      default: null,
      index: true,
    },
    completedOrdersCount: {
      type: Number,
      default: 0,
      min: 0,
    },
    unitsSold: {
      type: Number,
      default: 0,
      min: 0,
    },
    shopPhotoUrl: { type: String, default: null },
    /** Vendor UPI / payment QR image shown for collecting payments. */
    paymentQrUrl: { type: String, default: null },
    /** Vendor UTR ID linked to their payment QR (editable / replaceable anytime). */
    paymentUtrId: { type: String, trim: true, default: null },
    passwordHash: { type: String, required: true },
    loginPassword: {
      // AES-256-GCM encrypted plaintext for admin reveal only (see passwordVault).
      // Login still uses passwordHash (bcrypt).
      type: String,
      default: null,
      select: false,
    },
    status: {
      type: String,
      enum: ['pending', 'active', 'rejected', 'suspended'],
      default: 'pending',
      index: true,
    },
    rejectionReason: { type: String, default: null },
    approvedBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Admin',
      default: null,
    },
    approvedAt: { type: Date, default: null },
  },
  { timestamps: true }
);

vendorSchema.methods.comparePassword = function comparePassword(password) {
  return bcrypt.compare(password, this.passwordHash);
};

vendorSchema.statics.hashPassword = async function hashPassword(password) {
  return bcrypt.hash(password, 12);
};

vendorSchema.methods.toPublicJSON = function toPublicJSON() {
  const { buildBillingState } = require('../services/billing.service');

  return {
    id: this._id,
    shopId: this.shopId,
    shopName: this.shopName,
    shopTagline: this.shopTagline,
    ownerName: this.ownerName,
    mobile: this.mobile,
    category: this.category,
    market: this.market,
    location: this.location || '',
    description: this.description || '',
    subscriptionPlan: this.subscriptionPlan || 'basic',
    shopPhotoUrl: this.shopPhotoUrl,
    paymentQrUrl: this.paymentQrUrl,
    paymentUtrId: this.paymentUtrId || null,
    status: this.status,
    billing: buildBillingState(this),
    createdAt: this.createdAt,
  };
};

module.exports = mongoose.models.Vendor || mongoose.model('Vendor', vendorSchema);
