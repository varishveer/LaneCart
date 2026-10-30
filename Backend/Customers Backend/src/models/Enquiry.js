const mongoose = require('mongoose');

const enquiryUpdateSchema = new mongoose.Schema(
  {
    title: { type: String, required: true, trim: true },
    detail: { type: String, trim: true, default: '' },
    at: { type: Date, default: Date.now },
  },
  { _id: false }
);

const enquirySchema = new mongoose.Schema(
  {
    enquiryNumber: { type: String, required: true, trim: true, unique: true },
    deviceId: { type: String, trim: true, default: '', index: true },
    productName: { type: String, required: true, trim: true },
    description: { type: String, trim: true, default: '' },
    market: { type: String, trim: true, default: 'Aminabad' },
    photoUrl: { type: String, trim: true, default: '' },
    customerName: { type: String, trim: true, default: 'Customer' },
    customerMobile: { type: String, trim: true, default: '' },
    status: {
      type: String,
      enum: ['searching', 'found', 'not_found'],
      default: 'searching',
      index: true,
    },
    responseNote: { type: String, trim: true, default: '' },
    orderPrice: { type: Number, default: null, min: 0 },
    orderMatchNote: { type: String, trim: true, default: '' },
    updates: { type: [enquiryUpdateSchema], default: [] },
    source: {
      type: String,
      enum: ['customer_app', 'admin', 'mock'],
      default: 'customer_app',
    },
  },
  { timestamps: true }
);

enquirySchema.methods.toPublicJSON = function toPublicJSON() {
  return {
    id: this._id.toString(),
    enquiryNumber: this.enquiryNumber,
    deviceId: this.deviceId || '',
    productName: this.productName,
    description: this.description || '',
    market: this.market,
    photoUrl: this.photoUrl || null,
    customerName: this.customerName,
    customerMobile: this.customerMobile || '',
    status: this.status,
    responseNote: this.responseNote || '',
    orderPrice: this.orderPrice == null ? null : this.orderPrice,
    orderMatchNote: this.orderMatchNote || '',
    updates: (this.updates || []).map((row) => ({
      title: row.title,
      detail: row.detail || '',
      at: row.at,
    })),
    source: this.source,
    createdAt: this.createdAt,
    updatedAt: this.updatedAt,
  };
};

module.exports = mongoose.models.Enquiry || mongoose.model('Enquiry', enquirySchema);
