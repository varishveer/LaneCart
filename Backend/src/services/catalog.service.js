const ProductCategory = require('../models/ProductCategory');
const Product = require('../models/Product');
const AppError = require('../utils/AppError');
const {
  subscriptionPlanLabels,
  subscriptionPlanLimits,
} = require('../utils/vendorConstants');
const { getEffectivePlanForLimits, assertVendorAccountActive } = require('./billing.service');

function getSubscriptionPlanLimit(plan = 'standard') {
  return subscriptionPlanLimits[plan] || subscriptionPlanLimits.standard;
}

function getSubscriptionPlanLabel(plan = 'standard') {
  return subscriptionPlanLabels[plan] || subscriptionPlanLabels.standard;
}

async function getCatalogUsage(vendorId) {
  const [totalProducts, totalCategories, productsByCategoryRows] = await Promise.all([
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

function buildCatalogLimits(vendorOrPlan = 'standard') {
  const plan =
    typeof vendorOrPlan === 'object'
      ? getEffectivePlanForLimits(vendorOrPlan)
      : vendorOrPlan || 'standard';
  const limits = getSubscriptionPlanLimit(plan);
  const billingMode =
    typeof vendorOrPlan === 'object'
      ? vendorOrPlan.billingMode || 'free'
      : null;

  return {
    plan,
    planLabel:
      billingMode === 'free'
        ? 'Free Plan'
        : getSubscriptionPlanLabel(plan),
    maxProductsTotal: limits.maxProductsTotal,
    maxCategories: limits.maxCategories,
    maxProductsPerCategory: limits.maxProductsPerCategory,
  };
}

function buildComplianceMessage(planLabel, issues) {
  const parts = issues.map((issue) => {
    if (issue.type === 'productsTotal') {
      return `remove ${issue.excess} product(s) — you have ${issue.current}, limit is ${issue.allowed}`;
    }
    if (issue.type === 'categories') {
      return `remove ${issue.excess} categor${issue.excess === 1 ? 'y' : 'ies'} — you have ${issue.current}, limit is ${issue.allowed}`;
    }
    if (issue.type === 'productsPerCategory') {
      return `remove ${issue.excess} product(s) from "${issue.categoryName}" — you have ${issue.current}, limit is ${issue.allowed} per category`;
    }
    return null;
  }).filter(Boolean);

  return `Your catalog exceeds ${planLabel} plan limits. Please ${parts.join('; ')}.`;
}

async function buildCatalogCompliance(vendor) {
  const plan = getEffectivePlanForLimits(vendor);
  const limits = getSubscriptionPlanLimit(plan);
  const planLabel = getSubscriptionPlanLabel(plan);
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

  const isCompliant = issues.length === 0;

  return {
    isCompliant,
    plan,
    planLabel,
    usage: {
      totalProducts: usage.totalProducts,
      totalCategories: usage.totalCategories,
      productsByCategory: usage.productsByCategory,
    },
    limits: {
      maxProductsTotal: limits.maxProductsTotal,
      maxCategories: limits.maxCategories,
      maxProductsPerCategory: limits.maxProductsPerCategory,
    },
    issues,
    message: isCompliant
      ? null
      : buildComplianceMessage(planLabel, issues),
  };
}

async function assertCatalogCompliant(vendor) {
  const compliance = await buildCatalogCompliance(vendor);
  if (!compliance.isCompliant) {
    throw new AppError(compliance.message, 403);
  }
  return compliance;
}

async function assertProductCreateWithinPlanLimits(vendor, categoryName) {
  await assertCatalogCompliant(vendor);
  const plan = getEffectivePlanForLimits(vendor);
  const limits = getSubscriptionPlanLimit(plan);
  const usage = await getCatalogUsage(vendor._id);

  if (
    limits.maxProductsTotal !== null &&
    usage.totalProducts >= limits.maxProductsTotal
  ) {
    throw new AppError(
      `${getSubscriptionPlanLabel(
        plan
      )} plan allows only ${limits.maxProductsTotal} total products. Upgrade to add more.`,
      400
    );
  }

  if (limits.maxProductsPerCategory !== null) {
    const usedInCategory = usage.productsByCategory[categoryName] || 0;
    if (usedInCategory >= limits.maxProductsPerCategory) {
      throw new AppError(
        `${getSubscriptionPlanLabel(
          plan
        )} plan allows only ${limits.maxProductsPerCategory} products in one category.`,
        400
      );
    }
  }
}

async function assertCanCreateProduct(vendor, categoryName) {
  assertVendorAccountActive(vendor);
  await assertProductCreateWithinPlanLimits(vendor, categoryName);
}

async function assertCanCreateProductForAdmin(vendor, categoryName) {
  await assertProductCreateWithinPlanLimits(vendor, categoryName);
}

async function assertCanCreateCategory(
  vendor,
  { requireActiveAccount = true } = {}
) {
  if (requireActiveAccount) {
    assertVendorAccountActive(vendor);
  }
  await assertCatalogCompliant(vendor);

  const plan = getEffectivePlanForLimits(vendor);
  const limits = getSubscriptionPlanLimit(plan);
  if (limits.maxCategories === null) return;

  const usage = await getCatalogUsage(vendor._id);
  if (usage.totalCategories >= limits.maxCategories) {
    throw new AppError(
      `${getSubscriptionPlanLabel(
        plan
      )} plan allows only ${limits.maxCategories} categories.`,
      400
    );
  }
}

async function assertCanCreateCategoryForAdmin(vendor) {
  return assertCanCreateCategory(vendor, { requireActiveAccount: false });
}

async function assertCanMoveProductToCategory(vendor, product, nextCategoryName) {
  if (product.categoryName === nextCategoryName) return;

  const plan = getEffectivePlanForLimits(vendor);
  const limits = getSubscriptionPlanLimit(plan);
  if (limits.maxProductsPerCategory === null) return;

  const existingCount = await Product.countDocuments({
    vendorId: vendor._id,
    categoryName: nextCategoryName,
    isActive: true,
  });

  if (existingCount >= limits.maxProductsPerCategory) {
    throw new AppError(
      `${getSubscriptionPlanLabel(
        plan
      )} plan allows only ${limits.maxProductsPerCategory} products in one category.`,
      400
    );
  }
}

async function ensureCategory(vendor, name) {
  const vendorId = vendor._id || vendor;
  const trimmed = name.trim();
  if (!trimmed) {
    throw Object.assign(new Error('Category name is required'), {
      statusCode: 400,
      isOperational: true,
    });
  }
  if (trimmed.toLowerCase() === 'all products') {
    throw Object.assign(new Error('This category name is reserved'), {
      statusCode: 400,
      isOperational: true,
    });
  }

  let category = await ProductCategory.findOne({
    vendorId,
    name: new RegExp(`^${trimmed.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}$`, 'i'),
  });

  if (!category) {
    await assertCanCreateCategory(vendor);
    const count = await ProductCategory.countDocuments({ vendorId });
    category = await ProductCategory.create({
      vendorId,
      name: trimmed,
      sortOrder: count,
    });
  }

  return category;
}

async function getVendorCatalogCounts(vendorIds) {
  const ids = vendorIds.map((id) => id);
  const [productCounts, categoryCounts] = await Promise.all([
    Product.aggregate([
      { $match: { vendorId: { $in: ids }, isActive: true } },
      { $group: { _id: '$vendorId', count: { $sum: 1 } } },
    ]),
    ProductCategory.aggregate([
      { $match: { vendorId: { $in: ids }, isActive: true } },
      { $group: { _id: '$vendorId', count: { $sum: 1 } } },
    ]),
  ]);

  const productsByVendor = Object.fromEntries(
    productCounts.map((row) => [String(row._id), row.count])
  );
  const categoriesByVendor = Object.fromEntries(
    categoryCounts.map((row) => [String(row._id), row.count])
  );

  return { productsByVendor, categoriesByVendor };
}

module.exports = {
  assertCanCreateProduct,
  assertCanCreateProductForAdmin,
  assertCanCreateCategory,
  assertCanCreateCategoryForAdmin,
  assertProductCreateWithinPlanLimits,
  assertCanMoveProductToCategory,
  assertCatalogCompliant,
  buildCatalogCompliance,
  buildCatalogLimits,
  ensureCategory,
  getCatalogUsage,
  getSubscriptionPlanLimit,
  getVendorCatalogCounts,
};
