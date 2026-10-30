const mongoose = require('mongoose');

const customerProfileSchema = new mongoose.Schema(
  {
    deviceId: {
      type: String,
      required: true,
      unique: true,
      trim: true,
      index: true,
    },
    customerName: { type: String, trim: true, default: '' },
    customerMobile: { type: String, trim: true, default: '' },
  },
  { timestamps: true }
);

customerProfileSchema.methods.toPublicJSON = function toPublicJSON() {
  return {
    id: this._id.toString(),
    deviceId: this.deviceId,
    customerName: this.customerName || '',
    customerMobile: this.customerMobile || '',
    updatedAt: this.updatedAt,
  };
};

module.exports = mongoose.models.CustomerProfile || mongoose.model('CustomerProfile', customerProfileSchema);
