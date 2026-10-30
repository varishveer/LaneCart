const mongoose = require('mongoose');

const reviewSchema = new mongoose.Schema(
  {
    productId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Product',
      required: true,
      index: true,
    },
    productName: { type: String, default: '', trim: true },
    vendorId: { type: String, default: '', trim: true },
    vendorName: { type: String, default: '', trim: true },
    vendorMarket: { type: String, default: '', trim: true },
    orderId: { type: String, required: true, trim: true, index: true },
    deviceId: { type: String, required: true, trim: true, index: true },
    customerName: { type: String, default: 'Customer', trim: true },
    rating: { type: Number, required: true, min: 1, max: 5 },
    comment: { type: String, trim: true, default: '' },
    verifiedPurchase: { type: Boolean, default: true },
    status: {
      type: String,
      enum: ['pending', 'approved', 'rejected'],
      default: 'pending',
      index: true,
    },
  },
  { timestamps: true }
);

reviewSchema.index({ productId: 1, orderId: 1 }, { unique: true });

module.exports =
  mongoose.models.ProductReview ||
  mongoose.model('ProductReview', reviewSchema);
