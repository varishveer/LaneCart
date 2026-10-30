const mongoose = require('mongoose');

const riderPasswordResetRequestSchema = new mongoose.Schema(
  {
    phone: {
      type: String,
      required: true,
      trim: true,
      index: true,
    },
    riderId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Rider',
      required: true,
      index: true,
    },
    riderName: { type: String, trim: true, default: '' },
    status: {
      type: String,
      enum: ['pending', 'completed', 'rejected'],
      default: 'pending',
      index: true,
    },
    adminNote: { type: String, trim: true, default: '' },
    completedAt: { type: Date },
  },
  { timestamps: true }
);

riderPasswordResetRequestSchema.methods.toPublicJSON =
  function toPublicJSON() {
    return {
      id: this._id.toString(),
      phone: this.phone,
      riderId: this.riderId?.toString?.() || String(this.riderId || ''),
      riderName: this.riderName || '',
      status: this.status,
      adminNote: this.adminNote || '',
      createdAt: this.createdAt,
      updatedAt: this.updatedAt,
      completedAt: this.completedAt || null,
    };
  };

module.exports =
  mongoose.models.RiderPasswordResetRequest ||
  mongoose.model('RiderPasswordResetRequest', riderPasswordResetRequestSchema);
