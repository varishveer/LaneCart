const mongoose = require('mongoose');

const PLACE_TYPES = ['Home', 'Work', 'Other'];

const addressSchema = new mongoose.Schema(
  {
    id: { type: String, required: true, trim: true },
    /** Home | Work | Other — admin / delivery rider */
    label: { type: String, trim: true, default: 'Home' },
    /** Customer-only nickname ("Save address as") */
    savedAs: { type: String, trim: true, default: '' },
    line1: { type: String, required: true, trim: true },
    line2: { type: String, trim: true, default: '' },
    landmark: { type: String, trim: true, default: '' },
    city: { type: String, trim: true, default: 'Lucknow' },
    pincode: { type: String, required: true, trim: true },
    isDefault: { type: Boolean, default: false },
  },
  { _id: false }
);

const customerAddressesSchema = new mongoose.Schema(
  {
    deviceId: {
      type: String,
      required: true,
      unique: true,
      trim: true,
      index: true,
    },
    addresses: { type: [addressSchema], default: [] },
  },
  { timestamps: true }
);

customerAddressesSchema.methods.toPublicJSON = function toPublicJSON() {
  const addresses = (this.addresses || []).map((row) => ({
    id: row.id,
    label: PLACE_TYPES.includes(row.label) ? row.label : 'Other',
    savedAs: row.savedAs || '',
    line1: row.line1,
    line2: row.line2 || '',
    landmark: row.landmark || '',
    city: row.city || 'Lucknow',
    pincode: row.pincode,
    isDefault: row.isDefault === true,
  }));

  return {
    id: this._id.toString(),
    deviceId: this.deviceId,
    addresses,
    count: addresses.length,
    updatedAt: this.updatedAt,
  };
};

module.exports = mongoose.models.CustomerAddresses || mongoose.model('CustomerAddresses', customerAddressesSchema);
module.exports.PLACE_TYPES = PLACE_TYPES;
