const Vendor = require('../models/Vendor');
const {
  isEncryptedLoginPassword,
  encryptLoginPassword,
} = require('./passwordVault');

/**
 * One-time / startup: encrypt any legacy plaintext loginPassword values.
 */
async function migrateLoginPasswords() {
  const vendors = await Vendor.find({
    loginPassword: { $ne: null, $exists: true },
  }).select('+loginPassword');

  let migrated = 0;
  for (const vendor of vendors) {
    const stored = vendor.loginPassword;
    if (!stored || isEncryptedLoginPassword(stored)) continue;
    vendor.loginPassword = encryptLoginPassword(stored);
    await vendor.save();
    migrated += 1;
  }

  if (migrated > 0) {
    console.log(`Encrypted ${migrated} legacy vendor loginPassword value(s)`);
  }
}

module.exports = { migrateLoginPasswords };
