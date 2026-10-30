const categories = [
  'Chikan & Embroidery',
  'Artificial Jewelry & Accessories',
  'Decorative Items',
  'Toys & Gift Shop',
  "Women's Clothing",
];

const markets = ['Aminabad'];

const billingModes = ['free', 'subscription'];

const subscriptionUnlockUnitsCount = 10;

/** @deprecated Use subscriptionUnlockUnitsCount — unlock is based on product quantity sold */
const subscriptionUnlockOrderCount = subscriptionUnlockUnitsCount;

const subscriptionPlans = ['basic', 'standard', 'gold'];

const subscriptionPlanPrices = {
  basic: 149,
  standard: 249,
  gold: 349,
};

const subscriptionPlanLabels = {
  basic: 'Basic',
  standard: 'Standard',
  gold: 'Gold',
};

const subscriptionPlanLimits = {
  basic: {
    maxProductsTotal: 25,
    maxCategories: null,
    maxProductsPerCategory: null,
  },
  standard: {
    maxProductsTotal: null,
    maxCategories: 7,
    maxProductsPerCategory: 30,
  },
  gold: {
    maxProductsTotal: null,
    maxCategories: 15,
    maxProductsPerCategory: 45,
  },
};

const vendorStatuses = ['pending', 'active', 'rejected', 'suspended'];

module.exports = {
  categories,
  markets,
  billingModes,
  subscriptionUnlockUnitsCount,
  subscriptionUnlockOrderCount,
  subscriptionPlans,
  subscriptionPlanPrices,
  subscriptionPlanLabels,
  subscriptionPlanLimits,
  vendorStatuses,
};
