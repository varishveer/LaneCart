const AppError = require('./AppError');

const VPA_PATTERN =
  /^[a-zA-Z0-9.\-_]{2,256}@[a-zA-Z][a-zA-Z0-9.\-_]{1,63}$/;
const UTR_PATTERN = /^[A-Z0-9]{8,40}$/;

/**
 * Shop payment identifier from vendor registration / profile.
 * Accepts UPI VPA (name@bank) or UTR-style transaction refs.
 */
function normalizeShopPaymentId(value) {
  const trimmed = String(value || '').trim();
  if (!trimmed) return '';
  if (trimmed.includes('@')) return trimmed.toLowerCase();
  return trimmed.toUpperCase();
}

function isValidShopPaymentId(value) {
  const normalized = normalizeShopPaymentId(value);
  if (!normalized) return false;
  if (normalized.includes('@')) return VPA_PATTERN.test(normalized);
  return UTR_PATTERN.test(normalized);
}

function assertValidShopPaymentId(value) {
  const normalized = normalizeShopPaymentId(value);
  if (!normalized) {
    throw new AppError('UPI ID / UTR is required', 400);
  }
  if (!isValidShopPaymentId(normalized)) {
    throw new AppError(
      'Enter a valid UPI ID (e.g. shopname@oksbi) or UTR (8–40 letters/numbers)',
      400
    );
  }
  return normalized;
}

module.exports = {
  normalizeShopPaymentId,
  isValidShopPaymentId,
  assertValidShopPaymentId,
  VPA_PATTERN,
  UTR_PATTERN,
};
