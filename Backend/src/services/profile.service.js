const mongoose = require('mongoose');
const Vendor = require('../models/Vendor');
const Order = require('../models/Order');
const AppError = require('../utils/AppError');
const {
  encryptLoginPassword,
  decryptLoginPassword,
} = require('../utils/passwordVault');
const { getVendorStats } = require('./home.service');
const {
  getPendingRequestForVendor,
  formatRequestPublic,
} = require('./subscription.service');
const {
  buildBillingState,
  syncSubscriptionStatus,
  syncVendorSalesCounts,
} = require('./billing.service');
const { buildCatalogCompliance } = require('./catalog.service');

const MONTH_NAMES = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

function buildShopProfile(vendor, { catalogCompliance } = {}) {
  return {
    id: vendor._id.toString(),
    shopId: vendor.shopId,
    shopName: vendor.shopName,
    shopTagline:
      vendor.shopTagline || "Lucknow's authentic heritage craftsmanship",
    ownerName: vendor.ownerName,
    mobile: vendor.mobile,
    category: vendor.category,
    market: vendor.market,
    location: vendor.location || '',
    description: vendor.description || '',
    shopPhotoUrl: vendor.shopPhotoUrl,
    paymentQrUrl: vendor.paymentQrUrl || null,
    paymentUtrId: vendor.paymentUtrId || null,
    subscriptionPlan: vendor.subscriptionPlan || 'basic',
    status: vendor.status,
    rejectionReason: vendor.rejectionReason || null,
    approvedAt: vendor.approvedAt || null,
    createdAt: vendor.createdAt,
    updatedAt: vendor.updatedAt,
    billing: buildBillingState(vendor, { catalogCompliance }),
  };
}

async function ensureUniqueMobile(mobile, vendorId) {
  const exists = await Vendor.findOne({
    mobile,
    _id: { $ne: vendorId },
  });
  if (exists) {
    throw new AppError('This mobile number is already registered', 409);
  }
}

async function applyProfileUpdates(vendor, data) {
  if (data.mobile !== undefined && data.mobile !== vendor.mobile) {
    await ensureUniqueMobile(data.mobile, vendor._id);
    vendor.mobile = data.mobile;
  }

  if (data.shopName !== undefined) vendor.shopName = data.shopName;
  if (data.shopTagline !== undefined) vendor.shopTagline = data.shopTagline;
  if (data.ownerName !== undefined) vendor.ownerName = data.ownerName;
  if (data.category !== undefined) vendor.category = data.category;
  if (data.market !== undefined) vendor.market = data.market;
  if (data.location !== undefined) vendor.location = data.location;
  if (data.description !== undefined) vendor.description = data.description;
  if (data.subscriptionPlan !== undefined) {
    vendor.subscriptionPlan = data.subscriptionPlan;
  }
  if (data.shopPhotoUrl !== undefined) vendor.shopPhotoUrl = data.shopPhotoUrl;
  if (data.paymentQrUrl !== undefined) vendor.paymentQrUrl = data.paymentQrUrl;
  if (data.paymentUtrId !== undefined) {
    const trimmed =
      data.paymentUtrId == null ? '' : String(data.paymentUtrId).trim();
    if (trimmed.length === 0) {
      vendor.paymentUtrId = null;
    } else {
      const { assertValidShopPaymentId } = require('../utils/shopPaymentId');
      vendor.paymentUtrId = assertValidShopPaymentId(trimmed);
    }
  }

  await vendor.save();
  return vendor;
}

async function buildProfilePayload(vendor) {
  await syncSubscriptionStatus(vendor);
  await syncVendorSalesCounts(vendor);

  const [stats, pendingRequest, catalogCompliance] = await Promise.all([
    getVendorStats(vendor._id),
    getPendingRequestForVendor(vendor._id),
    buildCatalogCompliance(vendor),
  ]);

  return {
    profile: buildShopProfile(vendor, { catalogCompliance }),
    stats,
    billing: buildBillingState(vendor, { catalogCompliance }),
    subscriptionRequest: pendingRequest
      ? await formatRequestPublic(pendingRequest, vendor)
      : null,
  };
}

function buildAdminProfilePayload(vendor, { revealPassword = false, catalogCompliance } = {}) {
  let revealedPassword = null;
  if (revealPassword && vendor.loginPassword) {
    try {
      revealedPassword = decryptLoginPassword(vendor.loginPassword);
    } catch (_) {
      revealedPassword = null;
    }
  }

  return {
    ...buildShopProfile(vendor, { catalogCompliance }),
    loginPassword: revealedPassword,
    passwordAvailable: Boolean(vendor.loginPassword),
  };
}

async function buildAdminProfileResponse(
  vendor,
  { revealPassword = false } = {}
) {
  await syncSubscriptionStatus(vendor);
  await syncVendorSalesCounts(vendor);

  const [stats, monthlySales, catalogCompliance] = await Promise.all([
    getVendorStats(vendor._id),
    getMonthlySalesBreakdown(vendor._id, { limit: 12 }),
    buildCatalogCompliance(vendor),
  ]);

  return {
    profile: buildAdminProfilePayload(vendor, { revealPassword, catalogCompliance }),
    stats,
    monthlySales,
    billing: buildBillingState(vendor, { catalogCompliance }),
  };
}

function toValidObjectId(vendorId) {
  if (!vendorId) return null;
  const str = typeof vendorId === 'object' && vendorId._id ? String(vendorId._id) : String(vendorId);
  if (mongoose.Types.ObjectId.isValid(str)) {
    return new mongoose.Types.ObjectId(str);
  }
  return null;
}

async function getMonthlySalesBreakdown(vendorId, { limit = 12 } = {}) {
  const vendorObjectId = toValidObjectId(vendorId);
  if (!vendorObjectId) return [];

  const rows = await Order.aggregate([
    {
      $match: {
        vendorId: vendorObjectId,
        status: { $in: ['delivered', 'completed'] },
      },
    },
    {
      $group: {
        _id: {
          year: { $year: '$createdAt' },
          month: { $month: '$createdAt' },
        },
        amount: { $sum: '$totalAmount' },
        orderCount: { $sum: 1 },
      },
    },
    { $sort: { '_id.year': -1, '_id.month': -1 } },
    { $limit: limit },
  ]);

  return rows.map((row) => ({
    year: row._id.year,
    month: row._id.month,
    monthLabel: `${MONTH_NAMES[row._id.month - 1]} ${row._id.year}`,
    amount: Math.round(row.amount || 0),
    orderCount: row.orderCount || 0,
  }));
}

async function resetVendorPassword(vendor, newPassword) {
  vendor.passwordHash = await Vendor.hashPassword(newPassword);
  vendor.loginPassword = encryptLoginPassword(newPassword);
  await vendor.save();
}

async function updateVendorStatus(vendor, status) {
  if (status === 'active' && !['active', 'suspended'].includes(vendor.status)) {
    throw new AppError('Only suspended vendors can be reactivated', 400);
  }
  if (status === 'suspended' && vendor.status !== 'active') {
    throw new AppError('Only active vendors can be suspended', 400);
  }

  vendor.status = status;
  await vendor.save();
  return vendor;
}

module.exports = {
  buildShopProfile,
  buildProfilePayload,
  buildAdminProfilePayload,
  buildAdminProfileResponse,
  applyProfileUpdates,
  ensureUniqueMobile,
  getMonthlySalesBreakdown,
  resetVendorPassword,
  updateVendorStatus,
};
