const AppError = require('./AppError');

/** Strip non-digits. */
function digitsOnly(value) {
  return String(value || '').replace(/\D/g, '');
}

/**
 * Normalize to 10-digit Indian mobile when possible.
 * Accepts optional leading 91 / 0.
 */
function normalizeIndianMobile(value) {
  let digits = digitsOnly(value);
  if (digits.length === 12 && digits.startsWith('91')) {
    digits = digits.slice(2);
  } else if (digits.length === 11 && digits.startsWith('0')) {
    digits = digits.slice(1);
  }
  return digits;
}

function isValidIndianMobile(value) {
  return /^[6-9]\d{9}$/.test(normalizeIndianMobile(value));
}

/** Returns normalized mobile or throws AppError. Empty allowed only if optional. */
function requireIndianMobile(value, { optional = false } = {}) {
  const raw = String(value || '').trim();
  if (!raw) {
    if (optional) return '';
    throw new AppError('Mobile number is required', 400);
  }
  const mobile = normalizeIndianMobile(raw);
  if (!/^[6-9]\d{9}$/.test(mobile)) {
    throw new AppError(
      'Enter a valid 10-digit Indian mobile number (starts with 6–9)',
      400
    );
  }
  return mobile;
}

module.exports = {
  digitsOnly,
  normalizeIndianMobile,
  isValidIndianMobile,
  requireIndianMobile,
};
