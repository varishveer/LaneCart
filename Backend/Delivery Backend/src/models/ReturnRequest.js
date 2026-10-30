const mongoose = require('mongoose');

const returnItemSchema = new mongoose.Schema(
  {
    productId: { type: String, trim: true, default: '' },
    vendorId: { type: String, trim: true, default: '' },
    shopName: { type: String, trim: true, default: '' },
    name: { type: String, trim: true, default: '' },
    category: { type: String, trim: true, default: '' },
    quantity: { type: Number, required: true, min: 1, max: 99 },
    unitPrice: { type: Number, default: 0, min: 0 },
    lineTotal: { type: Number, default: 0, min: 0 },
    imageUrl: { type: String, trim: true, default: '' },
  },
  { _id: false }
);

const exchangeCandidateSchema = new mongoose.Schema(
  {
    productId: { type: String, trim: true, default: '' },
    name: { type: String, trim: true, default: '' },
    price: { type: Number, default: 0, min: 0 },
    imageUrl: { type: String, trim: true, default: '' },
    stockLeft: { type: Number, default: null },
  },
  { _id: false }
);

/**
 * Return / exchange after delivery.
 *
 * Flow:
 * 1) Customer requests → status=requested
 * 2) Admin approves → status=approved (sent to vendor)
 * 3) Vendor chooses:
 *    - return → return_pay_pending → pay Lane Cart UPI → return_pay_review
 *      → admin verifies → refunded
 *    - exchange → exchange_awaiting_receive → exchange_received → exchange_sent
 *      → admin marks delivered → exchanged
 */
const returnRequestSchema = new mongoose.Schema(
  {
    requestNumber: { type: String, required: true, unique: true, trim: true },
    cartOrderId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'CartOrder',
      required: true,
      index: true,
    },
    orderNumber: { type: String, trim: true, default: '', index: true },
    deviceId: { type: String, required: true, trim: true, index: true },
    customerName: { type: String, trim: true, default: 'Customer' },
    customerMobile: { type: String, trim: true, default: '' },
    /**
     * Suggested at create; vendor may override when choosing.
     * pending = vendor has not chosen yet after admin approve.
     */
    type: {
      type: String,
      enum: ['pending', 'exchange', 'refund'],
      required: true,
      index: true,
    },
    /** Auto suggestion shown to admin/vendor (does not lock vendor choice). */
    suggestedType: {
      type: String,
      enum: ['exchange', 'refund', ''],
      default: '',
    },
    status: {
      type: String,
      enum: [
        'requested',
        'approved',
        'rejected',
        'return_pay_pending',
        'return_pay_review',
        'refunded',
        'exchange_awaiting_receive',
        'exchange_received',
        'exchange_sent',
        'exchanged',
        'cancelled',
      ],
      default: 'requested',
      index: true,
    },
    reason: {
      type: String,
      enum: ['damaged'],
      default: 'damaged',
    },
    reasonNote: { type: String, trim: true, default: '' },
    items: { type: [returnItemSchema], default: [] },
    exchangeCandidates: { type: [exchangeCandidateSchema], default: [] },
    selectedExchangeProductId: { type: String, trim: true, default: '' },
    refundAmountInr: { type: Number, default: 0, min: 0 },
    windowExpiresAt: { type: Date, default: null },
    policyNote: { type: String, trim: true, default: '' },
    adminNote: { type: String, trim: true, default: '' },
    /** Vendor who acted on this request. */
    assignedVendorId: { type: String, trim: true, default: '', index: true },
    /** Rider handling exchange logistics (claim / original delivery rider). */
    assignedRiderId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Rider',
      default: null,
      index: true,
    },
    assignedRiderName: { type: String, trim: true, default: '' },
    vendorDecisionAt: { type: Date, default: null },
    /** Return path: vendor pays Lane Cart (Uzaif) UPI. */
    returnPayment: {
      amountInr: { type: Number, default: 0, min: 0 },
      merchantVpa: { type: String, trim: true, default: '' },
      payeeName: { type: String, trim: true, default: '' },
      utr: { type: String, trim: true, default: '' },
      utrSubmittedAt: { type: Date, default: null },
      verifiedAt: { type: Date, default: null },
      failedAt: { type: Date, default: null },
      failNote: { type: String, trim: true, default: '' },
    },
    exchangeTimestamps: {
      receivedAt: { type: Date, default: null },
      sentAt: { type: Date, default: null },
      deliveredAt: { type: Date, default: null },
    },
    statusTimestamps: {
      requestedAt: { type: Date, default: null },
      approvedAt: { type: Date, default: null },
      rejectedAt: { type: Date, default: null },
      closedAt: { type: Date, default: null },
    },
    statusUpdatedBy: {
      role: { type: String, trim: true, default: '' },
      id: { type: String, trim: true, default: '' },
      name: { type: String, trim: true, default: '' },
      at: { type: Date, default: null },
    },
  },
  { timestamps: true }
);

returnRequestSchema.methods.toPublicJSON = function toPublicJSON() {
  return {
    id: this._id.toString(),
    requestNumber: this.requestNumber,
    cartOrderId: this.cartOrderId ? this.cartOrderId.toString() : '',
    orderNumber: this.orderNumber || '',
    deviceId: this.deviceId,
    customerName: this.customerName || 'Customer',
    customerMobile: this.customerMobile || '',
    type: this.type,
    suggestedType: this.suggestedType || '',
    status: this.status,
    reason: this.reason || 'damaged',
    reasonNote: this.reasonNote || '',
    items: (this.items || []).map((item) => ({
      productId: item.productId || '',
      vendorId: item.vendorId || '',
      shopName: item.shopName || '',
      name: item.name || '',
      category: item.category || '',
      quantity: item.quantity,
      unitPrice: item.unitPrice || 0,
      lineTotal: item.lineTotal || 0,
      imageUrl: item.imageUrl || '',
    })),
    exchangeCandidates: (this.exchangeCandidates || []).map((row) => ({
      productId: row.productId || '',
      name: row.name || '',
      price: row.price || 0,
      imageUrl: row.imageUrl || '',
      stockLeft: row.stockLeft,
    })),
    selectedExchangeProductId: this.selectedExchangeProductId || '',
    refundAmountInr: this.refundAmountInr || 0,
    windowExpiresAt: this.windowExpiresAt || null,
    policyNote: this.policyNote || '',
    adminNote: this.adminNote || '',
    assignedVendorId: this.assignedVendorId || '',
    assignedRiderId: this.assignedRiderId
      ? this.assignedRiderId.toString()
      : null,
    assignedRiderName: this.assignedRiderName || '',
    vendorDecisionAt: this.vendorDecisionAt || null,
    returnPayment: {
      amountInr: this.returnPayment?.amountInr || 0,
      merchantVpa: this.returnPayment?.merchantVpa || '',
      payeeName: this.returnPayment?.payeeName || '',
      utr: this.returnPayment?.utr || '',
      utrSubmittedAt: this.returnPayment?.utrSubmittedAt || null,
      verifiedAt: this.returnPayment?.verifiedAt || null,
      failedAt: this.returnPayment?.failedAt || null,
      failNote: this.returnPayment?.failNote || '',
    },
    exchangeTimestamps: {
      receivedAt: this.exchangeTimestamps?.receivedAt || null,
      sentAt: this.exchangeTimestamps?.sentAt || null,
      deliveredAt: this.exchangeTimestamps?.deliveredAt || null,
    },
    statusTimestamps: {
      requestedAt: this.statusTimestamps?.requestedAt || this.createdAt || null,
      approvedAt: this.statusTimestamps?.approvedAt || null,
      rejectedAt: this.statusTimestamps?.rejectedAt || null,
      closedAt: this.statusTimestamps?.closedAt || null,
    },
    statusUpdatedBy: {
      role: this.statusUpdatedBy?.role || '',
      id: this.statusUpdatedBy?.id || '',
      name: this.statusUpdatedBy?.name || '',
      at: this.statusUpdatedBy?.at || null,
    },
    createdAt: this.createdAt,
    updatedAt: this.updatedAt,
  };
};

module.exports = mongoose.models.ReturnRequest || mongoose.model('ReturnRequest', returnRequestSchema);
module.exports.RETURN_WINDOW_MINUTES = 30;
