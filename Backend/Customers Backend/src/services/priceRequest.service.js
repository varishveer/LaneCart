const PriceRequest = require('../models/PriceRequest');
const Product = require('../models/Product');
const Cart = require('../models/Cart');
const AppError = require('../utils/AppError');

const MAX_BID_ATTEMPTS = PriceRequest.MAX_BID_ATTEMPTS || 3;
const LOCK_HOURS =
  PriceRequest.LOCK_HOURS_AFTER_MAX_REJECTS || 24;
const ACCEPTED_PRICE_HOURS = PriceRequest.ACCEPTED_PRICE_HOURS || 24;

const REJECT_HINT = 'Increasing price may help you';
const MAX_BIDS_MESSAGE =
  'You have used all 3 bid chances on this product. Buy at the average listed price for the next 24 hours.';

async function generateRequestNumber() {
  const count = await PriceRequest.countDocuments();
  return `PR-${String(count + 1).padStart(5, '0')}`;
}

function requireDeviceId(value) {
  const deviceId = String(value || '').trim();
  if (!deviceId || deviceId.length < 8) {
    throw new AppError('Valid deviceId is required', 400);
  }
  return deviceId;
}

function bargainBoundsFromListed(listedPrice) {
  const listed = Math.max(1, Math.round(Number(listedPrice) || 0));
  const minPrice = Math.max(1, Math.round(listed * 0.8));
  const maxPrice = Math.max(minPrice, Math.round(listed * 1.2));
  return { listed, minPrice, maxPrice };
}

function bargainBoundsFromProduct(product, listedFallback) {
  const listed = Math.max(
    1,
    Math.round(Number(product?.price ?? listedFallback) || 0)
  );
  const hasMin = product?.minPrice != null && Number(product.minPrice) > 0;
  const hasMax = product?.maxPrice != null && Number(product.maxPrice) > 0;

  if (!hasMin && !hasMax) {
    return bargainBoundsFromListed(listed);
  }

  let minPrice = hasMin
    ? Math.max(1, Math.round(Number(product.minPrice)))
    : Math.max(1, Math.round(listed * 0.8));
  let maxPrice = hasMax
    ? Math.max(1, Math.round(Number(product.maxPrice)))
    : Math.max(listed, Math.round(listed * 1.2));

  minPrice = Math.min(minPrice, listed);
  maxPrice = Math.max(maxPrice, listed);
  return { listed, minPrice, maxPrice };
}

function bargainBounds(listedPrice) {
  return bargainBoundsFromListed(listedPrice);
}

function lockMessage(lockedUntil) {
  const until = lockedUntil ? new Date(lockedUntil) : null;
  if (!until) return MAX_BIDS_MESSAGE;
  return `${MAX_BIDS_MESSAGE} You can bid again after ${until.toLocaleString('en-IN')}.`;
}

async function findActiveThread(deviceId, productId) {
  return PriceRequest.findOne({
    deviceId,
    productId,
    status: { $nin: ['cancelled'] },
  }).sort({ updatedAt: -1 });
}

function maybeUnlockExpired(row) {
  if (!row) return false;
  if (row.lockedUntil && new Date(row.lockedUntil).getTime() <= Date.now()) {
    row.lockedUntil = null;
    row.rejectCount = 0;
    // Schema requires bidAttempt >= 1; 0 caused admin list ValidationError.
    row.bidAttempt = 1;
    row.status = 'expired';
    row.customerMessage =
      'Your 24-hour lock ended. You can bid on this product again (3 chances).';
    return true;
  }
  return false;
}

async function saveIfDirty(row) {
  if (!row || !refreshThreadTimers(row)) return false;
  try {
    await row.save();
    return true;
  } catch (err) {
    // Never let a single bad row break admin/customer list endpoints.
    console.error(
      '[priceRequest] refresh save failed',
      row._id?.toString?.(),
      err.message
    );
    return false;
  }
}

function maybeExpireAccepted(row) {
  if (!row) return false;
  if (row.status !== 'accepted') return false;
  if (!row.acceptedUntil) {
    // Legacy accepted rows without window → grant 24h from updatedAt/acceptedAt
    const base = row.acceptedAt || row.updatedAt || new Date();
    const until = new Date(base);
    until.setHours(until.getHours() + ACCEPTED_PRICE_HOURS);
    row.acceptedAt = row.acceptedAt || base;
    row.acceptedUntil = until;
    row.acceptedPrice =
      row.acceptedPrice != null ? row.acceptedPrice : row.requestedPrice;
    if (until.getTime() > Date.now()) return true; // needs save, still active
  }
  if (new Date(row.acceptedUntil).getTime() > Date.now()) return false;
  row.status = 'expired';
  row.customerMessage =
    'Your approved offer expired after 24 hours. You can bid again or buy at listed price.';
  return true;
}

function refreshThreadTimers(row) {
  if (!row) return false;
  let dirty = maybeUnlockExpired(row);
  dirty = maybeExpireAccepted(row) || dirty;
  return dirty;
}

async function getBidSummary(deviceId, productId) {
  const id = requireDeviceId(deviceId);
  const pid = String(productId || '').trim();
  let row = await findActiveThread(id, pid);
  if (row) await saveIfDirty(row);

  if (!row) {
    return {
      rejectedCount: 0,
      rejectCount: 0,
      bidsUsed: 0,
      bidsRemaining: MAX_BID_ATTEMPTS,
      maxBidAttempts: MAX_BID_ATTEMPTS,
      lockedToListed: false,
      lockedUntil: null,
      pending: null,
      accepted: null,
      latest: null,
    };
  }
  const json = row.toPublicJSON();
  return {
    rejectedCount: json.rejectCount,
    rejectCount: json.rejectCount,
    bidsUsed: json.rejectCount + (json.status === 'pending' ? 1 : 0),
    bidsRemaining: json.bidsRemaining,
    maxBidAttempts: MAX_BID_ATTEMPTS,
    lockedToListed: json.lockedToListed,
    lockedUntil: json.lockedUntil,
    pending: json.status === 'pending' ? json : null,
    accepted: json.status === 'accepted' ? json : null,
    latest: json,
  };
}

async function createPriceRequest(payload = {}) {
  const deviceId = requireDeviceId(payload.deviceId);
  const productId = String(payload.productId || '').trim();
  const vendorId = String(payload.vendorId || '').trim();
  const productName = String(payload.productName || '').trim();
  const listedPrice = Math.round(Number(payload.listedPrice) || 0);
  const requestedPrice = Math.round(Number(payload.requestedPrice) || 0);
  const quantity = Math.min(
    99,
    Math.max(1, Math.round(Number(payload.quantity) || 1))
  );

  if (!productId) throw new AppError('productId is required', 400);
  if (!vendorId) throw new AppError('vendorId is required', 400);
  if (!productName) throw new AppError('productName is required', 400);
  if (listedPrice <= 0) throw new AppError('listedPrice is required', 400);

  let product = null;
  try {
    product = await Product.findById(productId).lean();
  } catch (_) {
    product = null;
  }

  const { listed, minPrice, maxPrice } = product
    ? bargainBoundsFromProduct(product, listedPrice)
    : bargainBoundsFromListed(listedPrice);

  if (requestedPrice < minPrice || requestedPrice > maxPrice) {
    throw new AppError(
      `Requested price must be between ₹${minPrice} and ₹${maxPrice}`,
      400
    );
  }
  // Only the exact vendor minimum needs admin approval.
  // Any higher slider price (including below average) checks out directly.
  if (requestedPrice !== minPrice || minPrice >= listed) {
    throw new AppError(
      `Only the vendor minimum price (₹${minPrice}) needs a request. Higher prices checkout directly — add to cart and place order.`,
      400
    );
  }

  let row = await findActiveThread(deviceId, productId);
  if (row) await saveIfDirty(row);

  if (row && row.isLockedNow()) {
    throw new AppError(lockMessage(row.lockedUntil), 400);
  }

  const contactName =
    String(payload.customerName || row?.customerName || 'Customer')
      .trim()
      .slice(0, 80) || 'Customer';
  const contactMobile = String(
    payload.customerMobile || row?.customerMobile || ''
  )
    .trim()
    .slice(0, 20);

  // Approved offer still valid for 24h — no new bid needed
  if (row && row.isAcceptedPriceActive()) {
    const approved =
      row.acceptedPrice != null ? row.acceptedPrice : row.requestedPrice;
    throw new AppError(
      `Approved offer ₹${approved} is still valid until ${new Date(
        row.acceptedUntil
      ).toLocaleString('en-IN')}. Add to cart at that price — no new bid needed.`,
      400
    );
  }

  // Same request thread: update price while pending (no new attempt / number)
  if (row && row.status === 'pending') {
    row.requestedPrice = requestedPrice;
    row.quantity = quantity;
    row.listedPrice = listed;
    row.minPrice = minPrice;
    row.maxPrice = maxPrice;
    row.customerName = contactName;
    row.customerMobile = contactMobile;
    row.customerMessage = '';
    row.productName = productName.slice(0, 160);
    row.imageUrl = String(payload.imageUrl || row.imageUrl || '')
      .trim()
      .slice(0, 500);
    const last = row.bidHistory?.[row.bidHistory.length - 1];
    if (last && last.status === 'submitted' && last.attempt === row.bidAttempt) {
      last.price = requestedPrice;
      last.at = new Date();
    }
    await row.save();
    return row.toPublicJSON();
  }

  // Accepted offer expired → allow rebid on same request number
  if (row && row.status === 'accepted' && !row.isAcceptedPriceActive()) {
    row.status = 'expired';
  }

  // Rebid after reject / expired on SAME request number
  if (row && (row.status === 'rejected' || row.status === 'expired')) {
    const rejectCount = Math.max(0, Number(row.rejectCount) || 0);
    if (rejectCount >= MAX_BID_ATTEMPTS && row.isLockedNow()) {
      throw new AppError(lockMessage(row.lockedUntil), 400);
    }
    if (rejectCount >= MAX_BID_ATTEMPTS && !row.isLockedNow()) {
      row.rejectCount = 0;
    }
    row.bidAttempt = Math.max(1, Math.min(MAX_BID_ATTEMPTS, rejectCount + 1));
    if (row.status === 'expired' && rejectCount === 0) {
      row.bidAttempt = 1;
    }
    row.requestedPrice = requestedPrice;
    row.quantity = quantity;
    row.listedPrice = listed;
    row.minPrice = minPrice;
    row.maxPrice = maxPrice;
    row.status = 'pending';
    row.customerMessage = '';
    row.adminNote = '';
    row.acceptedAt = null;
    row.acceptedUntil = null;
    row.acceptedPrice = null;
    row.customerName = contactName;
    row.customerMobile = contactMobile;
    row.productName = productName.slice(0, 160);
    row.imageUrl = String(payload.imageUrl || row.imageUrl || '')
      .trim()
      .slice(0, 500);
    row.bidHistory = row.bidHistory || [];
    row.bidHistory.push({
      attempt: row.bidAttempt,
      price: requestedPrice,
      status: 'submitted',
      at: new Date(),
      note: `Bid ${row.bidAttempt} of ${MAX_BID_ATTEMPTS}`,
    });
    await row.save();
    return row.toPublicJSON();
  }

  if (row && row.status === 'accepted') {
    throw new AppError(
      'This product offer was already approved. Add to cart at the approved price.',
      400
    );
  }

  if (row && row.status === 'locked') {
    throw new AppError(lockMessage(row.lockedUntil), 400);
  }

  // Fresh thread for this user + product
  const bidAttempt = 1;
  row = await PriceRequest.create({
    requestNumber: await generateRequestNumber(),
    deviceId,
    productId,
    vendorId,
    shopId: String(payload.shopId || '').trim().slice(0, 80),
    productName: productName.slice(0, 160),
    imageUrl: String(payload.imageUrl || '').trim().slice(0, 500),
    listedPrice: listed,
    requestedPrice,
    minPrice,
    maxPrice,
    quantity,
    bidAttempt,
    rejectCount: 0,
    bidHistory: [
      {
        attempt: 1,
        price: requestedPrice,
        status: 'submitted',
        at: new Date(),
        note: `Bid 1 of ${MAX_BID_ATTEMPTS}`,
      },
    ],
    lockedUntil: null,
    customerName: contactName,
    customerMobile: contactMobile,
    market:
      String(payload.market || 'Aminabad').trim().slice(0, 80) || 'Aminabad',
    status: 'pending',
    customerMessage: '',
  });

  return row.toPublicJSON();
}

async function listPriceRequestsByDevice(deviceId) {
  const id = requireDeviceId(deviceId);
  const rows = await PriceRequest.find({
    deviceId: id,
    status: { $nin: ['cancelled'] },
  }).sort({ updatedAt: -1 });

  for (const row of rows) {
    await saveIfDirty(row);
  }

  return rows.map((row) => row.toPublicJSON());
}

async function listPriceRequestsForAdmin({ status, limit = 100 } = {}) {
  const filter = { status: { $nin: ['cancelled'] } };
  if (status && status !== 'all') {
    filter.status = String(status);
  }
  const rows = await PriceRequest.find(filter)
    .sort({ updatedAt: -1 })
    .limit(Math.min(200, Math.max(1, Number(limit) || 100)));

  for (const row of rows) {
    await saveIfDirty(row);
  }

  return rows.map((row) => row.toPublicJSON());
}

async function listPriceRequestUsersForAdmin({ limit = 100 } = {}) {
  const rows = await PriceRequest.find({ status: { $nin: ['cancelled'] } })
    .sort({ updatedAt: -1 })
    .limit(Math.min(400, Math.max(1, Number(limit) || 100)));

  for (const row of rows) {
    await saveIfDirty(row);
  }

  const byDevice = new Map();
  for (const row of rows) {
    const key = row.deviceId;
    if (!byDevice.has(key)) {
      byDevice.set(key, []);
    }
    byDevice.get(key).push(row);
  }

  const deviceIds = [...byDevice.keys()];
  const carts = await Cart.find({ deviceId: { $in: deviceIds } }).lean();
  const cartByDevice = new Map(
    carts.map((cart) => [cart.deviceId, cart])
  );

  const users = [];
  for (const [deviceId, threadRows] of byDevice.entries()) {
    const jsonRows = threadRows.map((row) => row.toPublicJSON());
    const pendingRows = jsonRows.filter((r) => r.status === 'pending');
    const latest = jsonRows[0];
    const cart = cartByDevice.get(deviceId);
    const cartItems = Array.isArray(cart?.items) ? cart.items : [];
    const requestProductIds = new Set(jsonRows.map((r) => r.productId));

    users.push({
      deviceId,
      customerName: latest.customerName || cart?.customerName || 'Customer',
      customerMobile:
        latest.customerMobile || cart?.customerMobile || '',
      market: latest.market || cart?.market || 'Aminabad',
      pendingCount: pendingRows.length,
      requestCount: jsonRows.length,
      lockedCount: jsonRows.filter((r) => r.status === 'locked').length,
      acceptedCount: jsonRows.filter((r) => r.status === 'accepted').length,
      cartLineCount: cartItems.length,
      cartItemCount: cartItems.reduce(
        (sum, item) => sum + (item.quantity || 1),
        0
      ),
      cartProducts: cartItems.map((item) => ({
        productId: item.productId,
        name: item.name,
        price: item.price,
        quantity: item.quantity || 1,
        hasPriceRequest: requestProductIds.has(item.productId),
      })),
      requestProducts: jsonRows.map((r) => ({
        id: r.id,
        requestNumber: r.requestNumber,
        productId: r.productId,
        productName: r.productName,
        listedPrice: r.listedPrice,
        requestedPrice: r.requestedPrice,
        status: r.status,
        updatedAt: r.updatedAt,
      })),
      latestUpdatedAt: latest.updatedAt,
      requests: jsonRows,
    });
  }

  users.sort((a, b) => {
    if (b.pendingCount !== a.pendingCount) return b.pendingCount - a.pendingCount;
    return new Date(b.latestUpdatedAt) - new Date(a.latestUpdatedAt);
  });

  return users;
}

async function getPriceRequestUserForAdmin(deviceId) {
  const id = String(deviceId || '').trim();
  if (!id) throw new AppError('deviceId is required', 400);

  const rows = await PriceRequest.find({
    deviceId: id,
    status: { $nin: ['cancelled'] },
  }).sort({ updatedAt: -1 });

  for (const row of rows) {
    await saveIfDirty(row);
  }

  const cart = await Cart.findOne({ deviceId: id }).lean();
  const cartItems = Array.isArray(cart?.items) ? cart.items : [];
  const jsonRows = rows.map((row) => row.toPublicJSON());
  return {
    deviceId: id,
    customerName: jsonRows[0]?.customerName || cart?.customerName || 'Customer',
    customerMobile:
      jsonRows[0]?.customerMobile || cart?.customerMobile || '',
    market: jsonRows[0]?.market || cart?.market || 'Aminabad',
    pendingCount: jsonRows.filter((r) => r.status === 'pending').length,
    requestCount: jsonRows.length,
    lockedCount: jsonRows.filter((r) => r.status === 'locked').length,
    acceptedCount: jsonRows.filter((r) => r.status === 'accepted').length,
    cartLineCount: cartItems.length,
    cartItemCount: cartItems.reduce(
      (sum, item) => sum + (item.quantity || 1),
      0
    ),
    cartProducts: cartItems.map((item) => ({
      productId: item.productId,
      name: item.name,
      price: item.price,
      quantity: item.quantity || 1,
      hasPriceRequest: jsonRows.some((r) => r.productId === item.productId),
    })),
    requestProducts: jsonRows.map((r) => ({
      id: r.id,
      requestNumber: r.requestNumber,
      productId: r.productId,
      productName: r.productName,
      listedPrice: r.listedPrice,
      requestedPrice: r.requestedPrice,
      status: r.status,
      updatedAt: r.updatedAt,
    })),
    latestUpdatedAt: jsonRows[0]?.updatedAt || null,
    requests: jsonRows,
  };
}

async function updatePriceRequestForAdmin({
  requestId,
  status,
  adminNote,
  vendorNote,
}) {
  const row = await PriceRequest.findById(requestId);
  if (!row) throw new AppError('Price request not found', 404);
  if (row.status === 'cancelled') {
    throw new AppError('This price request was cancelled by the customer', 400);
  }
  if (row) await saveIfDirty(row);

  if (status) {
    const allowed = ['pending', 'accepted', 'rejected', 'expired', 'locked'];
    if (!allowed.includes(status)) {
      throw new AppError('Invalid status', 400);
    }

    if (status === 'accepted') {
      const until = new Date();
      until.setHours(until.getHours() + ACCEPTED_PRICE_HOURS);
      row.status = 'accepted';
      row.lockedUntil = null;
      row.acceptedAt = new Date();
      row.acceptedUntil = until;
      row.acceptedPrice = Math.round(Number(row.requestedPrice) || 0);
      row.customerMessage = `Offer approved at ₹${row.acceptedPrice}. Valid for 24 hours — reorder at this price without bidding.`;
      row.bidHistory = row.bidHistory || [];
      row.bidHistory.push({
        attempt: row.bidAttempt || 1,
        price: row.requestedPrice,
        status: 'accepted',
        at: new Date(),
        note: adminNote || 'Approved',
      });
    }

    if (status === 'rejected') {
      row.rejectCount = Math.min(
        MAX_BID_ATTEMPTS,
        Math.max(0, Number(row.rejectCount) || 0) + 1
      );
      row.acceptedAt = null;
      row.acceptedUntil = null;
      row.acceptedPrice = null;
      row.bidHistory = row.bidHistory || [];
      row.bidHistory.push({
        attempt: row.bidAttempt || row.rejectCount,
        price: row.requestedPrice,
        status: 'rejected',
        at: new Date(),
        note: adminNote || REJECT_HINT,
      });

      if (row.rejectCount >= MAX_BID_ATTEMPTS) {
        const until = new Date();
        until.setHours(until.getHours() + LOCK_HOURS);
        row.lockedUntil = until;
        row.status = 'locked';
        row.customerMessage = lockMessage(until);
      } else {
        row.status = 'rejected';
        row.customerMessage = REJECT_HINT;
      }
    }

    if (status === 'pending' || status === 'expired') {
      row.status = status;
    }
  }

  if (adminNote !== undefined) {
    row.adminNote = String(adminNote || '').trim().slice(0, 500);
    if (row.status === 'rejected' || row.status === 'locked') {
      if (!row.adminNote) row.adminNote = row.customerMessage;
    }
  } else if (row.status === 'rejected' || row.status === 'locked') {
    if (!row.adminNote) row.adminNote = row.customerMessage;
  }

  if (vendorNote !== undefined) {
    row.vendorNote = String(vendorNote || '').trim().slice(0, 500);
  }

  await row.save();
  return row.toPublicJSON();
}

async function withdrawPendingToListed({ deviceId, productId }) {
  const id = requireDeviceId(deviceId);
  const pid = String(productId || '').trim();
  if (!pid) throw new AppError('productId is required', 400);

  const row = await findActiveThread(id, pid);
  if (!row) {
    return { withdrawn: false, productId: pid };
  }
  await saveIfDirty(row);
  if (row.status !== 'pending') {
    return { withdrawn: false, request: row.toPublicJSON() };
  }

  if ((Number(row.rejectCount) || 0) > 0) {
    row.status = 'rejected';
    row.customerMessage = row.customerMessage || REJECT_HINT;
  } else {
    row.status = 'cancelled';
    row.customerMessage = 'Customer chose listed price';
  }
  await row.save();
  return { withdrawn: true, request: row.toPublicJSON() };
}

async function cancelPriceRequestsForProduct({ deviceId, productId }) {
  const id = requireDeviceId(deviceId);
  const pid = String(productId || '').trim();
  if (!pid) throw new AppError('productId is required', 400);

  const result = await PriceRequest.updateMany(
    {
      deviceId: id,
      productId: pid,
      status: { $in: ['pending', 'rejected'] },
    },
    {
      $set: {
        status: 'cancelled',
        customerMessage: 'Removed from cart',
      },
    }
  );

  return {
    cancelled: result.modifiedCount || 0,
    productId: pid,
  };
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

async function assertNoPendingPriceBids(deviceId, items = []) {
  const device = String(deviceId || '').trim();
  for (const item of items) {
    const productId = String(item.productId || '').trim();
    if (!productId || /^enquiry-/i.test(productId)) continue;

    let row = await findActiveThread(device, productId);
    if (row) await saveIfDirty(row);
    if (!row) continue;

    if (requiresListedOnly(row)) {
      const listed = Math.round(Number(row.listedPrice) || 0);
      const cartPrice = Math.round(Number(item.price) || 0);
      if (cartPrice !== listed) {
        throw new AppError(
          `3 bids were not approved for "${row.productName}". Delete it from cart or buy at average listed price (₹${listed}) before placing the order.`,
          400
        );
      }
      continue;
    }

    if (row.status === 'pending') {
      const cartPrice = Math.round(Number(item.price) || 0);
      const listed = Math.round(Number(row.listedPrice) || 0);
      const min = Math.round(Number(row.minPrice) || 0);
      // Above vendor minimum (or at/above listed) → allow checkout; clear pending.
      if ((min > 0 && cartPrice > min) || cartPrice >= listed) {
        if ((Number(row.rejectCount) || 0) > 0) {
          row.status = 'rejected';
          row.customerMessage = row.customerMessage || REJECT_HINT;
        } else {
          row.status = 'cancelled';
          row.customerMessage =
            cartPrice > listed
              ? 'Customer checked out above average listed price'
              : cartPrice > min && cartPrice < listed
                ? 'Customer checked out above vendor minimum'
                : 'Customer chose listed price';
        }
        await row.save();
        continue;
      }
      throw new AppError(
        `Waiting for price approval on "${row.productName}" (${row.requestNumber}). Order unlocks after Lane Cart accepts the offer.`,
        400
      );
    }

    if (row.status === 'rejected') {
      const cartPrice = Math.round(Number(item.price) || 0);
      const listed = Math.round(Number(row.listedPrice) || 0);
      const min = Math.round(Number(row.minPrice) || 0);
      if ((min > 0 && cartPrice > min) || cartPrice >= listed) {
        continue;
      }
      throw new AppError(
        `${row.customerMessage || REJECT_HINT} Update your bid in cart or buy at listed price.`,
        400
      );
    }

    if (row.status === 'accepted' && row.isAcceptedPriceActive()) {
      const approved = Math.round(
        Number(row.acceptedPrice ?? row.requestedPrice) || 0
      );
      if (approved > 0) {
        item.price = approved;
      }
    }
  }
}

module.exports = {
  MAX_BID_ATTEMPTS,
  LOCK_HOURS,
  ACCEPTED_PRICE_HOURS,
  REJECT_HINT,
  MAX_BIDS_MESSAGE,
  bargainBounds,
  bargainBoundsFromListed,
  bargainBoundsFromProduct,
  createPriceRequest,
  listPriceRequestsByDevice,
  listPriceRequestsForAdmin,
  listPriceRequestUsersForAdmin,
  getPriceRequestUserForAdmin,
  updatePriceRequestForAdmin,
  cancelPriceRequestsForProduct,
  withdrawPendingToListed,
  assertNoPendingPriceBids,
  getBidSummary,
};
