const mongoose = require('mongoose');

const supportMessageSchema = new mongoose.Schema(
  {
    ticketNumber: { type: String, required: true, unique: true, trim: true },
    deviceId: { type: String, trim: true, default: '', index: true },
    message: { type: String, required: true, trim: true },
    customerName: { type: String, trim: true, default: 'Customer' },
    customerMobile: { type: String, trim: true, default: '' },
    email: { type: String, trim: true, default: '' },
    status: {
      type: String,
      enum: ['open', 'resolved'],
      default: 'open',
      index: true,
    },
    adminNote: { type: String, trim: true, default: '' },
    source: {
      type: String,
      enum: ['customer_app', 'admin'],
      default: 'customer_app',
    },
  },
  { timestamps: true }
);

supportMessageSchema.methods.toPublicJSON = function toPublicJSON() {
  return {
    id: this._id.toString(),
    ticketNumber: this.ticketNumber,
    deviceId: this.deviceId || '',
    message: this.message,
    customerName: this.customerName || 'Customer',
    customerMobile: this.customerMobile || '',
    email: this.email || '',
    status: this.status,
    adminNote: this.adminNote || '',
    source: this.source,
    createdAt: this.createdAt,
    updatedAt: this.updatedAt,
  };
};

module.exports =
  mongoose.models.SupportMessage ||
  mongoose.model('SupportMessage', supportMessageSchema);
