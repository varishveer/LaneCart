const subscriptionUnlockUnitsCount = 10;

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

module.exports = {
  subscriptionUnlockUnitsCount,
  subscriptionPlanLabels,
  subscriptionPlanLimits,
};
