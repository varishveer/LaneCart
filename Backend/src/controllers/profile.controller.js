const { z } = require('zod');
const Vendor = require('../models/Vendor');
const AppError = require('../utils/AppError');
const env = require('../config/env');
const { categories, markets, subscriptionPlans, billingModes } = require('../utils/vendorConstants');
const { shopPhotoPublicUrl, paymentQrPublicUrl } = require('../utils/publicUrl');
const {
  buildProfilePayload,
  buildAdminProfileResponse,
  applyProfileUpdates,
  getMonthlySalesBreakdown,
  resetVendorPassword,
  updateVendorStatus,
} = require('../services/profile.service');
const {
  updateVendorBillingModeForAdmin: updateVendorBillingModeService,
  activateVendorSubscriptionForAdmin,
  deactivateVendorSubscriptionForAdmin,
} = require('../services/billing.service');

const updateProfileSchema = z.object({
  shopName: z.string().trim().min(2).max(80).optional(),
  shopTagline: z.string().trim().min(2).max(160).optional(),
  ownerName: z.string().trim().min(2).max(80).optional(),
  mobile: z
    .string()
    .trim()
    .regex(/^\d{10}$/, 'Mobile must be a valid 10-digit number')
    .optional(),
  category: z.string().trim().min(1).max(80).optional(),
  market: z.string().trim().min(1).max(80).optional(),
  location: z.string().trim().max(200).optional(),
  description: z.string().trim().max(1000).optional(),
  paymentUtrId: z.union([
    z.literal(''),
    z
      .string()
      .trim()
      .min(1)
      .max(80)
      .refine(
        (value) => {
          const { isValidShopPaymentId } = require('../utils/shopPaymentId');
          return isValidShopPaymentId(value);
        },
        {
          message:
            'Enter a valid UPI ID (e.g. shopname@oksbi) or UTR (8–40 letters/numbers)',
        }
      ),
  ]).optional(),
});

const subscriptionSchema = z.object({
  subscriptionPlan: z.enum(subscriptionPlans),
});

const adminSubscriptionSchema = z.object({
  subscriptionPlan: z.enum(subscriptionPlans),
  activate: z.boolean().optional().default(true),
});

const changePasswordSchema = z.object({
  currentPassword: z.string().min(6, 'Current password is required'),
  newPassword: z.string().min(6, 'New password must be at least 6 characters'),
});

const adminResetPasswordSchema = z.object({
  newPassword: z.string().min(6, 'New password must be at least 6 characters'),
});

const adminStatusSchema = z.object({
  status: z.enum(['active', 'suspended']),
});

const billingModeSchema = z.object({
  billingMode: z.enum(billingModes),
});

const revealPasswordSchema = z.object({
  code: z.string().trim().min(1, 'Reveal code is required'),
});

const mongoose = require('mongoose');

async function getVendorOrThrow(id) {
  let vendor = null;
  if (mongoose.Types.ObjectId.isValid(id)) {
    vendor = await Vendor.findById(id).select('+loginPassword');
  }
  if (!vendor) {
    vendor = await Vendor.findOne({
      $or: [
        { shopId: String(id).toUpperCase() },
        { mobile: String(id) },
      ],
    }).select('+loginPassword');
  }
  if (!vendor) throw new AppError('Vendor not found', 404);
  return vendor;
}

async function getProfile(req, res, next) {
  try {
    const data = await buildProfilePayload(req.vendor);
    res.json({ success: true, data });
  } catch (error) {
    next(error);
  }
}

async function getProfileSales(req, res, next) {
  try {
    const monthlySales = await getMonthlySalesBreakdown(req.vendor._id, {
      limit: 24,
    });
    const stats = await buildProfilePayload(req.vendor);

    res.json({
      success: true,
      data: {
        monthlySales,
        stats: stats.stats,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function updateProfile(req, res, next) {
  try {
    const parsed = updateProfileSchema.safeParse(req.body);
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Invalid profile data',
        400
      );
    }

    await applyProfileUpdates(req.vendor, parsed.data);
    const data = await buildProfilePayload(req.vendor);

    res.json({
      success: true,
      message: 'Profile updated successfully',
      data,
    });
  } catch (error) {
    next(error);
  }
}

async function updateSubscription(req, res, next) {
  try {
    next(
      new AppError(
        'Subscription changes require payment and admin approval. Use subscription request flow.',
        400
      )
    );
  } catch (error) {
    next(error);
  }
}

async function changePassword(req, res, next) {
  try {
    const parsed = changePasswordSchema.safeParse(req.body);
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Invalid password data',
        400
      );
    }

    const vendor = await Vendor.findById(req.vendor._id).select('+loginPassword');
    if (!vendor) throw new AppError('Vendor not found', 404);

    const isMatch = await vendor.comparePassword(parsed.data.currentPassword);
    if (!isMatch) {
      throw new AppError('Current password is incorrect', 400);
    }

    if (parsed.data.currentPassword === parsed.data.newPassword) {
      throw new AppError('New password must be different from current password', 400);
    }

    await resetVendorPassword(vendor, parsed.data.newPassword);

    res.json({
      success: true,
      message: 'Password changed successfully',
    });
  } catch (error) {
    next(error);
  }
}

async function updateProfilePhoto(req, res, next) {
  try {
    const vendor = req.vendor;

    if (req.method === 'DELETE') {
      vendor.shopPhotoUrl = null;
      await vendor.save();
    } else if (req.file) {
      vendor.shopPhotoUrl = shopPhotoPublicUrl(req, req.file.filename);
      await vendor.save();
    } else {
      throw new AppError('Shop photo file is required', 400);
    }

    const data = await buildProfilePayload(vendor);
    res.json({
      success: true,
      message:
        req.method === 'DELETE' || !req.file
          ? 'Profile photo removed'
          : 'Profile photo updated successfully',
      data,
    });
  } catch (error) {
    next(error);
  }
}

async function updateProfilePaymentQr(req, res, next) {
  try {
    const vendor = req.vendor;

    if (req.method === 'DELETE') {
      vendor.paymentQrUrl = null;
      await vendor.save();
    } else if (req.file) {
      vendor.paymentQrUrl = paymentQrPublicUrl(req, req.file.filename);
      await vendor.save();
    } else {
      throw new AppError('Payment QR image is required', 400);
    }

    const data = await buildProfilePayload(vendor);
    res.json({
      success: true,
      message:
        req.method === 'DELETE' || !req.file
          ? 'Payment QR removed'
          : 'Payment QR updated successfully',
      data,
    });
  } catch (error) {
    next(error);
  }
}

async function getVendorProfileForAdmin(req, res, next) {
  try {
    const vendor = await getVendorOrThrow(req.params.id);

    const data = await buildAdminProfileResponse(vendor);
    res.json({ success: true, data });
  } catch (error) {
    next(error);
  }
}

async function revealVendorPasswordForAdmin(req, res, next) {
  try {
    const parsed = revealPasswordSchema.safeParse(req.body || {});
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Reveal code is required',
        400
      );
    }

    if (parsed.data.code !== env.adminPasswordRevealCode) {
      throw new AppError('Incorrect reveal code', 403);
    }

    const vendor = await getVendorOrThrow(req.params.id);

    const data = await buildAdminProfileResponse(vendor, { revealPassword: true });
    res.json({
      success: true,
      message: 'Password revealed',
      data,
    });
  } catch (error) {
    next(error);
  }
}

async function updateVendorProfileForAdmin(req, res, next) {
  try {
    const parsed = updateProfileSchema.safeParse(req.body);
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Invalid profile data',
        400
      );
    }

    const vendor = await getVendorOrThrow(req.params.id);
    await applyProfileUpdates(vendor, parsed.data);
    const data = await buildAdminProfileResponse(vendor);

    res.json({
      success: true,
      message: 'Vendor profile updated',
      data,
    });
  } catch (error) {
    next(error);
  }
}

async function updateVendorSubscriptionForAdmin(req, res, next) {
  try {
    const parsed = adminSubscriptionSchema.safeParse(req.body);
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Invalid subscription data',
        400
      );
    }

    const vendor = await getVendorOrThrow(req.params.id);
    const shouldActivate = parsed.data.activate !== false;

    if (shouldActivate) {
      await activateVendorSubscriptionForAdmin(
        vendor,
        parsed.data.subscriptionPlan
      );
    } else {
      await deactivateVendorSubscriptionForAdmin(vendor);
    }

    const data = await buildAdminProfileResponse(vendor);

    res.json({
      success: true,
      message: shouldActivate
        ? 'Subscription plan activated for this vendor (10-unit unlock bypassed)'
        : 'Subscription deactivated — vendor is offline until re-activated',
      data,
    });
  } catch (error) {
    next(error);
  }
}

async function adminResetVendorPassword(req, res, next) {
  try {
    const parsed = adminResetPasswordSchema.safeParse(req.body);
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Invalid password data',
        400
      );
    }

    const vendor = await Vendor.findById(req.params.id).select('+loginPassword');
    if (!vendor) throw new AppError('Vendor not found', 404);

    await resetVendorPassword(vendor, parsed.data.newPassword);
    const data = await buildAdminProfileResponse(vendor);

    res.json({
      success: true,
      message: 'Vendor password reset successfully',
      data,
    });
  } catch (error) {
    next(error);
  }
}

async function updateVendorStatusForAdmin(req, res, next) {
  try {
    const parsed = adminStatusSchema.safeParse(req.body);
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Invalid status data',
        400
      );
    }

    const vendor = await getVendorOrThrow(req.params.id);
    await updateVendorStatus(vendor, parsed.data.status);
    const data = await buildAdminProfileResponse(vendor);

    res.json({
      success: true,
      message:
        parsed.data.status === 'suspended'
          ? 'Vendor suspended'
          : 'Vendor reactivated',
      data,
    });
  } catch (error) {
    next(error);
  }
}

async function updateVendorBillingModeForAdmin(req, res, next) {
  try {
    const parsed = billingModeSchema.safeParse(req.body);
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Invalid billing mode',
        400
      );
    }

    const vendor = await getVendorOrThrow(req.params.id);
    await updateVendorBillingModeService(vendor, parsed.data.billingMode);
    const data = await buildAdminProfileResponse(vendor);

    const subscriptionActive = data.billing?.subscriptionActive === true;
    const bypassed = data.billing?.subscriptionUnlockBypassed === true;
    res.json({
      success: true,
      message:
        parsed.data.billingMode === 'subscription'
          ? subscriptionActive
            ? 'Subscription mode enabled — vendor remains online with current plan'
            : bypassed
              ? 'Subscription mode enabled (unlock bypassed) — activate a plan on this profile or approve UTR'
              : 'Subscription mode enabled — activate a plan on this profile or approve vendor payment'
          : 'Free plan enabled — subscription unlocks automatically after 10 product units sold',
      data,
    });
  } catch (error) {
    next(error);
  }
}

async function updateVendorPhotoForAdmin(req, res, next) {
  try {
    const vendor = await getVendorOrThrow(req.params.id);

    if (req.method === 'DELETE') {
      vendor.shopPhotoUrl = null;
      await vendor.save();
    } else if (req.file) {
      vendor.shopPhotoUrl = shopPhotoPublicUrl(req, req.file.filename);
      await vendor.save();
    } else {
      throw new AppError('Shop photo file is required', 400);
    }

    const data = await buildAdminProfileResponse(vendor);
    res.json({
      success: true,
      message:
        req.method === 'DELETE' || !req.file
          ? 'Vendor profile photo removed'
          : 'Vendor profile photo updated',
      data,
    });
  } catch (error) {
    next(error);
  }
}

async function updateVendorPaymentQrForAdmin(req, res, next) {
  try {
    const vendor = await getVendorOrThrow(req.params.id);

    if (req.method === 'DELETE') {
      vendor.paymentQrUrl = null;
      await vendor.save();
    } else if (req.file) {
      vendor.paymentQrUrl = paymentQrPublicUrl(req, req.file.filename);
      await vendor.save();
    } else {
      throw new AppError('Payment QR image is required', 400);
    }

    const data = await buildAdminProfileResponse(vendor);
    res.json({
      success: true,
      message:
        req.method === 'DELETE' || !req.file
          ? 'Payment QR removed'
          : 'Payment QR uploaded',
      data,
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getProfile,
  getProfileSales,
  updateProfile,
  updateSubscription,
  changePassword,
  updateProfilePhoto,
  updateProfilePaymentQr,
  getVendorProfileForAdmin,
  revealVendorPasswordForAdmin,
  updateVendorProfileForAdmin,
  updateVendorSubscriptionForAdmin,
  updateVendorBillingModeForAdmin,
  adminResetVendorPassword,
  updateVendorStatusForAdmin,
  updateVendorPhotoForAdmin,
  updateVendorPaymentQrForAdmin,
  categories,
  markets,
  subscriptionPlans,
};
