const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');

const riderSchema = new mongoose.Schema(
  {
    fullName: { type: String, required: true, trim: true },
    phone: {
      type: String,
      required: true,
      unique: true,
      trim: true,
      index: true,
    },
    email: { type: String, trim: true, default: '' },
    city: { type: String, trim: true, default: 'Lucknow' },
    aadhaar: { type: String, trim: true, default: '' },
    pan: { type: String, trim: true, default: '' },
    vehicleType: { type: String, trim: true, default: 'Bike' },
    vehicleNumber: { type: String, trim: true, default: '' },
    vehicleModel: { type: String, trim: true, default: '' },
    vehicleColor: { type: String, trim: true, default: '' },
    licence: { type: String, trim: true, default: '' },
    rcStatus: { type: String, trim: true, default: 'Pending' },
    insurance: { type: String, trim: true, default: 'Active' },
    accountHolder: { type: String, trim: true, default: '' },
    bankName: { type: String, trim: true, default: '' },
    accountNumber: { type: String, trim: true, default: '' },
    ifsc: { type: String, trim: true, default: '' },
    upiId: { type: String, trim: true, default: '' },
    upiQrImageUrl: { type: String, trim: true, default: '' },
    payoutMode: { type: String, trim: true, default: 'Daily settlement' },
    passwordHash: { type: String, required: true },
    status: {
      type: String,
      enum: ['pending', 'active', 'rejected', 'suspended'],
      default: 'pending',
      index: true,
    },
    rejectionReason: { type: String, default: null },
    approvedBy: {
      type: mongoose.Schema.Types.ObjectId,
      ref: 'Admin',
      default: null,
    },
    approvedAt: { type: Date, default: null },
    isOnline: { type: Boolean, default: false, index: true },
    lastOnlineAt: { type: Date, default: null },
    /** Promo credits from rider-targeted coupons (₹). */
    promoCreditBalance: { type: Number, default: 0, min: 0 },
    promoCredits: {
      type: [
        {
          code: { type: String, trim: true, default: '' },
          amount: { type: Number, default: 0, min: 0 },
          redeemedAt: { type: Date, default: Date.now },
        },
      ],
      default: [],
    },
  },
  { timestamps: true }
);

riderSchema.methods.comparePassword = function comparePassword(password) {
  return bcrypt.compare(password, this.passwordHash);
};

riderSchema.statics.hashPassword = async function hashPassword(password) {
  return bcrypt.hash(password, 12);
};

riderSchema.methods.toPublicJSON = function toPublicJSON() {
  return {
    id: this._id.toString(),
    fullName: this.fullName,
    phone: this.phone,
    email: this.email,
    city: this.city,
    aadhaar: this.aadhaar,
    pan: this.pan,
    vehicleType: this.vehicleType,
    vehicleNumber: this.vehicleNumber,
    vehicleModel: this.vehicleModel,
    vehicleColor: this.vehicleColor,
    licence: this.licence,
    rcStatus: this.rcStatus,
    insurance: this.insurance,
    accountHolder: this.accountHolder,
    bankName: this.bankName,
    accountNumber: this.accountNumber,
    ifsc: this.ifsc,
    upiId: this.upiId,
    upiQrImageUrl: this.upiQrImageUrl || '',
    payoutMode: this.payoutMode,
    status: this.status,
    rejectionReason: this.rejectionReason,
    approvedAt: this.approvedAt,
    isOnline: !!this.isOnline,
    lastOnlineAt: this.lastOnlineAt,
    promoCreditBalance: Math.round(Number(this.promoCreditBalance) || 0),
    promoCredits: (this.promoCredits || [])
      .slice(-20)
      .reverse()
      .map((row) => ({
        code: row.code || '',
        amount: Number(row.amount) || 0,
        redeemedAt: row.redeemedAt || null,
      })),
    createdAt: this.createdAt,
    updatedAt: this.updatedAt,
  };
};

module.exports =
  mongoose.models.Rider || mongoose.model('Rider', riderSchema);
