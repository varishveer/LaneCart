const mongoose = require('mongoose');

const vendorSchema = new mongoose.Schema(
  {
    shopId: { type: String, required: true, unique: true, uppercase: true, trim: true },
    shopName: { type: String, required: true, trim: true },
    shopTagline: {
      type: String,
      trim: true,
      default: "Lucknow's authentic heritage craftsmanship",
    },
    ownerName: { type: String, required: true, trim: true },
    mobile: { type: String, required: true, unique: true, trim: true },
    category: { type: String, required: true, trim: true },
    market: { type: String, required: true, trim: true },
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
    billingModeForcedFree: { type: Boolean, default: false },
    /** Admin bypass of the 10-unit unlock for this vendor. */
    subscriptionUnlockBypassed: { type: Boolean, default: false },
    subscriptionActive: { type: Boolean, default: false },
    subscriptionActivatedAt: { type: Date, default: null },
    subscriptionExpiresAt: { type: Date, default: null, index: true },
    completedOrdersCount: { type: Number, default: 0, min: 0 },
    unitsSold: { type: Number, default: 0, min: 0 },
    shopPhotoUrl: { type: String, default: null },
    passwordHash: { type: String, required: true, select: false },
    status: {
      type: String,
      enum: ['pending', 'active', 'rejected', 'suspended'],
      default: 'pending',
      index: true,
    },
  },
  { timestamps: true }
);

module.exports = mongoose.models.Vendor || mongoose.model('Vendor', vendorSchema);
