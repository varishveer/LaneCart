const Order = require('../models/Order');
const Vendor = require('../models/Vendor');
const AppError = require('../utils/AppError');
const { subscriptionUnlockUnitsCount } = require('../utils/vendorConstants');

const SUBSCRIPTION_DURATION_DAYS = 30;
/** India business calendar — expiry must not depend on server OS timezone. */
const IST_OFFSET_MS = 5.5 * 60 * 60 * 1000;

function getEffectiveBillingMode(vendor) {
  return vendor.billingMode || 'free';
}

/**
 * Activate day (IST) + 30 calendar days, same clock time in IST.
 * Example: 11 Jul 2026 → expires 10 Aug 2026.
 */
function getSubscriptionExpiryDate(fromDate = new Date()) {
  const ist = new Date(fromDate.getTime() + IST_OFFSET_MS);
  const expiryIstAsUtc = Date.UTC(
    ist.getUTCFullYear(),
    ist.getUTCMonth(),
    ist.getUTCDate() + SUBSCRIPTION_DURATION_DAYS,
    ist.getUTCHours(),
    ist.getUTCMinutes(),
    ist.getUTCSeconds(),
    ist.getUTCMilliseconds()
  );
  return new Date(expiryIstAsUtc - IST_OFFSET_MS);
}

function hasSubscriptionExpired(vendor, now = new Date()) {
  if (!vendor.subscriptionExpiresAt) return false;
  const pastExpiry =
    new Date(vendor.subscriptionExpiresAt).getTime() <= now.getTime();
  if (!pastExpiry) return false;
  // True both pre-sync (still marked active) and post-sync (active cleared).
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

function getEffectivePlanForLimits(vendor) {
  if (getEffectiveBillingMode(vendor) === 'free') {
    return 'basic';
  }
  if (!getEffectiveSubscriptionActive(vendor)) {
    return 'basic';
  }
  return vendor.subscriptionPlan || 'basic';
}

function assertVendorAccountActive(vendor) {
  if (getEffectiveBillingMode(vendor) !== 'subscription') {
    return;
  }
  if (!getEffectiveSubscriptionActive(vendor)) {
    throw new AppError(
      'Your subscription plan has expired and your account activity is temporarily disabled.',
      403
    );
  }
}

function getCatalogBlockedReason(catalogCompliance) {
  if (!catalogCompliance || catalogCompliance.isCompliant !== false) {
    return null;
  }
  return (
    catalogCompliance.message ||
    'Catalog exceeds plan limits. Remove extra products or categories to go online.'
  );
}

function isVendorVisibleToCustomers(vendor, catalogCompliance) {
  return resolveVendorOnlineStatus(vendor, catalogCompliance).isCustomerVisible;
}

async function isVendorVisibleToCustomersAsync(vendor) {
  const { buildCatalogCompliance } = require('./catalog.service');
  const catalogCompliance = await buildCatalogCompliance(vendor);
  return isVendorVisibleToCustomers(vendor, catalogCompliance);
}

function getOrdersBlockedReason(vendor, catalogCompliance) {
  if (vendor.status && vendor.status !== 'active') {
    return 'Vendor account is not active.';
  }

  const catalogReason = getCatalogBlockedReason(catalogCompliance);
  if (catalogReason) {
    return catalogReason;
  }

  if (!isSubscriptionUnlocked(vendor)) {
    return null;
  }

  if (
    getEffectiveBillingMode(vendor) === 'subscription' &&
    getEffectiveSubscriptionActive(vendor)
  ) {
    return null;
  }

  if (getEffectiveBillingMode(vendor) !== 'subscription') {
    if (vendor.billingModeForcedFree === true) {
      return null;
    }
    return 'Vendor sold 10+ product units. Subscribe and get admin approval before new orders can be assigned.';
  }

  if (hasSubscriptionExpired(vendor)) {
    return 'Subscription expired. Renew and get admin approval before new orders can be assigned.';
  }

  return 'Subscription payment is pending. Activate subscription before new orders can be assigned.';
}

function canVendorReceiveNewOrders(vendor, catalogCompliance) {
  return getOrdersBlockedReason(vendor, catalogCompliance) === null;
}

function assertVendorCanReceiveNewOrders(vendor, catalogCompliance) {
  const reason = getOrdersBlockedReason(vendor, catalogCompliance);
  if (reason) {
    throw new AppError(reason, 403);
  }
}

async function assertVendorCanReceiveNewOrdersAsync(vendor) {
  const { buildCatalogCompliance } = require('./catalog.service');
  const catalogCompliance = await buildCatalogCompliance(vendor);
  assertVendorCanReceiveNewOrders(vendor, catalogCompliance);
}

function isSubscriptionUnlocked(vendor) {
  if (vendor.subscriptionUnlockBypassed === true) return true;
  return (vendor.unitsSold || 0) >= subscriptionUnlockUnitsCount;
}

function getSubscriptionExpiringInDays(vendor, now = new Date()) {
  if (!getEffectiveSubscriptionActive(vendor)) return null;
  if (!vendor.subscriptionExpiresAt) return null;

  const expiresAt = new Date(vendor.subscriptionExpiresAt);
  const msLeft = expiresAt.getTime() - now.getTime();
  if (msLeft <= 0) return null;

  const daysLeft = Math.ceil(msLeft / (24 * 60 * 60 * 1000));
  if (daysLeft >= 1 && daysLeft <= 3) return daysLeft;
  return null;
}

function hasSubscriptionHistory(vendor) {
  return !!vendor.subscriptionActivatedAt;
}

function isFirstTimeSubscriber(vendor) {
  return (
    getEffectiveBillingMode(vendor) === 'subscription' &&
    !getEffectiveSubscriptionActive(vendor) &&
    !hasSubscriptionHistory(vendor)
  );
}

function resolveVendorOnlineStatus(vendor, catalogCompliance) {
  const billingMode = getEffectiveBillingMode(vendor);
  const catalogCompliant = catalogCompliance?.isCompliant !== false;

  if (!catalogCompliant) {
    return {
      isOnline: false,
      isCustomerVisible: false,
    };
  }

  if (billingMode === 'free') {
    // Unlocked vendors must subscribe unless admin forced free mode.
    if (isSubscriptionUnlocked(vendor) && !vendor.billingModeForcedFree) {
      return {
        isOnline: false,
        isCustomerVisible: false,
      };
    }
    return {
      isOnline: true,
      isCustomerVisible: true,
    };
  }

  const subscriptionActive = getEffectiveSubscriptionActive(vendor);
  return {
    isOnline: subscriptionActive,
    isCustomerVisible: subscriptionActive,
  };
}

function buildBillingState(vendor, { catalogCompliance } = {}) {
  const billingMode = getEffectiveBillingMode(vendor);
  const online = resolveVendorOnlineStatus(vendor, catalogCompliance);
  const catalogCompliant = catalogCompliance?.isCompliant !== false;
  const completedOrdersCount = vendor.completedOrdersCount || 0;
  const unitsSold = vendor.unitsSold || 0;
  const expiringInDays = getSubscriptionExpiringInDays(vendor);
  const ordersBlockedReason = getOrdersBlockedReason(vendor, catalogCompliance);
  const subscriptionBlocked =
    billingMode === 'subscription' && !getEffectiveSubscriptionActive(vendor);

  return {
    billingMode,
    subscriptionActive: getEffectiveSubscriptionActive(vendor),
    subscriptionActivatedAt: vendor.subscriptionActivatedAt || null,
    subscriptionExpiresAt: vendor.subscriptionExpiresAt || null,
    subscriptionDurationDays: SUBSCRIPTION_DURATION_DAYS,
    subscriptionExpired:
      !!vendor.subscriptionExpiresAt &&
      new Date(vendor.subscriptionExpiresAt).getTime() <= Date.now() &&
      !!vendor.subscriptionActivatedAt &&
      !getEffectiveSubscriptionActive(vendor),
    subscriptionExpiringInDays: expiringInDays,
    subscriptionExpiringSoon: expiringInDays !== null,
    hasSubscriptionHistory: hasSubscriptionHistory(vendor),
    isFirstTimeSubscriber: isFirstTimeSubscriber(vendor),
    completedOrdersCount,
    unitsSold,
    subscriptionUnlockThreshold: subscriptionUnlockUnitsCount,
    subscriptionUnlocked: isSubscriptionUnlocked(vendor),
    subscriptionUnlockBypassed: vendor.subscriptionUnlockBypassed === true,
    catalogCompliant,
    canReceiveNewOrders: ordersBlockedReason === null,
    ordersBlockedReason,
    isOnline: online.isOnline,
    isCustomerVisible: online.isCustomerVisible,
    offlineDueToCatalog: !catalogCompliant,
    offlineDueToSubscription: subscriptionBlocked && catalogCompliant,
  };
}

async function buildBillingStateAsync(vendor) {
  const { buildCatalogCompliance } = require('./catalog.service');
  const catalogCompliance = await buildCatalogCompliance(vendor);
  return buildBillingState(vendor, { catalogCompliance });
}

function assertSubscriptionBillingEnabled(vendor) {
  if (getEffectiveBillingMode(vendor) !== 'subscription') {
    const units = vendor.unitsSold || 0;
    if (!isSubscriptionUnlocked(vendor)) {
      throw new AppError(
        `Subscription unlocks automatically after ${subscriptionUnlockUnitsCount} product units sold (${units}/${subscriptionUnlockUnitsCount} so far).`,
        403
      );
    }
    throw new AppError(
      'Subscription is being enabled. Refresh the app and complete payment to go online.',
      403
    );
  }
}

function subscriptionUnlockError(vendor) {
  const units = vendor.unitsSold || 0;
  return new AppError(
    `Subscription unlocks automatically after ${subscriptionUnlockUnitsCount} product units sold (${units}/${subscriptionUnlockUnitsCount} so far)`,
    400
  );
}

async function maybeAutoEnableSubscriptionMode(vendor) {
  if (getEffectiveBillingMode(vendor) !== 'free') {
    return vendor;
  }
  if (vendor.billingModeForcedFree === true) {
    return vendor;
  }
  if (!isSubscriptionUnlocked(vendor)) {
    return vendor;
  }

  vendor.billingMode = 'subscription';
  vendor.billingModeForcedFree = false;
  vendor.subscriptionActive = false;
  vendor.subscriptionActivatedAt = null;
  vendor.subscriptionExpiresAt = null;
  await vendor.save();
  return vendor;
}

async function syncVendorSalesCounts(vendor) {
  const deliveredStatuses = ['delivered', 'completed'];
  const orders = await Order.find({
    vendorId: vendor._id,
    status: { $in: deliveredStatuses },
  }).lean();

  const completedOrdersCount = orders.length;
  const unitsSold = orders.reduce(
    (sum, order) =>
      sum +
      (order.items || []).reduce(
        (itemSum, item) => itemSum + (item.quantity || 0),
        0
      ),
    0
  );

  if (
    vendor.completedOrdersCount !== completedOrdersCount ||
    vendor.unitsSold !== unitsSold
  ) {
    vendor.completedOrdersCount = completedOrdersCount;
    vendor.unitsSold = unitsSold;
    await vendor.save();
  }

  return maybeAutoEnableSubscriptionMode(vendor);
}

function countUnitsInOrder(order) {
  return (order.items || []).reduce(
    (sum, item) => sum + (item.quantity || 0),
    0
  );
}

async function recordOrderDelivered(vendorId, order) {
  const units = countUnitsInOrder(order);
  const vendor = await Vendor.findByIdAndUpdate(
    vendorId,
    {
      $inc: {
        completedOrdersCount: 1,
        unitsSold: units,
      },
    },
    { new: true }
  );
  if (!vendor) return null;
  return maybeAutoEnableSubscriptionMode(vendor);
}

async function updateVendorBillingMode(vendor, billingMode) {
  const currentMode = getEffectiveBillingMode(vendor);

  if (billingMode === currentMode) {
    return vendor;
  }

  if (billingMode === 'subscription') {
    await syncVendorSalesCounts(vendor);
    if (!isSubscriptionUnlocked(vendor)) {
      throw subscriptionUnlockError(vendor);
    }
    vendor.billingMode = 'subscription';
    vendor.billingModeForcedFree = false;
    vendor.subscriptionActive = false;
    vendor.subscriptionActivatedAt = null;
    vendor.subscriptionExpiresAt = null;
  } else if (billingMode === 'free') {
    vendor.billingMode = 'free';
    vendor.billingModeForcedFree = true;
    vendor.subscriptionActive = false;
    vendor.subscriptionActivatedAt = null;
    vendor.subscriptionExpiresAt = null;
  } else {
    throw new AppError('Invalid billing mode', 400);
  }

  await vendor.save();
  return vendor;
}

async function updateVendorBillingModeForAdmin(vendor, billingMode) {
  if (!['free', 'subscription'].includes(billingMode)) {
    throw new AppError('Invalid billing mode', 400);
  }

  await syncVendorSalesCounts(vendor);

  if (billingMode === 'subscription') {
    // Admin can enable subscription mode before the 10-unit unlock (bypass).
    if (!isSubscriptionUnlocked(vendor)) {
      vendor.subscriptionUnlockBypassed = true;
    }
    vendor.billingMode = 'subscription';
    vendor.billingModeForcedFree = false;
    if (vendor.subscriptionActive !== true) {
      vendor.subscriptionActive = false;
      vendor.subscriptionActivatedAt = null;
      vendor.subscriptionExpiresAt = null;
    }
  } else {
    vendor.billingMode = 'free';
    vendor.billingModeForcedFree = true;
    vendor.subscriptionActive = false;
    vendor.subscriptionActivatedAt = null;
    vendor.subscriptionExpiresAt = null;
  }

  await vendor.save();
  return vendor;
}

/**
 * Admin direct plan activation — bypasses the 10-unit unlock for this vendor.
 * Normal vendors still unlock automatically after selling 10 units.
 */
async function activateVendorSubscriptionForAdmin(vendor, subscriptionPlan) {
  const activatedAt = new Date();
  await syncVendorSalesCounts(vendor);
  vendor.subscriptionUnlockBypassed = true;
  vendor.billingMode = 'subscription';
  vendor.billingModeForcedFree = false;
  vendor.subscriptionPlan = subscriptionPlan;
  vendor.subscriptionActive = true;
  vendor.subscriptionActivatedAt = activatedAt;
  vendor.subscriptionExpiresAt = getSubscriptionExpiryDate(activatedAt);
  await vendor.save();
  return vendor;
}

async function deactivateVendorSubscriptionForAdmin(vendor) {
  if (getEffectiveBillingMode(vendor) !== 'subscription') {
    throw new AppError('Vendor is not in subscription billing mode', 400);
  }
  vendor.subscriptionActive = false;
  vendor.subscriptionActivatedAt = null;
  vendor.subscriptionExpiresAt = null;
  await vendor.save();
  return vendor;
}

module.exports = {
  SUBSCRIPTION_DURATION_DAYS,
  getEffectiveBillingMode,
  getEffectiveSubscriptionActive,
  getSubscriptionExpiryDate,
  hasSubscriptionExpired,
  getEffectivePlanForLimits,
  assertVendorAccountActive,
  assertVendorCanReceiveNewOrders,
  assertVendorCanReceiveNewOrdersAsync,
  canVendorReceiveNewOrders,
  getOrdersBlockedReason,
  getCatalogBlockedReason,
  getSubscriptionExpiringInDays,
  hasSubscriptionHistory,
  isFirstTimeSubscriber,
  isVendorVisibleToCustomers,
  isVendorVisibleToCustomersAsync,
  isSubscriptionUnlocked,
  resolveVendorOnlineStatus,
  buildBillingState,
  buildBillingStateAsync,
  assertSubscriptionBillingEnabled,
  syncVendorSalesCounts,
  syncSubscriptionStatus,
  recordOrderDelivered,
  maybeAutoEnableSubscriptionMode,
  subscriptionUnlockError,
  updateVendorBillingMode,
  updateVendorBillingModeForAdmin,
  activateVendorSubscriptionForAdmin,
  deactivateVendorSubscriptionForAdmin,
};
