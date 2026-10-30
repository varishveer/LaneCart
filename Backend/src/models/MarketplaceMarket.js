const mongoose = require('mongoose');

const marketplaceMarketSchema = new mongoose.Schema(
  {
    name: { type: String, required: true, trim: true, unique: true },
    slug: { type: String, trim: true },
    city: { type: String, default: 'Lucknow', trim: true },
    sortOrder: { type: Number, default: 0 },
    isActive: { type: Boolean, default: true },
  },
  { timestamps: true }
);

module.exports =
  mongoose.models.MarketplaceMarket ||
  mongoose.model('MarketplaceMarket', marketplaceMarketSchema);
