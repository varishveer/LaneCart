const crypto = require('crypto');

function generateShopId() {
  const suffix = crypto.randomInt(100000, 999999);
  return `LOC-${suffix}`;
}

function generatePassword(length = 10) {
  const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789@#';
  let password = '';
  for (let i = 0; i < length; i += 1) {
    password += chars[crypto.randomInt(0, chars.length)];
  }
  return password;
}

module.exports = { generateShopId, generatePassword };
