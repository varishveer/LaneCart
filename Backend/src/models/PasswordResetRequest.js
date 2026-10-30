const mongoose = require('mongoose');

const passwordResetRequestSchema = new mongoose.Schema(
  {
    mobile: {
      type: String,
      required: true,
      trim: true,
      index: true,
    },
    accountId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'CustomerAccount',
      required: true,
      index: true,
    },
    customerName: { type: String, trim: true, default: '' },
    customerEmail: { type: String, trim: true, default: '' },
    deviceId: { type: String, trim: true, default: '' },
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

passwordResetRequestSchema.methods.toPublicJSON = function toPublicJSON() {
  return {
    id: this._id.toString(),
    mobile: this.mobile,
    accountId: this.accountId?.toString?.() || String(this.accountId || ''),
    customerName: this.customerName || '',
    customerEmail: this.customerEmail || '',
    deviceId: this.deviceId || '',
    status: this.status,
    adminNote: this.adminNote || '',
    createdAt: this.createdAt,
    updatedAt: this.updatedAt,
    completedAt: this.completedAt || null,
  };
};

module.exports =
  mongoose.models.PasswordResetRequest ||
  mongoose.model('PasswordResetRequest', passwordResetRequestSchema);
