const mongoose = require('mongoose');

const orderItemSchema = new mongoose.Schema(
  {
    productId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Product',
      default: null,
    },
    name: { type: String, required: true, trim: true },
    quantity: { type: Number, required: true, min: 1, default: 1 },
    unitPrice: { type: Number, required: true, min: 0 },
    lineTotal: { type: Number, required: true, min: 0 },
  },
  { _id: false }
);

const orderSchema = new mongoose.Schema(
  {
    vendorId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Vendor',
      required: true,
      index: true,
    },
    orderNumber: { type: String, required: true, trim: true },
    customerName: { type: String, trim: true, default: 'Customer' },
    items: {
      type: [orderItemSchema],
      default: [],
    },
    note: { type: String, trim: true, default: '' },
    paymentMethod: {
      type: String,
      trim: true,
      default: 'Paid via Lane Cart',
    },
    deliveryFee: { type: Number, default: 0, min: 0 },
    totalAmount: { type: Number, required: true, min: 0 },
    status: {
      type: String,
      enum: [
        'new',
        'preparing',
        'ready',
        'out_for_delivery',
        'delivered',
        'cancelled',
        'return_requested',
        'returned',
        'exchange_requested',
        'exchanged',
      ],
      default: 'new',
      index: true,
    },
    closureReason: { type: String, trim: true, default: '' },
    issueRequestedAt: { type: Date, default: null },
    issueRequestedBy: {
      type: String,
      enum: ['vendor', 'admin', 'system'],
      default: null,
    },
    closedAt: { type: Date, default: null },
    closedBy: {
      type: String,
      enum: ['vendor', 'admin', 'system'],
      default: null,
    },
    source: {
      type: String,
      enum: ['admin', 'legacy'],
      default: 'admin',
    },
  },
  { timestamps: true }
);

orderSchema.index({ vendorId: 1, createdAt: -1 });
orderSchema.index({ vendorId: 1, status: 1, createdAt: -1 });

orderSchema.methods.toPublicJSON = function toPublicJSON() {
  return {
    id: this._id.toString(),
    orderNumber: this.orderNumber,
    customerName: this.customerName,
    items: (this.items || []).map((item) => ({
      productId: item.productId ? item.productId.toString() : null,
      name: item.name,
      quantity: item.quantity,
      unitPrice: item.unitPrice,
      lineTotal: item.lineTotal,
      price: item.lineTotal,
    })),
    note: this.note || null,
    paymentMethod: this.paymentMethod,
    deliveryFee: this.deliveryFee,
    totalAmount: this.totalAmount,
    status: normalizeOrderStatus(this.status),
    closureReason: this.closureReason || null,
    issueRequestedAt: this.issueRequestedAt || null,
    issueRequestedBy: this.issueRequestedBy || null,
    closedAt: this.closedAt || null,
    closedBy: this.closedBy || null,
    createdAt: this.createdAt,
    updatedAt: this.updatedAt,
  };
};

function normalizeOrderStatus(status) {
  const legacyMap = {
    pending: 'new',
    confirmed: 'preparing',
    completed: 'delivered',
    cancelled: 'cancelled',
  };
  return legacyMap[status] || status;
}

module.exports = mongoose.models.Order || mongoose.model('Order', orderSchema);
