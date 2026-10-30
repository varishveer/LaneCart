const mongoose = require('mongoose');

const customerAccountSchema = new mongoose.Schema(
  {
    mobile: {
      type: String,
      required: true,
      unique: true,
      trim: true,
      index: true,
    },
    email: {
      type: String,
      trim: true,
      lowercase: true,
      default: '',
    },
    passwordHash: {
      type: String,
      required: true,
      select: false,
    },
    name: {
      type: String,
      trim: true,
      default: '',
    },
    /** Bumped on password change/reset — clients use this to force logout. */
    passwordRevision: {
      type: Number,
      default: 1,
    },
  },
  { timestamps: true }
);

customerAccountSchema.methods.toPublicJSON = function toPublicJSON() {
  return {
    id: this._id.toString(),
    mobile: this.mobile,
    email: this.email || '',
    name: this.name || '',
    passwordRevision: this.passwordRevision || 1,
    createdAt: this.createdAt,
    updatedAt: this.updatedAt,
  };
};

customerAccountSchema.index(
  { email: 1 },
  {
    unique: true,
    sparse: true,
    partialFilterExpression: { email: { $type: 'string', $gt: '' } },
  }
);

module.exports = mongoose.models.CustomerAccount || mongoose.model('CustomerAccount', customerAccountSchema);
