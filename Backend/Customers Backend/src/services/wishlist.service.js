const Wishlist = require('../models/Wishlist');
const AppError = require('../utils/AppError');
const { normalizeProductSnapshot } = require('../utils/productSnapshot');

async function getOrCreateWishlist(deviceId) {
  let wishlist = await Wishlist.findOne({ deviceId });
  if (!wishlist) {
    wishlist = await Wishlist.create({ deviceId, items: [] });
  }
  return wishlist;
}

async function getWishlistByDevice(deviceId) {
  const wishlist = await getOrCreateWishlist(String(deviceId || '').trim());
  return wishlist.toPublicJSON();
}

async function replaceWishlist({ deviceId, items }) {
  if (!Array.isArray(items)) {
    throw new AppError('items must be an array', 400);
  }

  const normalized = items.map(normalizeProductSnapshot);
  const seen = new Set();
  const unique = [];
  for (const item of normalized) {
    if (seen.has(item.productId)) continue;
    seen.add(item.productId);
    unique.push(item);
  }

  const wishlist = await getOrCreateWishlist(String(deviceId || '').trim());
  wishlist.items = unique;
  await wishlist.save();
  return wishlist.toPublicJSON();
}

async function addWishlistItem({ deviceId, item }) {
  const normalized = normalizeProductSnapshot(item);
  const wishlist = await getOrCreateWishlist(String(deviceId || '').trim());
  wishlist.items = wishlist.items.filter(
    (row) => row.productId !== normalized.productId
  );
  wishlist.items.unshift(normalized);
  await wishlist.save();
  return wishlist.toPublicJSON();
}

async function removeWishlistItem({ deviceId, productId }) {
  const id = String(productId || '').trim();
  if (!id) {
    throw new AppError('productId is required', 400);
  }

  const wishlist = await getOrCreateWishlist(String(deviceId || '').trim());
  wishlist.items = wishlist.items.filter((row) => row.productId !== id);
  await wishlist.save();
  return wishlist.toPublicJSON();
}

async function toggleWishlistItem({ deviceId, item }) {
  const normalized = normalizeProductSnapshot(item);
  const wishlist = await getOrCreateWishlist(String(deviceId || '').trim());
  const exists = wishlist.items.some(
    (row) => row.productId === normalized.productId
  );

  if (exists) {
    wishlist.items = wishlist.items.filter(
      (row) => row.productId !== normalized.productId
    );
  } else {
    wishlist.items = wishlist.items.filter(
      (row) => row.productId !== normalized.productId
    );
    wishlist.items.unshift(normalized);
  }

  await wishlist.save();
  return {
    wishlist: wishlist.toPublicJSON(),
    added: !exists,
  };
}

async function listAdminWishlists({ limit = 50 } = {}) {
  const capped = Math.min(200, Math.max(1, Number(limit) || 50));
  const rows = await Wishlist.find({})
    .sort({ updatedAt: -1 })
    .limit(capped);

  return rows.map((row) => ({
    id: row._id.toString(),
    deviceId: row.deviceId,
    count: (row.items || []).length,
    updatedAt: row.updatedAt,
    items: (row.items || []).slice(0, 5).map((item) => ({
      productId: item.productId,
      name: item.name,
      shopName: item.shopName,
      price: item.price,
    })),
  }));
}

module.exports = {
  getWishlistByDevice,
  replaceWishlist,
  addWishlistItem,
  removeWishlistItem,
  toggleWishlistItem,
  listAdminWishlists,
};
