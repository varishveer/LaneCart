const mongoose = require('mongoose');

const orderLineSchema = new mongoose.Schema(
  {
    productId: { type: String, trim: true, default: '' },
    vendorId: { type: String, trim: true, default: '' },
    shopId: { type: String, trim: true, default: '' },
    shopName: { type: String, trim: true, default: 'Shop' },
    name: { type: String, required: true, trim: true },
    category: { type: String, trim: true, default: '' },
    price: { type: Number, required: true, min: 0 },
    quantity: { type: Number, required: true, min: 1, max: 99 },
    imageUrl: { type: String, trim: true, default: '' },
    lineTotal: { type: Number, required: true, min: 0 },
  },
  { _id: false }
);

const cartOrderSchema = new mongoose.Schema(
  {
    orderNumber: { type: String, required: true, unique: true, trim: true },
    deviceId: { type: String, required: true, trim: true, index: true },
    customerName: { type: String, trim: true, default: 'Customer' },
    customerMobile: { type: String, trim: true, default: '' },
    market: { type: String, trim: true, default: 'Aminabad' },
    items: { type: [orderLineSchema], default: [] },
    subtotal: { type: Number, required: true, min: 0 },
    platformFee: { type: Number, default: 0, min: 0 },
    otherCharges: { type: Number, default: 0, min: 0 },
    totalAmount: { type: Number, required: true, min: 0 },
    itemCount: { type: Number, required: true, min: 0 },
    status: {
      type: String,
      enum: [
        'placed',
        'confirming',
        'out_for_delivery',
        'delivered',
        'cancelled',
      ],
      default: 'placed',
      index: true,
    },
    paymentMethod: {
      type: String,
      enum: ['cod', 'upi', 'card'],
      default: 'cod',
    },
    paymentStatus: {
      type: String,
      enum: ['cod', 'paid', 'pending', 'failed'],
      default: 'cod',
    },
    paymentDetail: { type: String, trim: true, default: '' },
    paymentTransactionId: { type: String, trim: true, default: '' },
    deliveryAddress: { type: String, trim: true, default: '' },
    note: { type: String, trim: true, default: '' },
    cancelReason: { type: String, trim: true, default: '' },
    statusTimestamps: {
      placedAt: { type: Date, default: null },
      packingAt: { type: Date, default: null },
      outForDeliveryAt: { type: Date, default: null },
      deliveredAt: { type: Date, default: null },
      cancelledAt: { type: Date, default: null },
    },
    statusUpdatedBy: {
      role: { type: String, trim: true, default: '' },
      id: { type: String, trim: true, default: '' },
      name: { type: String, trim: true, default: '' },
      at: { type: Date, default: null },
    },
    source: {
      type: String,
      enum: ['customer_app', 'admin'],
      default: 'customer_app',
    },
    /** Open to online riders after vendor marks out_for_delivery. */
    deliveryOfferOpen: { type: Boolean, default: false, index: true },
    assignedRiderId: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Rider',
      default: null,
      index: true,
    },
    assignedRiderName: { type: String, trim: true, default: '' },
    riderAcceptedAt: { type: Date, default: null },
    riderPickedAt: { type: Date, default: null },
    /** Riders who soft-declined this offer (still open for others). */
    declinedByRiderIds: {
      type: [{ type: mongoose.Schema.Types.ObjectId, ref: 'Rider' }],
      default: [],
    },
    /** Payout credited to assigned rider on deliver (₹). */
    riderEarning: { type: Number, default: 0, min: 0 },
    vendorPhone: { type: String, trim: true, default: '' },
    vendorAddress: { type: String, trim: true, default: '' },
    deliveryProof: {
      imageUrl: { type: String, trim: true, default: '' },
      latitude: { type: Number, default: null },
      longitude: { type: Number, default: null },
      capturedAt: { type: Date, default: null },
    },
    /** After deliver: rider confirms cash collected or online paid at door. */
    doorPayment: {
      method: {
        type: String,
        enum: ['cash', 'online', ''],
        default: '',
      },
      collectedAt: { type: Date, default: null },
      collectedByRiderId: {
        type: mongoose.Schema.Types.ObjectId,
        ref: 'Rider',
        default: null,
      },
      /** Online UPI: rider-uploaded txn screenshot / proof. */
      proofImageUrl: { type: String, trim: true, default: '' },
    },
    /** Rider reported could not complete delivery (customer unavailable, etc.). */
    deliveryAttempts: {
      type: [
        {
          riderId: {
            type: mongoose.Schema.Types.ObjectId,
            ref: 'Rider',
            default: null,
          },
          riderName: { type: String, trim: true, default: '' },
          reason: { type: String, trim: true, default: '' },
          note: { type: String, trim: true, default: '' },
          hadPicked: { type: Boolean, default: false },
          at: { type: Date, default: Date.now },
        },
      ],
      default: [],
    },
    lastDeliveryFailureReason: { type: String, trim: true, default: '' },
    vendorDispatches: { type: [mongoose.Schema.Types.Mixed], default: [] },
  },
  { timestamps: true, strict: false }
);

function stampStatus(doc, status, actor = {}) {
  if (!doc.statusTimestamps) {
    doc.statusTimestamps = {};
  }
  const now = new Date();
  const ts = doc.statusTimestamps;
  if (status === 'placed' && !ts.placedAt) ts.placedAt = now;
  if (status === 'confirming' && !ts.packingAt) ts.packingAt = now;
  if (status === 'out_for_delivery') {
    if (!ts.packingAt) ts.packingAt = now;
    if (!ts.outForDeliveryAt) ts.outForDeliveryAt = now;
  }
  if (status === 'delivered') {
    if (!ts.packingAt) ts.packingAt = now;
    if (!ts.outForDeliveryAt) ts.outForDeliveryAt = now;
    if (!ts.deliveredAt) ts.deliveredAt = now;
  }
  if (status === 'cancelled' && !ts.cancelledAt) ts.cancelledAt = now;

  doc.statusUpdatedBy = {
    role: String(actor.role || '').trim().slice(0, 40),
    id: String(actor.id || '').trim().slice(0, 80),
    name: String(actor.name || '').trim().slice(0, 80),
    at: now,
  };
  doc.markModified('statusTimestamps');
  doc.markModified('statusUpdatedBy');
}

cartOrderSchema.methods.stampStatus = function stampStatusMethod(status, actor) {
  stampStatus(this, status, actor);
};

cartOrderSchema.methods.toPublicJSON = function toPublicJSON() {
  return {
    id: this._id.toString(),
    orderNumber: this.orderNumber,
    deviceId: this.deviceId,
    customerName: this.customerName || 'Customer',
    customerMobile: this.customerMobile || '',
    market: this.market || 'Aminabad',
    items: (this.items || []).map((item) => ({
      productId: item.productId || '',
      vendorId: item.vendorId || '',
      shopId: item.shopId || '',
      shopName: item.shopName || 'Shop',
      name: item.name,
      category: item.category || '',
      price: item.price,
      quantity: item.quantity,
      imageUrl: item.imageUrl || null,
      lineTotal: item.lineTotal,
    })),
    subtotal: this.subtotal,
    platformFee: this.platformFee || 0,
    otherCharges: this.otherCharges || 0,
    totalAmount:
      this.totalAmount != null
        ? this.totalAmount
        : (this.subtotal || 0) +
          (this.platformFee || 0) +
          (this.otherCharges || 0),
    itemCount: this.itemCount,
    status: this.status,
    paymentMethod: this.paymentMethod || 'cod',
    paymentStatus: this.paymentStatus || 'cod',
    paymentDetail: this.paymentDetail || '',
    paymentTransactionId: this.paymentTransactionId || '',
    deliveryAddress: this.deliveryAddress || '',
    note: this.note || '',
    cancelReason: this.cancelReason || '',
    statusTimestamps: {
      placedAt: this.statusTimestamps?.placedAt || this.createdAt || null,
      packingAt: this.statusTimestamps?.packingAt || null,
      outForDeliveryAt: this.statusTimestamps?.outForDeliveryAt || null,
      deliveredAt: this.statusTimestamps?.deliveredAt || null,
      cancelledAt: this.statusTimestamps?.cancelledAt || null,
    },
    statusUpdatedBy: {
      role: this.statusUpdatedBy?.role || '',
      id: this.statusUpdatedBy?.id || '',
      name: this.statusUpdatedBy?.name || '',
      at: this.statusUpdatedBy?.at || null,
    },
    source: this.source,
    deliveryOfferOpen: !!this.deliveryOfferOpen,
    assignedRiderId: this.assignedRiderId
      ? this.assignedRiderId.toString()
      : null,
    assignedRiderName: this.assignedRiderName || '',
    assignedRiderPhone: this.assignedRiderPhone || '',
    riderAcceptedAt: this.riderAcceptedAt || null,
    riderPickedAt: this.riderPickedAt || null,
    riderEarning: Number(this.riderEarning) || 0,
    vendorPhone: this.vendorPhone || '',
    vendorAddress: this.vendorAddress || '',
    pickupArea: this.market || 'Aminabad',
    dropArea: this.deliveryAddress || '',
    deliveryProof: {
      imageUrl: this.deliveryProof?.imageUrl || '',
      latitude:
        this.deliveryProof?.latitude == null
          ? null
          : Number(this.deliveryProof.latitude),
      longitude:
        this.deliveryProof?.longitude == null
          ? null
          : Number(this.deliveryProof.longitude),
      capturedAt: this.deliveryProof?.capturedAt || null,
    },
    doorPayment: {
      method: this.doorPayment?.method || '',
      collectedAt: this.doorPayment?.collectedAt || null,
      collectedByRiderId: this.doorPayment?.collectedByRiderId
        ? String(this.doorPayment.collectedByRiderId)
        : null,
      proofImageUrl: this.doorPayment?.proofImageUrl || '',
    },
    deliveryAttempts: (this.deliveryAttempts || []).map((row) => ({
      riderId: row.riderId ? String(row.riderId) : null,
      riderName: row.riderName || '',
      reason: row.reason || '',
      note: row.note || '',
      hadPicked: !!row.hadPicked,
      at: row.at || null,
    })),
    lastDeliveryFailureReason: this.lastDeliveryFailureReason || '',
    needsDoorPayment:
      this.status === 'delivered' &&
      !this.doorPayment?.collectedAt &&
      String(this.paymentStatus || '').toLowerCase() !== 'paid',
    createdAt: this.createdAt,
    updatedAt: this.updatedAt,
  };
};

module.exports =
  mongoose.models.CartOrder || mongoose.model('CartOrder', cartOrderSchema);
