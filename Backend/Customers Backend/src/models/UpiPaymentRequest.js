const mongoose = require('mongoose');

const upiPaymentRequestSchema = new mongoose.Schema(
  {
    transactionId: {
      type: String,
      required: true,
      unique: true,
      trim: true,
      index: true,
    },
    deviceId: { type: String, required: true, trim: true, index: true },
    customerMobile: { type: String, trim: true, default: '' },
    customerVpa: { type: String, required: true, trim: true, lowercase: true },
    merchantVpa: { type: String, required: true, trim: true, lowercase: true },
    merchantName: { type: String, trim: true, default: 'Lane Cart' },
    amountInr: { type: Number, required: true, min: 1 },
    upiAppId: { type: String, trim: true, default: '' },
    upiAppName: { type: String, trim: true, default: '' },
    note: { type: String, trim: true, default: '' },
    status: {
      type: String,
      enum: ['opened', 'customer_confirmed', 'paid', 'failed', 'expired'],
      default: 'opened',
      index: true,
    },
    cartOrderId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'CartOrder',
      default: null,
    },
  },
  { timestamps: true }
);

upiPaymentRequestSchema.methods.toPublicJSON = function toPublicJSON() {
  return {
    id: this._id.toString(),
    transactionId: this.transactionId,
    deviceId: this.deviceId,
    customerMobile: this.customerMobile || '',
    customerVpa: this.customerVpa,
    merchantVpa: this.merchantVpa,
    merchantName: this.merchantName,
    amountInr: this.amountInr,
    upiAppId: this.upiAppId,
    upiAppName: this.upiAppName,
    note: this.note,
    status: this.status,
    cartOrderId: this.cartOrderId ? this.cartOrderId.toString() : null,
    createdAt: this.createdAt,
    updatedAt: this.updatedAt,
  };
};

module.exports =
  mongoose.models.UpiPaymentRequest ||
  mongoose.model('UpiPaymentRequest', upiPaymentRequestSchema);
