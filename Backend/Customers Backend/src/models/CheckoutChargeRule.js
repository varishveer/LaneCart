const mongoose = require('mongoose');

const checkoutChargeRuleSchema = new mongoose.Schema(
  {
    label: { type: String, required: true, trim: true, maxlength: 80 },
    scope: {
      type: String,
      enum: ['universal', 'category'],
      default: 'universal',
      index: true,
    },
    categoryName: { type: String, trim: true, default: '', maxlength: 80 },
    amountInr: { type: Number, required: true, min: 0 },
    applyPer: {
      type: String,
      enum: ['order', 'line'],
      default: 'order',
    },
    isActive: { type: Boolean, default: true, index: true },
    sortOrder: { type: Number, default: 0 },
  },
  { timestamps: true }
);

checkoutChargeRuleSchema.methods.toPublicJSON = function toPublicJSON() {
  return {
    id: this._id.toString(),
    label: this.label,
    scope: this.scope,
    categoryName: this.categoryName || '',
    amountInr: Math.round(Number(this.amountInr) || 0),
    applyPer: this.applyPer || 'order',
    isActive: this.isActive !== false,
    sortOrder: this.sortOrder || 0,
    createdAt: this.createdAt,
    updatedAt: this.updatedAt,
  };
};

module.exports = mongoose.models.CheckoutChargeRule || mongoose.model('CheckoutChargeRule', checkoutChargeRuleSchema);
