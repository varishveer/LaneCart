const mongoose = require('mongoose');

const marketplaceCategorySchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true, unique: true },
    slug: { type: String, trim: true },
    icon: { type: String, default: 'category' },
    sortOrder: { type: Number, default: 0 },
    isActive: { type: Boolean, default: true },
  },
  { timestamps: true }
);

module.exports =
  mongoose.models.MarketplaceCategory ||
  mongoose.model('MarketplaceCategory', marketplaceCategorySchema);
