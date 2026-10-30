const mongoose = require('mongoose');
const productSnapshotSchema = require('./productSnapshot.schema');

const recentViewsSchema = new mongoose.Schema(
  {
    deviceId: {
      type: String,
      required: true,
      unique: true,
      trim: true,
      index: true,
    },
    items: { type: [productSnapshotSchema], default: [] },
  },
  { timestamps: true }
);

recentViewsSchema.methods.toPublicJSON = function toPublicJSON() {
  const items = (this.items || []).map((item) => ({
    productId: item.productId,
    vendorId: item.vendorId || '',
    shopId: item.shopId || '',
    shopName: item.shopName || 'Shop',
    name: item.name,
    category: item.category || '',
    categoryName: item.categoryName || item.category || '',
    price: item.price || 0,
    minPrice: item.minPrice ?? null,
    maxPrice: item.maxPrice ?? null,
    imageUrl: item.imageUrl || null,
    imageUrls: Array.isArray(item.imageUrls)
      ? item.imageUrls.filter(Boolean)
      : [],
    market: item.market || 'Aminabad',
    inStock: item.inStock !== false,
    customerVisible: item.customerVisible !== false,
    description: item.description || '',
    details: item.details || '',
  }));

  return {
    id: this._id.toString(),
    deviceId: this.deviceId,
    items,
    count: items.length,
    updatedAt: this.updatedAt,
  };
};

module.exports = mongoose.models.RecentViews || mongoose.model('RecentViews', recentViewsSchema);
