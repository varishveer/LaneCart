const CheckoutChargeRule = require('../models/CheckoutChargeRule');
const CartOrder = require('../models/CartOrder');
const Product = require('../models/Product');
const AppError = require('../utils/AppError');

/** Product subtotal at or above this (INR) gets free delivery. */
const FREE_DELIVERY_MIN_SUBTOTAL_INR = 1499;
const DELIVERY_FEE_INR = 50;
const DELIVERY_CHARGE_LABEL = 'Delivery charge';
const BUILTIN_DELIVERY_RULE_ID = 'builtin-delivery-threshold';
/** Adding at least this many products/items gets free delivery. */
const FREE_DELIVERY_MIN_ITEMS_COUNT = 3;

function cartLinesSubtotal(lines = []) {
  return lines.reduce(
    (sum, line) => sum + Math.max(0, Math.round(Number(line.lineTotal) || 0)),
    0
  );
}

function cartLinesItemCount(lines = []) {
  return lines.reduce(
    (sum, line) => sum + Math.max(1, Math.round(Number(line.quantity) || 1)),
    0
  );
}

function resolveThresholdDeliveryCharge(subtotalInr) {
  const subtotal = Math.max(0, Math.round(Number(subtotalInr) || 0));
  if (subtotal <= 0 || subtotal >= FREE_DELIVERY_MIN_SUBTOTAL_INR) {
    return 0;
  }
  return DELIVERY_FEE_INR;
}

async function countAccountOrders({ customerMobile, deviceId } = {}) {
  const mobile = String(customerMobile || '').trim();
  const device = String(deviceId || '').trim();
  const filter = { status: { $ne: 'cancelled' } };

  if (mobile.length >= 10) {
    filter.customerMobile = mobile;
  } else if (device.length >= 8) {
    filter.deviceId = device;
  } else {
    return 0;
  }

  return CartOrder.countDocuments(filter);
}

async function qualifiesForFirstOrdersFreeDelivery(context = {}) {
  const count = await countAccountOrders(context);
  return count < FIRST_ORDERS_FREE_DELIVERY_COUNT;
}

function normalizeCategory(value) {
  return String(value || '').trim().toLowerCase();
}

function lineMatchesCategory(line, categoryName) {
  return normalizeCategory(line.category) === normalizeCategory(categoryName);
}

function normalizeRulePayload(payload = {}, { partial = false } = {}) {
  const label = String(payload.label ?? '').trim().slice(0, 80);
  const scope = payload.scope === 'category' ? 'category' : 'universal';
  const categoryName = String(payload.categoryName ?? '').trim().slice(0, 80);
  const amountInr = Math.max(0, Math.round(Number(payload.amountInr) || 0));
  const applyPer = payload.applyPer === 'line' ? 'line' : 'order';
  const isActive = payload.isActive !== false;
  const sortOrder = Math.round(Number(payload.sortOrder) || 0);

  if (!partial && !label) {
    throw new AppError('Charge label is required', 400);
  }
  if (!partial && amountInr <= 0) {
    throw new AppError('Charge amount must be at least ₹1', 400);
  }
  if (scope === 'category' && !categoryName) {
    throw new AppError('Select a category for category-wise charges', 400);
  }

  return {
    label,
    scope,
    categoryName: scope === 'category' ? categoryName : '',
    amountInr,
    applyPer,
    isActive,
    sortOrder,
  };
}

async function listActiveRules() {
  const rows = await CheckoutChargeRule.find({ isActive: true })
    .sort({ sortOrder: 1, createdAt: 1 })
    .lean();
  return rows;
}

async function listRulesForAdmin() {
  const rows = await CheckoutChargeRule.find({})
    .sort({ sortOrder: 1, createdAt: 1 });
  return rows.map((row) => row.toPublicJSON());
}

async function listCategoryOptions() {
  const rows = await Product.distinct('categoryName', {
    isActive: true,
    categoryName: { $ne: '' },
  });
  return rows
    .map((name) => String(name || '').trim())
    .filter(Boolean)
    .sort((a, b) => a.localeCompare(b));
}

async function computeCheckoutCharges(lines = [], context = {}) {
  const rules = await listActiveRules();
  const charges = [];
  let platformFee = 0;
  let otherCharges = 0;

  if (!Array.isArray(lines) || !lines.length) {
    return {
      charges,
      platformFee,
      otherCharges,
      totalCharges: 0,
      subtotal: 0,
      itemCount: 0,
      freeDelivery: false,
      freeDeliveryMinSubtotal: FREE_DELIVERY_MIN_SUBTOTAL_INR,
      freeDeliveryMinItems: FREE_DELIVERY_MIN_ITEMS_COUNT,
      deliveryWaivedReason: null,
      freeDeliveryItemsRemaining: FREE_DELIVERY_MIN_ITEMS_COUNT,
      accountOrderCount: 0,
      firstOrdersFreeRemaining: 0,
    };
  }

  for (const rule of rules) {
    const amountInr = Math.max(0, Math.round(Number(rule.amountInr) || 0));
    if (amountInr <= 0) continue;

    const scope = rule.scope === 'category' ? 'category' : 'universal';
    const applyPer = rule.applyPer === 'line' ? 'line' : 'order';
    let computedAmount = 0;

    if (scope === 'universal') {
      if (applyPer === 'order') {
        computedAmount = amountInr;
      } else {
        computedAmount = lines.reduce((sum, line) => {
          const qty = Math.max(1, Math.round(Number(line.quantity) || 1));
          return sum + amountInr * qty;
        }, 0);
      }
    } else {
      const categoryName = String(rule.categoryName || '').trim();
      if (!categoryName) continue;
      const matching = lines.filter((line) =>
        lineMatchesCategory(line, categoryName)
      );
      if (!matching.length) continue;

      if (applyPer === 'order') {
        computedAmount = amountInr;
      } else {
        computedAmount = matching.reduce((sum, line) => {
          const qty = Math.max(1, Math.round(Number(line.quantity) || 1));
          return sum + amountInr * qty;
        }, 0);
      }
    }

    if (computedAmount <= 0) continue;

    charges.push({
      ruleId: String(rule._id),
      label: rule.label,
      scope,
      categoryName: scope === 'category' ? rule.categoryName : '',
      amountInr,
      applyPer,
      computedAmount,
    });

    if (scope === 'universal') {
      platformFee += computedAmount;
    } else {
      otherCharges += computedAmount;
    }
  }

  const subtotal = cartLinesSubtotal(lines);
  const itemCount = cartLinesItemCount(lines);
  let deliveryFee = resolveThresholdDeliveryCharge(subtotal);
  let deliveryWaivedReason = null;

  if (itemCount >= FREE_DELIVERY_MIN_ITEMS_COUNT) {
    deliveryFee = 0;
    deliveryWaivedReason = 'items_threshold';
  } else if (deliveryFee <= 0 && subtotal >= FREE_DELIVERY_MIN_SUBTOTAL_INR) {
    deliveryWaivedReason = 'subtotal_threshold';
  }

  if (deliveryFee > 0) {
    charges.push({
      ruleId: BUILTIN_DELIVERY_RULE_ID,
      label: DELIVERY_CHARGE_LABEL,
      scope: 'universal',
      categoryName: '',
      amountInr: DELIVERY_FEE_INR,
      applyPer: 'order',
      computedAmount: deliveryFee,
    });
    platformFee += deliveryFee;
  }

  const freeDeliveryItemsRemaining = Math.max(
    0,
    FREE_DELIVERY_MIN_ITEMS_COUNT - itemCount
  );

  return {
    charges,
    platformFee,
    otherCharges,
    totalCharges: platformFee + otherCharges,
    subtotal,
    itemCount,
    freeDelivery: deliveryFee <= 0 && subtotal > 0,
    freeDeliveryMinSubtotal: FREE_DELIVERY_MIN_SUBTOTAL_INR,
    freeDeliveryMinItems: FREE_DELIVERY_MIN_ITEMS_COUNT,
    deliveryWaivedReason,
    freeDeliveryItemsRemaining,
    accountOrderCount: 0,
    firstOrdersFreeRemaining: 0,
  };
}

async function createRule(payload = {}) {
  const data = normalizeRulePayload(payload);
  const row = await CheckoutChargeRule.create(data);
  return row.toPublicJSON();
}

async function updateRule(ruleId, payload = {}) {
  const row = await CheckoutChargeRule.findById(ruleId);
  if (!row) {
    throw new AppError('Charge rule not found', 404);
  }

  const next = normalizeRulePayload(
    {
      label: payload.label ?? row.label,
      scope: payload.scope ?? row.scope,
      categoryName: payload.categoryName ?? row.categoryName,
      amountInr: payload.amountInr ?? row.amountInr,
      applyPer: payload.applyPer ?? row.applyPer,
      isActive: payload.isActive ?? row.isActive,
      sortOrder: payload.sortOrder ?? row.sortOrder,
    },
    { partial: false }
  );

  row.label = next.label;
  row.scope = next.scope;
  row.categoryName = next.categoryName;
  row.amountInr = next.amountInr;
  row.applyPer = next.applyPer;
  row.isActive = next.isActive;
  row.sortOrder = next.sortOrder;
  await row.save();
  return row.toPublicJSON();
}

async function deleteRule(ruleId) {
  const row = await CheckoutChargeRule.findByIdAndDelete(ruleId);
  if (!row) {
    throw new AppError('Charge rule not found', 404);
  }
  return { deleted: true, id: row._id.toString() };
}

module.exports = {
  computeCheckoutCharges,
  listRulesForAdmin,
  listCategoryOptions,
  createRule,
  updateRule,
  deleteRule,
  FREE_DELIVERY_MIN_SUBTOTAL_INR,
  FREE_DELIVERY_MIN_ITEMS_COUNT,
  DELIVERY_FEE_INR,
  resolveThresholdDeliveryCharge,
  cartLinesItemCount,
  countAccountOrders,
  qualifiesForFirstOrdersFreeDelivery,
};
