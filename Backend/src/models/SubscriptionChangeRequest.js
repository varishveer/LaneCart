const mongoose = require('mongoose');

const subscriptionChangeRequestSchema = new mongoose.Schema(
  {
    vendorId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Vendor',
      required: true,
      index: true,
    },
    currentPlan: {
      type: String,
      enum: ['basic', 'standard', 'gold'],
      required: true,
    },
    requestedPlan: {
      type: String,
      enum: ['basic', 'standard', 'gold'],
      required: true,
    },
    amount: { type: Number, required: true, min: 0 },
    originalAmount: { type: Number, default: null, min: 0 },
    couponCode: { type: String, trim: true, default: '', uppercase: true },
    couponDiscount: { type: Number, default: 0, min: 0 },
    currency: { type: String, default: 'INR' },
    upiId: { type: String, required: true, trim: true },
    payeeName: { type: String, required: true, trim: true },
    payerUpiId: { type: String, trim: true, default: null },
    paymentUtr: { type: String, trim: true, default: null, index: true },
    utrSubmittedAt: { type: Date, default: null },
    paymentNote: { type: String, trim: true, default: '' },
    qrPayload: { type: String, required: true },
    status: {
      type: String,
      enum: ['pending', 'approved', 'rejected', 'cancelled'],
      default: 'pending',
      index: true,
    },
    rejectionReason: { type: String, default: null },
    reviewedBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Admin',
      default: null,
    },
    reviewedAt: { type: Date, default: null },
  },
  { timestamps: true }
);

subscriptionChangeRequestSchema.index({ vendorId: 1, status: 1, createdAt: -1 });
subscriptionChangeRequestSchema.index(
  { paymentUtr: 1 },
  {
    unique: true,
    partialFilterExpression: {
      paymentUtr: { $type: 'string', $gt: '' },
      status: { $in: ['pending', 'approved'] },
    },
  }
);

subscriptionChangeRequestSchema.methods.toPublicJSON = function toPublicJSON() {
  return {
    id: this._id.toString(),
    vendorId: this.vendorId.toString(),
    currentPlan: this.currentPlan,
    requestedPlan: this.requestedPlan,
    amount: this.amount,
    originalAmount: this.originalAmount != null ? this.originalAmount : this.amount,
    couponCode: this.couponCode || '',
    couponDiscount: Number(this.couponDiscount) || 0,
    currency: this.currency,
    upiId: this.upiId,
    payeeName: this.payeeName,
    payerUpiId: this.payerUpiId || null,
    paymentUtr: this.paymentUtr || null,
    utrSubmittedAt: this.utrSubmittedAt || null,
    paymentNote: this.paymentNote,
    qrPayload: this.qrPayload,
    status: this.status,
    rejectionReason: this.rejectionReason,
    reviewedAt: this.reviewedAt,
    createdAt: this.createdAt,
    updatedAt: this.updatedAt,
  };
};

module.exports = mongoose.models.SubscriptionChangeRequest || mongoose.model('SubscriptionChangeRequest',
  subscriptionChangeRequestSchema
);
