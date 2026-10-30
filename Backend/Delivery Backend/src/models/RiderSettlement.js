const mongoose = require('mongoose');

/**
 * Ledger for rider money movement (NOT per-order earnings).
 * - remittance: rider pays collected COD/cash to Lane Cart
 * - payout: Lane Cart pays rider (commission / salary — amount set by admin)
 */
const riderSettlementSchema = new mongoose.Schema(
  {
    riderId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Rider',
      required: true,
      index: true,
    },
    type: {
      type: String,
      enum: ['remittance', 'payout'],
      required: true,
      index: true,
    },
    amount: { type: Number, required: true, min: 0 },
    note: { type: String, trim: true, default: '' },
    recordedBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Admin',
      default: null,
    },
    settledAt: { type: Date, default: Date.now, index: true },
  },
  { timestamps: true }
);

riderSettlementSchema.index({ riderId: 1, type: 1, settledAt: -1 });

riderSettlementSchema.methods.toPublicJSON = function toPublicJSON() {
  return {
    id: this._id.toString(),
    riderId: this.riderId ? String(this.riderId) : null,
    type: this.type,
    amount: Number(this.amount) || 0,
    note: this.note || '',
    settledAt: this.settledAt || this.createdAt || null,
    createdAt: this.createdAt,
  };
};

module.exports =
  mongoose.models.RiderSettlement ||
  mongoose.model('RiderSettlement', riderSettlementSchema);
