const jwt = require('jsonwebtoken');
const env = require('../config/env');

function signVendorToken(vendor) {
  return jwt.sign(
    {
      sub: vendor._id.toString(),
      role: 'vendor',
      shopId: vendor.shopId,
      status: vendor.status,
    },
    env.jwtSecret,
    { expiresIn: env.jwtExpiresIn }
  );
}

module.exports = { signVendorToken };
