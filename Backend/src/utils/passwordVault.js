const crypto = require('crypto');
const env = require('../config/env');

const PREFIX = 'enc:v1:';

function getEncryptionKey() {
  const secret = env.passwordRevealKey;
  return crypto.createHash('sha256').update(secret).digest();
}

function isEncryptedLoginPassword(value) {
  return typeof value === 'string' && value.startsWith(PREFIX);
}

function encryptLoginPassword(plainPassword) {
  if (plainPassword == null || plainPassword === '') return null;

  const iv = crypto.randomBytes(12);
  const cipher = crypto.createCipheriv('aes-256-gcm', getEncryptionKey(), iv);
  const encrypted = Buffer.concat([
    cipher.update(String(plainPassword), 'utf8'),
    cipher.final(),
  ]);
  const tag = cipher.getAuthTag();
  const payload = Buffer.concat([iv, tag, encrypted]).toString('base64');
  return `${PREFIX}${payload}`;
}

function decryptLoginPassword(storedValue) {
  if (storedValue == null || storedValue === '') return null;

  // Legacy plaintext rows (pre-encryption).
  if (!isEncryptedLoginPassword(storedValue)) {
    return storedValue;
  }

  const raw = Buffer.from(storedValue.slice(PREFIX.length), 'base64');
  if (raw.length < 28) {
    throw new Error('Invalid encrypted password payload');
  }

  const iv = raw.subarray(0, 12);
  const tag = raw.subarray(12, 28);
  const data = raw.subarray(28);
  const decipher = crypto.createDecipheriv(
    'aes-256-gcm',
    getEncryptionKey(),
    iv
  );
  decipher.setAuthTag(tag);
  return Buffer.concat([decipher.update(data), decipher.final()]).toString(
    'utf8'
  );
}

module.exports = {
  PREFIX,
  isEncryptedLoginPassword,
  encryptLoginPassword,
  decryptLoginPassword,
};
