const mongoose = require('mongoose');
const { resolvePublicMediaUrl, mapMediaList } = require('../utils/publicUrl');

const productSchema = new mongoose.Schema(
  {
    vendorId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Vendor',
      required: true,
      index: true,
    },
    categoryId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'ProductCategory',
      required: true,
      index: true,
    },
    categoryName: { type: String, required: true, trim: true },
    name: { type: String, required: true, trim: true },
    /** Average / listed selling price (customer cart price). */
    price: { type: Number, required: true, min: 0 },
    /** Bargain slider start (customer offer floor). */
    minPrice: { type: Number, default: null, min: 0 },
    /** Bargain slider end (customer offer ceiling). */
    maxPrice: { type: Number, default: null, min: 0 },
    /** Internal cost / MRP — admin panel only, not shown in customer app. */
    originalPrice: { type: Number, default: null, min: 0 },
    description: { type: String, trim: true, default: '' },
    details: { type: String, trim: true, default: '' },
    imageUrl: { type: String, default: null },
    imageUrls: { type: [String], default: [] },
    stockLeft: { type: Number, default: null, min: 0 },
    availableSizes: { type: [String], default: [] },
    sizeQuantities: { type: Object, default: {} },
    averageRating: { type: Number, default: 5.0, min: 1, max: 5 },
    reviewCount: { type: Number, default: 0, min: 0 },
    inStock: { type: Boolean, default: true },
    isActive: { type: Boolean, default: true, index: true },
  },
  { timestamps: true }
);

productSchema.methods.toPublicJSON = function toPublicJSON() {
  const imageUrls = mapMediaList(
    Array.isArray(this.imageUrls) ? this.imageUrls.filter(Boolean) : []
  );
  const primaryImage =
    imageUrls[0] || resolvePublicMediaUrl(this.imageUrl) || null;

  return {
    id: this._id,
    categoryId: this.categoryId,
    categoryName: this.categoryName,
    name: this.name,
    price: this.price,
    minPrice: this.minPrice ?? null,
    maxPrice: this.maxPrice ?? null,
    description: this.description,
    details: this.details,
    imageUrl: primaryImage,
    imageUrls: imageUrls.length ? imageUrls : primaryImage ? [primaryImage] : [],
    stockLeft: this.stockLeft,
    availableSizes: Array.isArray(this.availableSizes)
      ? this.availableSizes.filter((s) => s && String(s).trim())
      : [],
    sizeQuantities:
      this.sizeQuantities && typeof this.sizeQuantities === 'object'
        ? this.sizeQuantities
        : {},
    averageRating: typeof this.averageRating === 'number' ? this.averageRating : 5.0,
    reviewCount: Number(this.reviewCount) || 0,
    inStock: this.inStock,
    isActive: this.isActive,
    createdAt: this.createdAt,
    updatedAt: this.updatedAt,
  };
};

productSchema.methods.toAdminJSON = function toAdminJSON() {
  return {
    ...this.toPublicJSON(),
    originalPrice: this.originalPrice ?? null,
  };
};

module.exports = mongoose.models.Product || mongoose.model('Product', productSchema);
