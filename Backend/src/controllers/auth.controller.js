const { z } = require('zod');
const Vendor = require('../models/Vendor');
const AppError = require('../utils/AppError');
const { signVendorToken } = require('../utils/vendorAuth');
const {
  buildBillingStateAsync,
  syncSubscriptionStatus,
  syncVendorSalesCounts,
} = require('../services/billing.service');

const loginSchema = z.object({
  identifier: z
    .string({ required_error: 'Phone number is required' })
    .trim()
    .min(3, 'Phone number is required'),
  password: z
    .string({ required_error: 'Password is required' })
    .min(6, 'Password must be at least 6 characters'),
});

/** Accept 10-digit mobile, +91…, 0…, or shopId (LOC-xxxxxx). */
function resolveVendorQuery(rawIdentifier) {
  const trimmed = String(rawIdentifier || '').trim();
  if (!trimmed) return null;

  if (/^LOC-/i.test(trimmed)) {
    return { shopId: trimmed.toUpperCase() };
  }

  const digits = trimmed.replace(/\D/g, '');
  let mobile = digits;
  if (digits.length === 12 && digits.startsWith('91')) {
    mobile = digits.slice(2);
  } else if (digits.length === 11 && digits.startsWith('0')) {
    mobile = digits.slice(1);
  }

  if (/^\d{10}$/.test(mobile)) {
    return { mobile };
  }

  return { shopId: trimmed.toUpperCase() };
}

async function vendorPublicPayload(vendor) {
  await syncSubscriptionStatus(vendor);
  await syncVendorSalesCounts(vendor);
  const json = vendor.toPublicJSON();
  json.billing = await buildBillingStateAsync(vendor);
  return json;
}

async function vendorLogin(req, res, next) {
  try {
    const parsed = loginSchema.safeParse(req.body);
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Invalid login data',
        400
      );
    }

    const query = resolveVendorQuery(parsed.data.identifier);
    if (!query) {
      throw new AppError('Invalid phone number or password', 401);
    }

    // Do not trim password characters inside the string — only edges from paste.
    const password = parsed.data.password.trim();

    const vendor = await Vendor.findOne(query);
    if (!vendor) {
      throw new AppError('Invalid phone number or password', 401);
    }

    if (vendor.status === 'rejected') {
      throw new AppError(
        'Your registration was rejected. Contact support for help.',
        403
      );
    }
    if (vendor.status === 'suspended') {
      throw new AppError('Your account is suspended. Contact support.', 403);
    }
    if (!['pending', 'active'].includes(vendor.status)) {
      throw new AppError('Your account is not available', 403);
    }

    const isMatch = await vendor.comparePassword(password);
    if (!isMatch) {
      throw new AppError('Invalid phone number or password', 401);
    }

    const token = signVendorToken(vendor);

    res.json({
      success: true,
      message: 'Login successful',
      data: {
        token,
        vendor: await vendorPublicPayload(vendor),
      },
    });
  } catch (error) {
    next(error);
  }
}

async function vendorMe(req, res, next) {
  try {
    res.json({
      success: true,
      data: {
        vendor: await vendorPublicPayload(req.vendor),
      },
    });
  } catch (error) {
    next(error);
  }
}

module.exports = { vendorLogin, vendorMe };
