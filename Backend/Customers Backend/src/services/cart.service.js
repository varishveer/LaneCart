const mongoose = require('mongoose');
const Cart = require('../models/Cart');
const CartOrder = require('../models/CartOrder');
const EnquiryOrder = require('../models/EnquiryOrder');
const Product = require('../models/Product');
const PriceRequest = require('../models/PriceRequest');
const UpiPaymentRequest = require('../models/UpiPaymentRequest');
const Vendor = require('../models/Vendor');
const {
  assertNoPendingPriceBids,
  cancelPriceRequestsForProduct,
  bargainBoundsFromProduct,
} = require('./priceRequest.service');
const { computeCheckoutCharges } = require('./checkoutCharge.service');
const {
  resolveCouponForCheckout,
  incrementCouponUsage,
} = require('./coupon.service');
const AppError = require('../utils/AppError');
const { requireIndianMobile } = require('../utils/phone');

const MAX_BID_ATTEMPTS = PriceRequest.MAX_BID_ATTEMPTS || 3;

/**
 * When a delivery offer opens (out for delivery), stamp vendor phone + address
 * so riders can call / navigate to pickup.
 */
async function stampVendorPickupFromOrderItems(order) {
  if (!order) return;

  const vendorIds = [
    ...new Set(
      (order.items || [])
        .map((item) => String(item.vendorId || '').trim())
        .filter(Boolean)
    ),
  ];

  let vendor = null;
  if (vendorIds.length) {
    vendor =
      (await Vendor.findById(vendorIds[0])
        .select('shopName mobile location market shopId')
        .lean()) ||
      (await Vendor.findOne({ shopId: vendorIds[0].toUpperCase() })
        .select('shopName mobile location market shopId')
        .lean());
  }

  if (vendor) {
    order.vendorPhone = String(vendor.mobile || '').trim();
    const addressParts = [
      vendor.shopName,
      vendor.location,
      vendor.market || order.market,
    ].filter((part) => String(part || '').trim());
    order.vendorAddress =
      addressParts.join(', ') || order.market || 'Pickup point';
    return;
  }

  // Fallback from line items if vendor row is missing.
  const first = (order.items || [])[0];
  const shopName = String(first?.shopName || '').trim();
  if (!String(order.vendorAddress || '').trim()) {
    order.vendorAddress = [shopName, order.market]
      .filter((part) => String(part || '').trim())
      .join(', ') || order.market || 'Pickup point';
  }
}

function normalizeItem(raw = {}) {
  const productId = String(raw.productId || raw.id || '').trim();
  if (!productId) {
    throw new AppError('Each cart item needs a productId', 400);
  }
  if (/^mock[-_]/i.test(productId)) {
    throw new AppError('Preview products cannot be added to cart', 400);
  }

  const vendorId = String(raw.vendorId || '').trim();
  const isEnquiryMatch = /^enquiry-/i.test(productId);
  if (!vendorId && !isEnquiryMatch) {
    throw new AppError('Each cart item needs a vendorId', 400);
  }

  const quantity = Math.min(
    99,
    Math.max(1, Number(raw.quantity) || 1)
  );
  const price = Math.max(0, Number(raw.price) || 0);
  const listedRaw = Number(raw.listedPrice);
  const listedPrice =
    Number.isFinite(listedRaw) && listedRaw > 0 ? Math.round(listedRaw) : price;
  const minRaw = Number(raw.minPrice);
  const maxRaw = Number(raw.maxPrice);
  const minPrice =
    Number.isFinite(minRaw) && minRaw > 0 ? Math.round(minRaw) : null;
  const maxPrice =
    Number.isFinite(maxRaw) && maxRaw > 0 ? Math.round(maxRaw) : null;
  const imageUrls = Array.isArray(raw.imageUrls)
    ? raw.imageUrls.map((url) => String(url || '').trim()).filter(Boolean)
    : [];
  const imageUrl =
    String(raw.imageUrl || '').trim() || imageUrls[0] || '';

  return {
    productId,
    vendorId: vendorId || 'enquiry-match',
    shopId: String(raw.shopId || (isEnquiryMatch ? 'enquiry' : '')).trim(),
    shopName:
      String(raw.shopName || (isEnquiryMatch ? 'Lane Cart Enquiry' : 'Shop'))
        .trim()
        .slice(0, 120) || 'Shop',
    name: String(raw.name || 'Product').trim().slice(0, 160) || 'Product',
    category: String(raw.category || '').trim().slice(0, 80),
    categoryName: String(raw.categoryName || raw.category || '')
      .trim()
      .slice(0, 80),
    price,
    listedPrice,
    minPrice,
    maxPrice,
    imageUrl,
    imageUrls: imageUrls.length ? imageUrls : imageUrl ? [imageUrl] : [],
    market: String(raw.market || 'Aminabad').trim().slice(0, 80) || 'Aminabad',
    inStock: raw.inStock !== false,
    customerVisible: raw.customerVisible !== false,
    quantity,
  };
}

function assertCartLinesOrderable(items = []) {
  if (!Array.isArray(items) || items.length === 0) {
    throw new AppError('Cart is empty', 400);
  }
  for (const item of items) {
    const productId = String(item.productId || '').trim();
    const vendorId = String(item.vendorId || '').trim();
    const isEnquiryMatch = /^enquiry-/i.test(productId);
    if (!productId || /^mock[-_]/i.test(productId)) {
      throw new AppError('Preview products cannot be ordered', 400);
    }
    if (!vendorId && !isEnquiryMatch) {
      throw new AppError('Cart has an incomplete product — remove and retry', 400);
    }
  }
}

async function assertEnquiryLinesApproved(deviceId, items = []) {
  const device = String(deviceId || '').trim();
  for (const item of items) {
    const productId = String(item.productId || '').trim();
    if (!/^enquiry-/i.test(productId)) continue;

    const enquiryRef = productId.replace(/^enquiry-/i, '').trim();
    const order = await findEnquiryOrderForDevice(device, enquiryRef);

    if (!order) {
      throw new AppError(
        'Enquiry product needs a Request to order from enquiry track first',
        400
      );
    }

    const approved = ['confirming', 'out_for_delivery', 'delivered'].includes(
      order.status
    );
    if (!approved) {
      throw new AppError(
        'Enquiry order is waiting for admin approval before checkout',
        400
      );
    }
  }
}

async function findEnquiryOrderForDevice(deviceId, enquiryRef) {
  const ref = String(enquiryRef || '').trim();
  if (!ref || !deviceId) return null;

  const base = {
    deviceId: String(deviceId).trim(),
    status: { $nin: ['cancelled'] },
  };

  if (/^[a-f\d]{24}$/i.test(ref)) {
    const byId = await EnquiryOrder.findOne({
      ...base,
      enquiryId: ref,
    });
    if (byId) return byId;
  }

  const Enquiry = require('../models/Enquiry');
  let enquiry = null;
  if (/^[a-f\d]{24}$/i.test(ref)) {
    enquiry = await Enquiry.findById(ref);
  }
  if (!enquiry) {
    enquiry = await Enquiry.findOne({
      $or: [
        { enquiryNumber: ref },
        { enquiryNumber: `#${ref.replace(/^#/, '')}` },
      ],
    });
  }
  if (!enquiry) return null;

  return EnquiryOrder.findOne({
    ...base,
    enquiryId: enquiry._id,
  });
}

async function getOrCreateCart(deviceId) {
  const id = String(deviceId || '').trim();
  if (!id || id.length < 8) {
    throw new AppError('Valid deviceId is required', 400);
  }

  let cart = await Cart.findOne({ deviceId: id });
  if (!cart) {
    cart = await Cart.create({ deviceId: id, items: [] });
  }
  return cart;
}

async function enrichCartItemsFromCatalog(items = []) {
  const catalogIds = [];
  for (const item of items) {
    const productId = String(item.productId || '').trim();
    if (/^enquiry-/i.test(productId)) continue;
    if (!mongoose.Types.ObjectId.isValid(productId)) continue;
    catalogIds.push(productId);
  }
  if (!catalogIds.length) return items;

  const products = await Product.find({
    _id: { $in: catalogIds },
    isActive: true,
  })
    .select('price minPrice maxPrice categoryName')
    .lean();
  const productById = new Map(
    products.map((row) => [String(row._id), row])
  );

  return items.map((item) => {
    const product = productById.get(String(item.productId || '').trim());
    if (!product) return item;
    const listed = Math.round(Number(product.price) || 0);
    return {
      ...item,
      listedPrice:
        item.listedPrice != null && item.listedPrice > 0
          ? item.listedPrice
          : listed || item.price,
      minPrice:
        item.minPrice != null && item.minPrice > 0
          ? item.minPrice
          : product.minPrice != null && product.minPrice > 0
            ? Math.round(product.minPrice)
            : null,
      maxPrice:
        item.maxPrice != null && item.maxPrice > 0
          ? item.maxPrice
          : product.maxPrice != null && product.maxPrice > 0
            ? Math.round(product.maxPrice)
            : null,
      categoryName:
        item.categoryName ||
        String(product.categoryName || item.category || '').trim(),
    };
  });
}

async function getCartByDevice(deviceId) {
  const cart = await getOrCreateCart(deviceId);
  const json = cart.toPublicJSON();
  json.items = await enrichCartItemsFromCatalog(json.items || []);
  return json;
}

async function replaceCart({
  deviceId,
  items = [],
  customerName,
  customerMobile,
  market,
}) {
  const cart = await getOrCreateCart(deviceId);
  cart.items = (Array.isArray(items) ? items : []).map(normalizeItem);
  if (customerName != null) {
    cart.customerName =
      String(customerName).trim().slice(0, 80) || 'Customer';
  }
  if (customerMobile != null) {
    const raw = String(customerMobile).trim();
    cart.customerMobile = raw ? requireIndianMobile(raw) : '';
  }
  if (market != null) {
    cart.market =
      String(market).trim().slice(0, 80) || 'Aminabad';
  }
  await cart.save();
  return cart.toPublicJSON();
}

async function addCartItem({ deviceId, item }) {
  const cart = await getOrCreateCart(deviceId);
  const next = normalizeItem(item);
  const index = cart.items.findIndex(
    (row) => row.productId === next.productId
  );

  if (index >= 0) {
    const qty = Math.min(99, (cart.items[index].quantity || 0) + next.quantity);
    cart.items[index].quantity = qty;
    cart.items[index].price = next.price;
    cart.items[index].listedPrice = next.listedPrice || cart.items[index].listedPrice;
    cart.items[index].minPrice = next.minPrice ?? cart.items[index].minPrice;
    cart.items[index].maxPrice = next.maxPrice ?? cart.items[index].maxPrice;
    cart.items[index].name = next.name;
    cart.items[index].shopName = next.shopName;
    cart.items[index].imageUrl = next.imageUrl;
    cart.items[index].imageUrls = next.imageUrls;
    cart.items[index].inStock = next.inStock;
    cart.items[index].customerVisible = next.customerVisible;
  } else {
    cart.items.unshift(next);
  }

  await cart.save();
  return cart.toPublicJSON();
}

async function updateCartItemQuantity({ deviceId, productId, quantity }) {
  const cart = await getOrCreateCart(deviceId);
  const pid = String(productId || '').trim();
  const index = cart.items.findIndex((row) => row.productId === pid);
  if (index < 0) {
    throw new AppError('Cart item not found', 404);
  }

  const qty = Number(quantity);
  if (!Number.isFinite(qty) || qty <= 0) {
    cart.items.splice(index, 1);
    await cart.save();
    try {
      await cancelPriceRequestsForProduct({ deviceId, productId: pid });
    } catch (_) {
      // ignore
    }
    return cart.toPublicJSON();
  }
  cart.items[index].quantity = Math.min(99, Math.max(1, Math.round(qty)));

  await cart.save();
  return cart.toPublicJSON();
}

async function removeCartItem({ deviceId, productId }) {
  const cart = await getOrCreateCart(deviceId);
  const pid = String(productId || '').trim();
  const before = cart.items.length;
  cart.items = cart.items.filter((row) => row.productId !== pid);
  if (cart.items.length === before) {
    throw new AppError('Cart item not found', 404);
  }
  await cart.save();
  try {
    await cancelPriceRequestsForProduct({ deviceId, productId: pid });
  } catch (_) {
    // Cart remove should still succeed if price-request cancel fails.
  }
  return cart.toPublicJSON();
}

async function clearCart(deviceId) {
  const cart = await getOrCreateCart(deviceId);
  cart.items = [];
  await cart.save();
  return cart.toPublicJSON();
}

async function generateOrderNumber() {
  const count = await CartOrder.countDocuments();
  return `ORD-${String(count + 1).padStart(5, '0')}`;
}

async function resolveCheckoutFees(lines = [], context = {}) {
  return computeCheckoutCharges(lines, context);
}

async function findPriceThread(deviceId, productId) {
  return PriceRequest.findOne({
    deviceId: String(deviceId || '').trim(),
    productId: String(productId || '').trim(),
    status: { $nin: ['cancelled'] },
  }).sort({ updatedAt: -1 });
}

function requiresListedOnly(row) {
  if (!row) return false;
  if (row.isLockedNow()) return true;
  const rejects = Math.max(0, Number(row.rejectCount) || 0);
  if (
    rejects >= MAX_BID_ATTEMPTS &&
    !['accepted', 'cancelled', 'expired'].includes(row.status)
  ) {
    return true;
  }
  return false;
}

async function resolveEnquiryLinePrice(deviceId, item) {
  const productId = String(item.productId || '').trim();
  const enquiryRef = productId.replace(/^enquiry-/i, '').trim();
  const order = await findEnquiryOrderForDevice(deviceId, enquiryRef);
  if (!order) {
    throw new AppError('Enquiry order is not ready for checkout', 400);
  }
  const unitPrice = Math.round(Number(order.price) || 0);
  if (unitPrice <= 0) {
    throw new AppError('Enquiry price is not confirmed yet', 400);
  }
  item.price = unitPrice;
  item.name =
    String(order.productName || item.name || 'Product').trim().slice(0, 160) ||
    'Product';
  item.vendorId = item.vendorId || 'enquiry-match';
  item.shopId = item.shopId || 'enquiry';
  item.shopName = item.shopName || 'Lane Cart Enquiry';
}

async function applyAuthoritativePrices(deviceId, items = []) {
  const catalogIds = [];
  for (const item of items) {
    const productId = String(item.productId || '').trim();
    if (/^enquiry-/i.test(productId)) continue;
    if (!mongoose.Types.ObjectId.isValid(productId)) {
      throw new AppError(
        `"${item.name || 'Product'}" is no longer available`,
        400
      );
    }
    catalogIds.push(productId);
  }

  const products = await Product.find({
    _id: { $in: catalogIds },
    isActive: true,
  }).lean();
  const productById = new Map(
    products.map((row) => [String(row._id), row])
  );

  for (const item of items) {
    const productId = String(item.productId || '').trim();
    if (/^enquiry-/i.test(productId)) {
      await resolveEnquiryLinePrice(deviceId, item);
      continue;
    }

    const product = productById.get(productId);
    if (!product) {
      throw new AppError(
        `"${item.name || 'Product'}" is no longer available`,
        400
      );
    }

    const quantity = Math.min(
      99,
      Math.max(1, Math.round(Number(item.quantity) || 1))
    );
    assertProductHasStock(product, quantity);

    const row = await findPriceThread(deviceId, productId);
    const listed = Math.round(Number(product.price) || 0);
    const cartPrice = Math.round(Number(item.price) || 0);
    const { minPrice, maxPrice } = bargainBoundsFromProduct(product, listed);

    let unitPrice = listed;
    if (row) {
      if (row.status === 'accepted' && row.isAcceptedPriceActive()) {
        unitPrice = Math.round(
          Number(row.acceptedPrice ?? row.requestedPrice) || 0
        );
      } else if (requiresListedOnly(row)) {
        unitPrice = Math.round(Number(row.listedPrice) || listed);
      } else if (
        cartPrice >= minPrice &&
        cartPrice <= maxPrice &&
        (cartPrice > minPrice || cartPrice >= listed)
      ) {
        // Instant-checkout offer (above vendor floor) — keep cart price.
        unitPrice = cartPrice;
      }
    } else if (
      cartPrice >= minPrice &&
      cartPrice <= maxPrice &&
      (cartPrice > minPrice || cartPrice >= listed)
    ) {
      unitPrice = cartPrice;
    }
    if (unitPrice <= 0) {
      throw new AppError(`Invalid price for "${product.name}"`, 400);
    }

    item.price = unitPrice;
    item.listedPrice = listed || Math.round(Number(item.listedPrice) || unitPrice);
    item.minPrice = minPrice;
    item.maxPrice = maxPrice;
    item.name = String(product.name || item.name || 'Product')
      .trim()
      .slice(0, 160);
    item.category = String(product.categoryName || item.category || '')
      .trim()
      .slice(0, 80);
    item.vendorId = String(product.vendorId || item.vendorId || '').trim();
    const imageUrls = Array.isArray(product.imageUrls)
      ? product.imageUrls.filter(Boolean)
      : [];
    item.imageUrl =
      imageUrls[0] || String(product.imageUrl || item.imageUrl || '').trim();
  }
}

function buildCheckoutLines(items = []) {
  return items.map((item) => {
    const quantity = Math.min(
      99,
      Math.max(1, Math.round(Number(item.quantity) || 1))
    );
    const price = Math.round(Number(item.price) || 0);
    return {
      productId: item.productId,
      vendorId: item.vendorId || '',
      shopId: item.shopId || '',
      shopName: item.shopName || 'Shop',
      name: item.name,
      category: item.category || '',
      price,
      quantity,
      imageUrl: item.imageUrl || '',
      lineTotal: price * quantity,
    };
  });
}

function assertProductHasStock(product, quantity) {
  const name = product?.name || 'Product';
  if (!product || product.isActive === false) {
    throw new AppError(`"${name}" is no longer available`, 400);
  }
  if (product.inStock === false) {
    throw new AppError(`"${name}" is out of stock`, 400);
  }
  if (product.stockLeft == null) return;
  const left = Math.max(0, Math.round(Number(product.stockLeft) || 0));
  if (left <= 0) {
    throw new AppError(`"${name}" is out of stock`, 400);
  }
  if (left < quantity) {
    throw new AppError(
      `Only ${left} left in stock for "${name}"`,
      400
    );
  }
}

function aggregateCatalogQuantities(lines = []) {
  const byProduct = new Map();
  for (const line of lines) {
    const productId = String(line.productId || '').trim();
    if (!productId || /^enquiry-/i.test(productId)) continue;
    if (!mongoose.Types.ObjectId.isValid(productId)) {
      throw new AppError(
        `"${line.name || 'Product'}" is no longer available`,
        400
      );
    }
    const quantity = Math.min(
      99,
      Math.max(1, Math.round(Number(line.quantity) || 1))
    );
    const prev = byProduct.get(productId);
    if (prev) {
      prev.quantity = Math.min(99, prev.quantity + quantity);
    } else {
      byProduct.set(productId, {
        productId,
        quantity,
        name: line.name || 'Product',
      });
    }
  }
  return [...byProduct.values()];
}

async function restoreReservedStock(reservations = []) {
  for (const row of reservations) {
    if (!row?.productId || !row?.quantity || !row?.tracked) continue;
    try {
      const updated = await Product.findOneAndUpdate(
        { _id: row.productId },
        {
          $inc: { stockLeft: row.quantity },
          $set: { inStock: true },
        },
        { new: true }
      );
      if (
        updated &&
        updated.stockLeft != null &&
        Number(updated.stockLeft) <= 0
      ) {
        updated.stockLeft = 0;
        updated.inStock = false;
        await updated.save();
      }
    } catch (_) {
      // Best-effort restore if a later line fails mid-checkout.
    }
  }
}

/**
 * Legacy orders (before stockReservations field): restore only products that
 * still track stockLeft. Unlimited (null) products were never decremented.
 */
async function inferTrackedReservationsFromItems(items = []) {
  const needs = aggregateCatalogQuantities(items);
  const reservations = [];
  for (const need of needs) {
    const product = await Product.findById(need.productId).lean();
    if (!product || product.stockLeft == null) continue;
    reservations.push({
      productId: need.productId,
      quantity: need.quantity,
      tracked: true,
      name: product.name || need.name,
    });
  }
  return reservations;
}

/**
 * Idempotent: returns reserved catalog stock when an order is cancelled /
 * payment-failed. Safe to call multiple times.
 */
async function restoreStockForCancelledOrder(orderOrId) {
  const orderId = orderOrId?._id || orderOrId;
  if (!orderId) return null;

  const claimed = await CartOrder.findOneAndUpdate(
    {
      _id: orderId,
      $or: [{ stockRestoredAt: null }, { stockRestoredAt: { $exists: false } }],
    },
    { $set: { stockRestoredAt: new Date() } },
    { new: true }
  );

  if (!claimed) {
    return CartOrder.findById(orderId);
  }

  try {
    let reservations = (claimed.stockReservations || []).filter(
      (row) => row && row.tracked
    );
    if (!reservations.length) {
      reservations = await inferTrackedReservationsFromItems(claimed.items);
    }
    await restoreReservedStock(reservations);
    return claimed;
  } catch (error) {
    await CartOrder.updateOne(
      { _id: orderId },
      { $unset: { stockRestoredAt: 1 } }
    );
    throw error;
  }
}

/**
 * Atomically reserves stock for catalog lines at checkout.
 * Prevents two customers from buying the last unit at the same time.
 * Returns reservations so a failed checkout can restore stock.
 */
async function reserveStockForCheckout(lines = []) {
  const needs = aggregateCatalogQuantities(lines);
  const reservations = [];

  for (const need of needs) {
    const product = await Product.findById(need.productId).lean();
    if (!product) {
      await restoreReservedStock(reservations);
      throw new AppError(
        `"${need.name}" is no longer available`,
        400
      );
    }

    // Unlimited stock (stockLeft not tracked) — only require inStock + active.
    if (product.stockLeft == null) {
      if (product.isActive === false || product.inStock === false) {
        await restoreReservedStock(reservations);
        throw new AppError(`"${product.name}" is out of stock`, 400);
      }
      reservations.push({
        productId: need.productId,
        quantity: need.quantity,
        tracked: false,
        name: product.name,
      });
      continue;
    }

    const updated = await Product.findOneAndUpdate(
      {
        _id: need.productId,
        isActive: true,
        inStock: { $ne: false },
        stockLeft: { $gte: need.quantity },
      },
      { $inc: { stockLeft: -need.quantity } },
      { new: true }
    );

    if (!updated) {
      await restoreReservedStock(reservations);
      const latest = await Product.findById(need.productId).lean();
      if (!latest || latest.isActive === false || latest.inStock === false) {
        throw new AppError(`"${product.name}" is out of stock`, 400);
      }
      const left = Math.max(0, Math.round(Number(latest.stockLeft) || 0));
      if (left <= 0) {
        throw new AppError(`"${product.name}" is out of stock`, 400);
      }
      throw new AppError(
        `Only ${left} left in stock for "${product.name}"`,
        400
      );
    }

    if (Number(updated.stockLeft) <= 0) {
      updated.stockLeft = 0;
      updated.inStock = false;
      await updated.save();
    }

    reservations.push({
      productId: need.productId,
      quantity: need.quantity,
      tracked: true,
      name: product.name,
    });
  }

  return reservations;
}

async function quoteCheckoutForDevice(deviceId, cart, couponCode = '') {
  const resolvedCart = cart || (await getOrCreateCart(deviceId));
  if (!resolvedCart.items.length) {
    throw new AppError('Cart is empty', 400);
  }

  assertCartLinesOrderable(resolvedCart.items);
  await assertEnquiryLinesApproved(deviceId, resolvedCart.items);
  await assertNoPendingPriceBids(deviceId, resolvedCart.items);
  await applyAuthoritativePrices(deviceId, resolvedCart.items);

  const lines = buildCheckoutLines(resolvedCart.items);
  const subtotal = lines.reduce((sum, row) => sum + row.lineTotal, 0);
  const itemCount = lines.reduce((sum, row) => sum + row.quantity, 0);
  const chargeQuote = await resolveCheckoutFees(lines, {
    customerMobile: resolvedCart.customerMobile,
    deviceId,
  });
  const {
    charges,
    platformFee,
    otherCharges,
    totalCharges,
  } = chargeQuote;

  const coupon = await resolveCouponForCheckout(couponCode, subtotal, {
    customerId: resolvedCart.customerId,
    deviceId,
  });
  const couponDiscount = coupon ? coupon.discountAmount : 0;
  const totalAmount = Math.max(0, subtotal - couponDiscount) + totalCharges;

  return {
    cart: resolvedCart,
    lines,
    subtotal,
    itemCount,
    platformFee,
    otherCharges,
    charges,
    coupon,
    couponCode: coupon ? coupon.code : '',
    couponDiscount,
    totalAmount,
    freeDelivery: chargeQuote.freeDelivery,
    freeDeliveryMinSubtotal: chargeQuote.freeDeliveryMinSubtotal,
    freeDeliveryMinItems: chargeQuote.freeDeliveryMinItems,
    deliveryWaivedReason: chargeQuote.deliveryWaivedReason,
    freeDeliveryItemsRemaining: chargeQuote.freeDeliveryItemsRemaining,
    firstOrdersFreeRemaining: chargeQuote.firstOrdersFreeRemaining,
  };
}

async function assertUpiPaymentMatchesTotal({
  deviceId,
  paymentMethod,
  paymentTransactionId,
  totalAmount,
}) {
  if (paymentMethod !== 'upi') return;

  const txn = String(paymentTransactionId || '').trim();
  if (!txn) {
    throw new AppError('UPI transaction id is required for UPI checkout', 400);
  }

  const row = await UpiPaymentRequest.findOne({
    transactionId: txn,
    deviceId: String(deviceId || '').trim(),
  });
  if (!row) {
    throw new AppError('UPI payment request not found. Start payment again.', 404);
  }

  const paidAmount = Math.round(Number(row.amountInr) || 0);
  const expectedTotal = Math.round(Number(totalAmount) || 0);
  if (paidAmount !== expectedTotal) {
    throw new AppError(
      `UPI amount (₹${paidAmount}) does not match order total (₹${expectedTotal}). Restart payment.`,
      400
    );
  }

  // Customer must confirm after returning from UPI app (honor-system until PSP).
  // Do not allow checkout on a bare "opened" request.
  if (!['customer_confirmed', 'paid'].includes(row.status)) {
    throw new AppError(
      'Confirm UPI payment in the app after paying, then place the order.',
      400
    );
  }

  // Block txn reuse — already linked to an order (or terminal status).
  if (row.cartOrderId) {
    throw new AppError(
      'This UPI payment is already linked to an order. Start a new payment if needed.',
      409
    );
  }
  if (['failed', 'expired'].includes(row.status)) {
    throw new AppError(
      'This UPI payment can no longer be used. Start payment again.',
      400
    );
  }

  return row;
}

async function checkoutCart({
  deviceId,
  customerName,
  customerMobile,
  market,
  note,
  paymentMethod,
  paymentStatus: _clientPaymentStatus,
  paymentDetail,
  paymentTransactionId,
  deliveryAddress,
  platformFee,
  otherCharges,
  couponCode,
}) {
  void _clientPaymentStatus;
  const cart = await getOrCreateCart(deviceId);

  if (customerName != null) {
    cart.customerName =
      String(customerName).trim().slice(0, 80) || cart.customerName;
  }
  if (customerMobile != null) {
    const raw = String(customerMobile).trim();
    cart.customerMobile = raw
      ? requireIndianMobile(raw)
      : '';
  }
  if (market != null) {
    cart.market = String(market).trim().slice(0, 80) || cart.market;
  }

  const checkoutMobile = requireIndianMobile(
    cart.customerMobile || customerMobile || ''
  );
  cart.customerMobile = checkoutMobile;

  const quote = await quoteCheckoutForDevice(deviceId, cart, couponCode);
  const {
    lines,
    subtotal,
    itemCount,
    platformFee: resolvedPlatformFee,
    otherCharges: resolvedOtherCharges,
    charges,
    coupon,
    couponDiscount,
    totalAmount,
  } = quote;

  const allowedPaymentMethods = ['cod', 'upi', 'card'];
  const resolvedPaymentMethod = allowedPaymentMethods.includes(paymentMethod)
    ? paymentMethod
    : 'cod';

  const hasEnquiryLine = lines.some((row) =>
    /^enquiry-/i.test(String(row.productId || ''))
  );
  if (hasEnquiryLine && resolvedPaymentMethod !== 'upi') {
    throw new AppError(
      'Enquiry products require UPI payment. Cash on Delivery is not available for enquiry orders.',
      400
    );
  }

  // Never trust client-claimed "paid" / "failed" without admin or PSP verify.
  let resolvedPaymentStatus = 'cod';
  if (resolvedPaymentMethod === 'cod') {
    resolvedPaymentStatus = 'cod';
  } else {
    // UPI / card always start as pending until admin verifies.
    resolvedPaymentStatus = 'pending';
  }

  await assertUpiPaymentMatchesTotal({
    deviceId,
    paymentMethod: resolvedPaymentMethod,
    paymentTransactionId,
    totalAmount,
  });

  // Atomic stock reserve — blocks out-of-stock / race oversell.
  const stockReservations = await reserveStockForCheckout(lines);

  let order;
  try {
    order = await CartOrder.create({
    orderNumber: await generateOrderNumber(),
    deviceId: cart.deviceId,
      customerId: cart.customerId || undefined,
    customerName: cart.customerName || 'Customer',
    customerMobile: cart.customerMobile || '',
    market: cart.market || 'Aminabad',
    items: lines,
    subtotal,
      platformFee: resolvedPlatformFee,
      otherCharges: resolvedOtherCharges,
      chargeBreakdown: charges,
      couponCode: coupon ? coupon.code : '',
      couponDiscount: couponDiscount || 0,
      totalAmount,
    itemCount,
    status: 'placed',
      statusTimestamps: {
        placedAt: new Date(),
      },
      statusUpdatedBy: {
        role: 'system',
        id: '',
        name: 'checkout',
        at: new Date(),
      },
      paymentMethod: resolvedPaymentMethod,
      paymentStatus: resolvedPaymentStatus,
      paymentDetail: String(paymentDetail || '').trim().slice(0, 120),
      paymentTransactionId: String(paymentTransactionId || '')
        .trim()
        .slice(0, 80),
      deliveryAddress: String(deliveryAddress || '').trim().slice(0, 400),
    note: String(note || '').trim().slice(0, 500),
    source: 'customer_app',
      stockReservations: stockReservations.map((row) => ({
        productId: String(row.productId),
        quantity: row.quantity,
        tracked: row.tracked === true,
        name: row.name || '',
      })),
      stockRestoredAt: null,
      vendorDispatches: buildInitialVendorDispatches(lines),
    });

    if (
      resolvedPaymentMethod === 'upi' &&
      String(paymentTransactionId || '').trim()
    ) {
      await UpiPaymentRequest.findOneAndUpdate(
        {
          transactionId: String(paymentTransactionId).trim(),
          deviceId: String(deviceId || '').trim(),
        },
        { cartOrderId: order._id }
      );
    }
  } catch (error) {
    await restoreReservedStock(stockReservations);
    throw error;
  }

  if (coupon?.couponId) {
    try {
      await incrementCouponUsage(coupon.couponId, {
        customerId: cart.customerId,
        deviceId: cart.deviceId,
        orderId: order._id.toString(),
      });
    } catch (_) {
      // Order already placed — usage count miss is non-fatal.
    }
  }

  cart.items = [];
  await cart.save();

  return {
    order: order.toPublicJSON(),
    cart: cart.toPublicJSON(),
  };
}

async function listCartOrders({
  status,
  limit = 50,
  deviceId,
  month,
  year,
  paymentMethod,
} = {}) {
  const filter = {};
  if (status) filter.status = status;
  if (deviceId) filter.deviceId = String(deviceId).trim();
  if (paymentMethod) {
    filter.paymentMethod = String(paymentMethod).trim().toLowerCase();
  }

  const monthKey = String(month || '').trim();
  const yearKey = String(year || '').trim();

  if (/^\d{4}-\d{2}$/.test(monthKey)) {
    const [y, monthNum] = monthKey.split('-').map(Number);
    filter.createdAt = {
      $gte: new Date(y, monthNum - 1, 1),
      $lt: new Date(y, monthNum, 1),
    };
  } else if (/^\d{4}$/.test(yearKey)) {
    const y = Number(yearKey);
    filter.createdAt = {
      $gte: new Date(y, 0, 1),
      $lt: new Date(y + 1, 0, 1),
    };
  }

  const maxLimit = filter.createdAt ? 5000 : 100;
  const take = Math.min(maxLimit, Math.max(1, Number(limit) || 50));

  const [orders, total] = await Promise.all([
    CartOrder.find(filter).sort({ createdAt: -1 }).limit(take),
    CartOrder.countDocuments(filter),
  ]);

  const enriched = await enrichCartOrdersWithPartyContacts(orders);

  return {
    orders: enriched,
    total,
  };
}

async function enrichCartOrdersWithPartyContacts(orders = []) {
  const Vendor = require('../models/Vendor');
  const mongoose = require('mongoose');

  const vendorIdSet = new Set();
  const riderIdSet = new Set();

  for (const order of orders) {
    for (const item of order.items || []) {
      const vendorId = String(item.vendorId || '').trim();
      if (vendorId && mongoose.Types.ObjectId.isValid(vendorId)) {
        vendorIdSet.add(vendorId);
      }
    }
    const riderId = order.assignedRiderId
      ? String(order.assignedRiderId)
      : '';
    if (riderId && mongoose.Types.ObjectId.isValid(riderId)) {
      riderIdSet.add(riderId);
    }
  }

  const vendorIds = [...vendorIdSet].map(
    (id) => new mongoose.Types.ObjectId(id)
  );
  const riderIds = [...riderIdSet].map(
    (id) => new mongoose.Types.ObjectId(id)
  );

  const [vendors, riders] = await Promise.all([
    vendorIds.length
      ? Vendor.find({ _id: { $in: vendorIds } })
          .select('shopName ownerName mobile location market shopId')
          .lean()
      : Promise.resolve([]),
    riderIds.length
      ? mongoose.connection.db
          .collection('riders')
          .find({ _id: { $in: riderIds } })
          .project({ fullName: 1, phone: 1 })
          .toArray()
      : Promise.resolve([]),
  ]);

  const vendorById = new Map(
    vendors.map((row) => [String(row._id), row])
  );
  const riderById = new Map(
    riders.map((row) => [String(row._id), row])
  );

  return orders.map((order) => {
    const json = order.toPublicJSON();
    const seenVendors = new Set();
    const vendorContacts = [];

    for (const item of order.items || []) {
      const vendorId = String(item.vendorId || '').trim();
      if (!vendorId || seenVendors.has(vendorId)) continue;
      seenVendors.add(vendorId);

      const vendor = vendorById.get(vendorId);
      const shopName =
        vendor?.shopName ||
        String(item.shopName || '').trim() ||
        'Shop';
      const addressParts = [
        vendor?.location,
        vendor?.market || order.market,
      ].filter((part) => String(part || '').trim());

      vendorContacts.push({
        vendorId,
        shopId: vendor?.shopId || String(item.shopId || '').trim(),
        shopName,
        ownerName: vendor?.ownerName || '',
        mobile:
          vendor?.mobile ||
          (seenVendors.size === 1 ? order.vendorPhone || '' : '') ||
          '',
        address:
          addressParts.join(', ') ||
          order.vendorAddress ||
          order.market ||
          '',
      });
    }

    if (vendorContacts.length === 0 && (order.vendorPhone || order.vendorAddress)) {
      vendorContacts.push({
        vendorId: '',
        shopId: '',
        shopName: 'Vendor',
        ownerName: '',
        mobile: order.vendorPhone || '',
        address: order.vendorAddress || order.market || '',
      });
    }

    const riderId = order.assignedRiderId
      ? String(order.assignedRiderId)
      : '';
    const rider = riderId ? riderById.get(riderId) : null;

    const pickupLocation =
      order.vendorAddress ||
      vendorContacts.map((row) => row.address).filter(Boolean)[0] ||
      order.market ||
      json.pickupArea ||
      '';

    return {
      ...json,
      assignedRiderPhone:
        rider?.phone || json.assignedRiderPhone || '',
      partyContacts: {
        customer: {
          name: json.customerName || 'Customer',
          mobile: json.customerMobile || '',
          address: json.deliveryAddress || '',
        },
        vendors: vendorContacts,
        rider: {
          name:
            rider?.fullName ||
            json.assignedRiderName ||
            (riderId ? 'Rider' : ''),
          mobile: rider?.phone || json.assignedRiderPhone || '',
          id: riderId || null,
        },
        pickupLocation,
        deliveryLocation: json.deliveryAddress || json.dropArea || '',
      },
    };
  });
}

async function listCartOrdersByDevice(deviceId) {
  const id = String(deviceId || '').trim();
  if (!id || id.length < 8) {
    throw new AppError('Valid deviceId is required', 400);
  }
  const result = await listCartOrders({ deviceId: id, limit: 100 });
  return result.orders;
}

const DEFAULT_PAYMENT_FAIL_CANCEL_REASON =
  'Payment could not be verified. Order has been cancelled by Lane Cart.';

function groupItemsByVendor(items = []) {
  const map = new Map();
  for (const item of items) {
    const vendorId = String(item.vendorId || '').trim();
    if (!vendorId) continue;
    if (!map.has(vendorId)) {
      map.set(vendorId, {
        vendorId,
        shopId: String(item.shopId || '').trim(),
        shopName: String(item.shopName || 'Shop').trim() || 'Shop',
        lineItemCount: 0,
        subtotalInr: 0,
      });
    }
    const row = map.get(vendorId);
    row.lineItemCount += Number(item.quantity) || 0;
    row.subtotalInr += Number(item.lineTotal) || 0;
    if (!row.shopId && item.shopId) row.shopId = String(item.shopId).trim();
    if (item.shopName) row.shopName = String(item.shopName).trim();
  }
  return [...map.values()].map((row) => ({
    ...row,
    subtotalInr: Math.round(row.subtotalInr),
  }));
}

function buildInitialVendorDispatches(items = []) {
  return groupItemsByVendor(items).map((group) => ({
    vendorId: group.vendorId,
    shopId: group.shopId,
    shopName: group.shopName,
    lineItemCount: group.lineItemCount,
    subtotalInr: group.subtotalInr,
    status: 'pending',
    sentAt: null,
    sentBy: { role: '', id: '', name: '' },
    channel: 'in_app',
    acknowledgedAt: null,
  }));
}

function ensureVendorDispatches(order) {
  const groups = groupItemsByVendor(order.items || []);
  if (!Array.isArray(order.vendorDispatches)) {
    order.vendorDispatches = [];
  }
  for (const group of groups) {
    const existing = order.vendorDispatches.find(
      (row) => String(row.vendorId) === group.vendorId
    );
    if (existing) {
      existing.shopId = group.shopId || existing.shopId;
      existing.shopName = group.shopName || existing.shopName;
      existing.lineItemCount = group.lineItemCount;
      existing.subtotalInr = group.subtotalInr;
      continue;
    }
    order.vendorDispatches.push({
      vendorId: group.vendorId,
      shopId: group.shopId,
      shopName: group.shopName,
      lineItemCount: group.lineItemCount,
      subtotalInr: group.subtotalInr,
      status: 'pending',
      sentAt: null,
      sentBy: { role: '', id: '', name: '' },
      channel: 'in_app',
      acknowledgedAt: null,
    });
  }
  order.markModified('vendorDispatches');
}

async function sendCartOrderToVendor({
  orderId,
  vendorIds,
  channel = 'in_app',
  force = false,
  actor,
}) {
  const order = await CartOrder.findById(orderId);
  if (!order) {
    throw new AppError('Order not found', 404);
  }
  if (order.status === 'cancelled') {
    throw new AppError('Cancelled orders cannot be sent to vendor', 400);
  }
  if (order.status === 'delivered') {
    throw new AppError('Delivered orders cannot be sent to vendor', 400);
  }
  if (
    order.paymentMethod === 'upi' &&
    order.paymentStatus === 'pending' &&
    !force
  ) {
    throw new AppError(
      'Verify UPI payment before sending to vendor',
      400
    );
  }

  const groups = groupItemsByVendor(order.items || []);
  if (!groups.length) {
    throw new AppError('Order has no vendor-linked items', 400);
  }

  ensureVendorDispatches(order);

  const targetVendorIds = Array.isArray(vendorIds) && vendorIds.length
    ? vendorIds.map((id) => String(id).trim()).filter(Boolean)
    : groups.map((group) => group.vendorId);

  const now = new Date();
  const actorPayload = {
    role: String(actor?.role || 'admin').trim(),
    id: String(actor?.id || '').trim(),
    name: String(actor?.name || 'Admin').trim(),
  };

  const sentVendorIds = [];
  for (const vendorId of targetVendorIds) {
    const group = groups.find((row) => row.vendorId === vendorId);
    if (!group) {
      throw new AppError(`Vendor ${vendorId} is not linked to this order`, 400);
    }
    const dispatch = order.vendorDispatches.find(
      (row) => String(row.vendorId) === vendorId
    );
    if (!dispatch) {
      throw new AppError(`Vendor ${vendorId} is not linked to this order`, 400);
    }
    dispatch.status = 'sent';
    dispatch.sentAt = now;
    dispatch.sentBy = actorPayload;
    dispatch.channel = channel;
    dispatch.shopId = group.shopId;
    dispatch.shopName = group.shopName;
    dispatch.lineItemCount = group.lineItemCount;
    dispatch.subtotalInr = group.subtotalInr;
    sentVendorIds.push(vendorId);
  }

  order.markModified('vendorDispatches');
  await order.save();

  const vendors = await Vendor.find({ _id: { $in: sentVendorIds } }).select(
    'shopName ownerName mobile shopId'
  );

  return {
    order: order.toPublicJSON(),
    sentVendorIds,
    vendors: vendors.map((vendor) => ({
      id: vendor._id.toString(),
      shopName: vendor.shopName || '',
      ownerName: vendor.ownerName || '',
      mobile: vendor.mobile || '',
      shopId: vendor.shopId || '',
    })),
  };
}

async function updateCartOrderStatus({ orderId, status, cancelReason, actor }) {
  const allowed = [
    'placed',
    'confirming',
    'out_for_delivery',
    'delivered',
    'cancelled',
  ];
  if (!allowed.includes(status)) {
    throw new AppError('Invalid order status', 400);
  }

  const order = await CartOrder.findById(orderId);
  if (!order) {
    throw new AppError('Order not found', 404);
  }

  order.status = status;
  if (status === 'cancelled') {
    const reason = String(cancelReason || '').trim().slice(0, 400);
    order.cancelReason =
      reason ||
      order.cancelReason ||
      'Order cancelled by Lane Cart.';
  }
  if (typeof order.stampStatus === 'function') {
    order.stampStatus(status, actor || { role: 'admin' });
  }

  // Open rider pool only when Out for delivery (not during packing).
  if (status === 'out_for_delivery' && !order.assignedRiderId) {
    order.deliveryOfferOpen = true;
    await stampVendorPickupFromOrderItems(order);
  }
  if (status === 'confirming' && !order.assignedRiderId) {
    order.deliveryOfferOpen = false;
  }
  if (status === 'delivered' || status === 'cancelled') {
    order.deliveryOfferOpen = false;
  }

  await order.save();

  if (status === 'cancelled') {
    await restoreStockForCancelledOrder(order);
    const refreshed = await CartOrder.findById(orderId);
    return (refreshed || order).toPublicJSON();
  }

  return order.toPublicJSON();
}

async function syncLinkedUpiRequestFromOrder(order, paymentStatus) {
  if (!order || order.paymentMethod !== 'upi') return;

  const filter = {
    $or: [
      ...(order.paymentTransactionId
        ? [{ transactionId: String(order.paymentTransactionId).trim() }]
        : []),
      { cartOrderId: order._id },
    ],
  };

  const row = await UpiPaymentRequest.findOne(filter);
  if (!row) return;

  if (paymentStatus === 'paid' || paymentStatus === 'failed') {
    row.status = paymentStatus;
  } else if (paymentStatus === 'pending' && row.status === 'paid') {
    // Do not regress paid → pending from cart-orders alone.
    return;
  } else if (paymentStatus === 'pending') {
    row.status = 'customer_confirmed';
  }

  if (!row.cartOrderId) {
    row.cartOrderId = order._id;
  }
  await row.save();
}

async function updateCartOrderPaymentStatus({
  orderId,
  paymentStatus,
  cancelReason,
  actor,
}) {
  const allowed = ['cod', 'pending', 'paid', 'failed'];
  if (!allowed.includes(paymentStatus)) {
    throw new AppError('Invalid payment status', 400);
  }

  const order = await CartOrder.findById(orderId);
  if (!order) {
    throw new AppError('Order not found', 404);
  }

  order.paymentStatus = paymentStatus;

  // Failed UPI/payment → auto-cancel so customer tracking shows cancelled + note.
  if (paymentStatus === 'failed') {
    order.status = 'cancelled';
    const reason = String(cancelReason || '').trim().slice(0, 400);
    order.cancelReason =
      reason ||
      order.cancelReason ||
      DEFAULT_PAYMENT_FAIL_CANCEL_REASON;
    if (typeof order.stampStatus === 'function') {
      order.stampStatus('cancelled', actor || { role: 'admin' });
    }
  }

  await order.save();
  await syncLinkedUpiRequestFromOrder(order, paymentStatus);

  if (paymentStatus === 'failed') {
    await restoreStockForCancelledOrder(order);
    const refreshed = await CartOrder.findById(orderId);
    return (refreshed || order).toPublicJSON();
  }

  return order.toPublicJSON();
}

module.exports = {
  getCartByDevice,
  replaceCart,
  addCartItem,
  updateCartItemQuantity,
  removeCartItem,
  clearCart,
  quoteCheckoutForDevice,
  checkoutCart,
  listCartOrders,
  listCartOrdersByDevice,
  updateCartOrderStatus,
  updateCartOrderPaymentStatus,
  sendCartOrderToVendor,
  restoreStockForCancelledOrder,
};
