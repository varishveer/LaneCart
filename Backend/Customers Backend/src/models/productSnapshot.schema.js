const mongoose = require('mongoose');

const productSnapshotSchema = new mongoose.Schema(
  {
    productId: { type: String, required: true, trim: true },
    vendorId: { type: String, trim: true, default: '' },
    shopId: { type: String, trim: true, default: '' },
    shopName: { type: String, trim: true, default: 'Shop' },
    name: { type: String, required: true, trim: true },
    category: { type: String, trim: true, default: '' },
    categoryName: { type: String, trim: true, default: '' },
    price: { type: Number, required: true, min: 0 },
    minPrice: { type: Number, min: 0 },
    maxPrice: { type: Number, min: 0 },
    imageUrl: { type: String, trim: true, default: '' },
    imageUrls: { type: [String], default: [] },
    market: { type: String, trim: true, default: 'Aminabad' },
    inStock: { type: Boolean, default: true },
    customerVisible: { type: Boolean, default: true },
    description: { type: String, trim: true, default: '' },
    details: { type: String, trim: true, default: '' },
  },
  { _id: false }
);

module.exports = productSnapshotSchema;
