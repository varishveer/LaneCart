const mongoose = require('mongoose');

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
    minPrice: { type: Number, required: true, min: 0 },
    maxPrice: { type: Number, required: true, min: 0 },
    quantity: { type: Number, default: 1, min: 1, max: 99 },
    customerName: { type: String, trim: true, default: 'Customer' },
    customerMobile: { type: String, trim: true, default: '' },
    market: { type: String, trim: true, default: 'Aminabad' },
    status: {
      type: String,
      enum: ['pending', 'accepted', 'rejected', 'expired'],
      default: 'pending',
      index: true,
    },
    vendorNote: { type: String, trim: true, default: '' },
    adminNote: { type: String, trim: true, default: '' },
  },
  { timestamps: true, collection: 'pricerequests' }
);

priceRequestSchema.methods.toPublicJSON = function toPublicJSON() {
  return {
    id: this._id.toString(),
    requestNumber: this.requestNumber,
    deviceId: this.deviceId,
    productId: this.productId,
    vendorId: this.vendorId,
    shopId: this.shopId || '',
    productName: this.productName,
    imageUrl: this.imageUrl || null,
    listedPrice: this.listedPrice,
    requestedPrice: this.requestedPrice,
    minPrice: this.minPrice,
    maxPrice: this.maxPrice,
    quantity: this.quantity,
    customerName: this.customerName,
    customerMobile: this.customerMobile || '',
    market: this.market,
    status: this.status,
    vendorNote: this.vendorNote || '',
    adminNote: this.adminNote || '',
    createdAt: this.createdAt,
    updatedAt: this.updatedAt,
  };
};

module.exports =
  mongoose.models.PriceRequest ||
  mongoose.model('PriceRequest', priceRequestSchema);
