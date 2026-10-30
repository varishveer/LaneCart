const mongoose = require('mongoose');

const cartItemSchema = new mongoose.Schema(
  {
    productId: { type: String, required: true, trim: true },
    vendorId: { type: String, trim: true, default: '' },
    shopId: { type: String, trim: true, default: '' },
    shopName: { type: String, trim: true, default: 'Shop' },
    name: { type: String, required: true, trim: true },
    category: { type: String, trim: true, default: '' },
    categoryName: { type: String, trim: true, default: '' },
    price: { type: Number, required: true, min: 0 },
    /** Vendor average listed price (slider center). */
    listedPrice: { type: Number, default: null, min: 0 },
    minPrice: { type: Number, default: null, min: 0 },
    maxPrice: { type: Number, default: null, min: 0 },
    imageUrl: { type: String, trim: true, default: '' },
    imageUrls: { type: [String], default: [] },
    market: { type: String, trim: true, default: 'Aminabad' },
    inStock: { type: Boolean, default: true },
    customerVisible: { type: Boolean, default: true },
    quantity: { type: Number, required: true, min: 1, max: 99, default: 1 },
  },
  { _id: false }
);

const cartSchema = new mongoose.Schema(
  {
    deviceId: {
      type: String,
      required: true,
      unique: true,
      trim: true,
      index: true,
    },
    customerName: { type: String, trim: true, default: 'Customer' },
    customerMobile: { type: String, trim: true, default: '' },
    market: { type: String, trim: true, default: 'Aminabad' },
    items: { type: [cartItemSchema], default: [] },
  },
  { timestamps: true }
);

cartSchema.methods.toPublicJSON = function toPublicJSON() {
  const items = (this.items || []).map((item) => {
    const quantity = item.quantity || 1;
    const price = item.price || 0;
    return {
      productId: item.productId,
      vendorId: item.vendorId || '',
      shopId: item.shopId || '',
      shopName: item.shopName || 'Shop',
      name: item.name,
      category: item.category || '',
      categoryName: item.categoryName || item.category || '',
      price,
      listedPrice:
        item.listedPrice != null && item.listedPrice > 0
          ? item.listedPrice
          : price,
      minPrice: item.minPrice != null && item.minPrice > 0 ? item.minPrice : null,
      maxPrice: item.maxPrice != null && item.maxPrice > 0 ? item.maxPrice : null,
      imageUrl: item.imageUrl || null,
      imageUrls: Array.isArray(item.imageUrls) ? item.imageUrls.filter(Boolean) : [],
      market: item.market || 'Aminabad',
      inStock: item.inStock !== false,
      customerVisible: item.customerVisible !== false,
      quantity,
      lineTotal: price * quantity,
    };
  });

  const subtotal = items.reduce((sum, row) => sum + row.lineTotal, 0);
  const itemCount = items.reduce((sum, row) => sum + row.quantity, 0);

  return {
    id: this._id.toString(),
    deviceId: this.deviceId,
    customerName: this.customerName || 'Customer',
    customerMobile: this.customerMobile || '',
    market: this.market || 'Aminabad',
    items,
    itemCount,
    lineCount: items.length,
    subtotal,
    updatedAt: this.updatedAt,
  };
};

module.exports = mongoose.models.Cart || mongoose.model('Cart', cartSchema);
