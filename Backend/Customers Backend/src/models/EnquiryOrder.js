const mongoose = require('mongoose');

const enquiryOrderSchema = new mongoose.Schema(
  {
    orderNumber: { type: String, required: true, unique: true, trim: true },
    deviceId: { type: String, required: true, trim: true, index: true },
    enquiryId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Enquiry',
      required: true,
      index: true,
    },
    enquiryNumber: { type: String, trim: true, default: '' },
    productName: { type: String, required: true, trim: true },
    price: { type: Number, required: true, min: 0 },
    quantity: { type: Number, required: true, min: 1, max: 99 },
    lineTotal: { type: Number, required: true, min: 0 },
    market: { type: String, trim: true, default: 'Aminabad' },
    photoUrl: { type: String, trim: true, default: '' },
    customerName: { type: String, trim: true, default: 'Customer' },
    customerMobile: { type: String, trim: true, default: '' },
    deliveryNote: { type: String, trim: true, default: '' },
    status: {
      type: String,
      enum: ['placed', 'confirming', 'out_for_delivery', 'delivered', 'cancelled'],
      default: 'placed',
      index: true,
    },
    source: {
      type: String,
      enum: ['customer_app', 'admin'],
      default: 'customer_app',
    },
  },
  { timestamps: true }
);

enquiryOrderSchema.methods.toPublicJSON = function toPublicJSON() {
  return {
    id: this._id.toString(),
    orderNumber: this.orderNumber,
    deviceId: this.deviceId,
    enquiryId: this.enquiryId?.toString?.() || String(this.enquiryId),
    enquiryNumber: this.enquiryNumber || '',
    productName: this.productName,
    price: this.price,
    quantity: this.quantity,
    lineTotal: this.lineTotal,
    market: this.market || 'Aminabad',
    photoUrl: this.photoUrl || null,
    customerName: this.customerName || 'Customer',
    customerMobile: this.customerMobile || '',
    deliveryNote: this.deliveryNote || '',
    status: this.status,
    source: this.source,
    createdAt: this.createdAt,
    updatedAt: this.updatedAt,
  };
};

module.exports = mongoose.models.EnquiryOrder || mongoose.model('EnquiryOrder', enquiryOrderSchema);
