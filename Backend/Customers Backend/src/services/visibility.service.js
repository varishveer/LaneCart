const Product = require('../models/Product');
const ProductCategory = require('../models/ProductCategory');
const {
  subscriptionUnlockUnitsCount,
  subscriptionPlanLabels,
  subscriptionPlanLimits,
} = require('../utils/vendorConstants');

function getEffectiveBillingMode(vendor) {
  return vendor.billingMode || 'free';
}

function hasSubscriptionExpired(vendor, now = new Date()) {
  if (!vendor.subscriptionExpiresAt) return false;
  const pastExpiry =
    new Date(vendor.subscriptionExpiresAt).getTime() <= now.getTime();
  if (!pastExpiry) return false;
  return vendor.subscriptionActive === true || !!vendor.subscriptionActivatedAt;
}

function getEffectiveSubscriptionActive(vendor, now = new Date()) {
  return vendor.subscriptionActive === true && !hasSubscriptionExpired(vendor, now);
}

async function syncSubscriptionStatus(vendor, now = new Date()) {
  if (!hasSubscriptionExpired(vendor, now)) {
    return vendor;
  }
  vendor.subscriptionActive = false;
  await vendor.save();
  return vendor;
}

function isSubscriptionUnlocked(vendor) {
  if (vendor.subscriptionUnlockBypassed === true) return true;
  return (vendor.unitsSold || 0) >= subscriptionUnlockUnitsCount;
}

function getEffectivePlanForLimits(vendor) {
  if (getEffectiveBillingMode(vendor) === 'free') {
    return 'basic';
  }
  if (!getEffectiveSubscriptionActive(vendor)) {
    return 'basic';
  }
  return vendor.subscriptionPlan || 'basic';
}

async function getCatalogUsage(vendorId) {
  const [totalProducts, totalCategories, productsByCategoryRows] =
    await Promise.all([
      Product.countDocuments({ vendorId, isActive: true }),
      ProductCategory.countDocuments({ vendorId, isActive: true }),
      Product.aggregate([
        { $match: { vendorId, isActive: true } },
        { $group: { _id: '$categoryName', count: { $sum: 1 } } },
      ]),
    ]);

  return {
    totalProducts,
    totalCategories,
    productsByCategory: Object.fromEntries(
      productsByCategoryRows.map((row) => [row._id, row.count])
    ),
  };
}

async function buildCatalogCompliance(vendor) {
  const plan = getEffectivePlanForLimits(vendor);
  const limits = subscriptionPlanLimits[plan] || subscriptionPlanLimits.standard;
  const planLabel = subscriptionPlanLabels[plan] || plan;
  const usage = await getCatalogUsage(vendor._id);
  const issues = [];

  if (
    limits.maxProductsTotal !== null &&
    usage.totalProducts > limits.maxProductsTotal
  ) {
    issues.push({
      type: 'productsTotal',
      current: usage.totalProducts,
      allowed: limits.maxProductsTotal,
      excess: usage.totalProducts - limits.maxProductsTotal,
    });
  }

  if (
    limits.maxCategories !== null &&
    usage.totalCategories > limits.maxCategories
  ) {
    issues.push({
      type: 'categories',
      current: usage.totalCategories,
      allowed: limits.maxCategories,
      excess: usage.totalCategories - limits.maxCategories,
    });
  }

  if (limits.maxProductsPerCategory !== null) {
    for (const [categoryName, count] of Object.entries(usage.productsByCategory)) {
      if (count > limits.maxProductsPerCategory) {
        issues.push({
          type: 'productsPerCategory',
          categoryName,
          current: count,
          allowed: limits.maxProductsPerCategory,
          excess: count - limits.maxProductsPerCategory,
        });
      }
    }
  }

  return {
    plan,
    planLabel,
    usage,
    limits,
    issues,
    isCompliant: issues.length === 0,
  };
}

function resolveVendorOnlineStatus(vendor, catalogCompliance) {
  const billingMode = getEffectiveBillingMode(vendor);
  const catalogCompliant = catalogCompliance?.isCompliant !== false;

  if (!catalogCompliant) {
    return { isOnline: false, isCustomerVisible: false };
  }

  if (billingMode === 'free') {
    if (isSubscriptionUnlocked(vendor) && !vendor.billingModeForcedFree) {
      return { isOnline: false, isCustomerVisible: false };
    }
    return { isOnline: true, isCustomerVisible: true };
  }

  const subscriptionActive = getEffectiveSubscriptionActive(vendor);
  return {
    isOnline: subscriptionActive,
    isCustomerVisible: subscriptionActive,
  };
}

async function isVendorVisibleToCustomersAsync(vendor) {
  await syncSubscriptionStatus(vendor);
  const catalogCompliance = await buildCatalogCompliance(vendor);
  return resolveVendorOnlineStatus(vendor, catalogCompliance).isCustomerVisible;
}

module.exports = {
  syncSubscriptionStatus,
  isVendorVisibleToCustomersAsync,
  buildCatalogCompliance,
  resolveVendorOnlineStatus,
};
