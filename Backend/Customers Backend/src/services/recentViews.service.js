const RecentViews = require('../models/RecentViews');
const AppError = require('../utils/AppError');
const { normalizeProductSnapshot } = require('../utils/productSnapshot');

const MAX_ITEMS = 12;

async function getOrCreateRecentViews(deviceId) {
  let doc = await RecentViews.findOne({ deviceId });
  if (!doc) {
    doc = await RecentViews.create({ deviceId, items: [] });
  }
  return doc;
}

async function getRecentViewsByDevice(deviceId) {
  const doc = await getOrCreateRecentViews(String(deviceId || '').trim());
  return doc.toPublicJSON();
}

async function replaceRecentViews({ deviceId, items }) {
  if (!Array.isArray(items)) {
    throw new AppError('items must be an array', 400);
  }

  const normalized = items.slice(0, MAX_ITEMS).map(normalizeProductSnapshot);
  const seen = new Set();
  const unique = [];
  for (const item of normalized) {
    if (seen.has(item.productId)) continue;
    seen.add(item.productId);
    unique.push(item);
  }

  const doc = await getOrCreateRecentViews(String(deviceId || '').trim());
  doc.items = unique.slice(0, MAX_ITEMS);
  await doc.save();
  return doc.toPublicJSON();
}

async function addRecentView({ deviceId, item }) {
  const normalized = normalizeProductSnapshot(item);
  const doc = await getOrCreateRecentViews(String(deviceId || '').trim());
  doc.items = doc.items.filter((row) => row.productId !== normalized.productId);
  doc.items.unshift(normalized);
  if (doc.items.length > MAX_ITEMS) {
    doc.items = doc.items.slice(0, MAX_ITEMS);
  }
  await doc.save();
  return doc.toPublicJSON();
}

async function clearRecentViews(deviceId) {
  const doc = await getOrCreateRecentViews(String(deviceId || '').trim());
  doc.items = [];
  await doc.save();
  return doc.toPublicJSON();
}

module.exports = {
  getRecentViewsByDevice,
  replaceRecentViews,
  addRecentView,
  clearRecentViews,
};
