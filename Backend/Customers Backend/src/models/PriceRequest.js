const mongoose = require('mongoose');
const { resolvePublicMediaUrl } = require('../utils/publicUrl');

const MAX_BID_ATTEMPTS = 3;
const LOCK_HOURS_AFTER_MAX_REJECTS = 24;
const ACCEPTED_PRICE_HOURS = 24;

const bidHistorySchema = new mongoose.Schema(
  {
    attempt: { type: Number, required: true, min: 1 },
    price: { type: Number, required: true, min: 0 },
    status: {
      type: String,
      enum: ['submitted', 'accepted', 'rejected'],
      required: true,
    },
    at: { type: Date, default: Date.now },
    note: { type: String, trim: true, default: '' },
  },
  { _id: false }
);

const priceRequestSchema = new mongoose.Schema(
  {
    requestNumber: { type: String, required: true, trim: true, unique: true },
    deviceId: { type: String, required: true, trim: true, index: true },
    productId: { type: String, required: true, trim: true, index: true },
    vendorId: { type: String, required: true, trim: true, index: true },
    shopId: { type: String, trim: true, default: '' },
    productName: { type: String, required: true, trim: true },
    imageUrl: { type: String, trim: true, default: '' },
    listedPrice: { type: Number, required: true, min: 0 },
    requestedPrice: { type: Number, required: true, min: 0 },
    acceptedPrice: { type: Number, default: null, min: 0 },
    acceptedAt: { type: Date, default: null },
    acceptedUntil: { type: Date, default: null },
    minPrice: { type: Number, required: true, min: 0 },
    maxPrice: { type: Number, required: true, min: 0 },
    quantity: { type: Number, default: 1, min: 1, max: 99 },
    bidAttempt: { type: Number, default: 1, min: 1, max: MAX_BID_ATTEMPTS },
    rejectCount: { type: Number, default: 0, min: 0, max: MAX_BID_ATTEMPTS },
    bidHistory: { type: [bidHistorySchema], default: [] },
    lockedUntil: { type: Date, default: null },
    customerName: { type: String, trim: true, default: 'Customer' },
    customerMobile: { type: String, trim: true, default: '' },
    market: { type: String, trim: true, default: 'Aminabad' },
    status: {
      type: String,
      enum: [
        'pending',
        'accepted',
        'rejected',
        'locked',
        'expired',
        'cancelled',
      ],
      default: 'pending',
      index: true,
    },
    vendorNote: { type: String, trim: true, default: '' },
    adminNote: { type: String, trim: true, default: '' },
    customerMessage: { type: String, trim: true, default: '' },
  },
  { timestamps: true, collection: 'pricerequests' }
);

priceRequestSchema.index({ deviceId: 1, productId: 1 });
priceRequestSchema.index({ customerMobile: 1, updatedAt: -1 });

priceRequestSchema.methods.isLockedNow = function isLockedNow() {
  return (
    this.lockedUntil != null &&
    new Date(this.lockedUntil).getTime() > Date.now()
  );
};

priceRequestSchema.methods.isAcceptedPriceActive =
  function isAcceptedPriceActive() {
    if (this.status !== 'accepted') return false;
    if (!this.acceptedUntil) return false;
    return new Date(this.acceptedUntil).getTime() > Date.now();
  };

priceRequestSchema.methods.toPublicJSON = function toPublicJSON() {
  const lockedNow = this.isLockedNow();
  const acceptedActive = this.isAcceptedPriceActive();
  const rejectCount = Math.max(0, Number(this.rejectCount) || 0);
  const acceptedPrice =
    this.acceptedPrice != null
      ? Math.round(Number(this.acceptedPrice) || 0)
      : Math.round(Number(this.requestedPrice) || 0);
  return {
    id: this._id.toString(),
    requestNumber: this.requestNumber,
    deviceId: this.deviceId,
    productId: this.productId,
    vendorId: this.vendorId,
    shopId: this.shopId || '',
    productName: this.productName,
    imageUrl: resolvePublicMediaUrl(this.imageUrl) || this.imageUrl || null,
    listedPrice: this.listedPrice,
    requestedPrice: this.requestedPrice,
    acceptedPrice: acceptedActive ? acceptedPrice : null,
    acceptedAt: this.acceptedAt || null,
    acceptedUntil: this.acceptedUntil || null,
    approvedPriceActive: acceptedActive,
    minPrice: this.minPrice,
    maxPrice: this.maxPrice,
    quantity: this.quantity,
    bidAttempt: this.bidAttempt || 1,
    rejectCount,
    rejectedCount: rejectCount,
    maxBidAttempts: MAX_BID_ATTEMPTS,
    bidsRemaining: lockedNow
      ? 0
      : Math.max(0, MAX_BID_ATTEMPTS - rejectCount),
    lockedToListed: lockedNow,
    lockedUntil: this.lockedUntil || null,
    bidHistory: (this.bidHistory || []).map((row) => ({
      attempt: row.attempt,
      price: row.price,
      status: row.status,
      at: row.at,
      note: row.note || '',
    })),
    customerName: this.customerName,
    customerMobile: this.customerMobile || '',
    market: this.market,
    status: lockedNow ? 'locked' : this.status,
    vendorNote: this.vendorNote || '',
    adminNote: this.adminNote || '',
    customerMessage: this.customerMessage || '',
    createdAt: this.createdAt,
    updatedAt: this.updatedAt,
  };
};

module.exports = mongoose.models.PriceRequest || mongoose.model('PriceRequest', priceRequestSchema);
module.exports.MAX_BID_ATTEMPTS = MAX_BID_ATTEMPTS;
module.exports.LOCK_HOURS_AFTER_MAX_REJECTS = LOCK_HOURS_AFTER_MAX_REJECTS;
module.exports.ACCEPTED_PRICE_HOURS = ACCEPTED_PRICE_HOURS;
