const CustomerAddresses = require('../models/CustomerAddresses');
const AppError = require('../utils/AppError');

const PLACE_TYPES = ['Home', 'Work', 'Other'];

function requireDeviceId(value) {
  const deviceId = String(value || '').trim();
  if (!deviceId || deviceId.length < 8) {
    throw new AppError('Valid deviceId is required', 400);
  }
  return deviceId;
}

function normalizePlaceType(raw) {
  const value = String(raw || '').trim();
  const hit = PLACE_TYPES.find(
    (option) => option.toLowerCase() === value.toLowerCase()
  );
  return hit || (value ? 'Other' : 'Home');
}

function normalizeAddress(raw = {}, { requireId = false } = {}) {
  const id = String(raw.id || '').trim();
  if (requireId && !id) {
    throw new AppError('Address id is required', 400);
  }

  const line1 = String(raw.line1 || '').trim().slice(0, 200);
  const pincode = String(raw.pincode || '').trim();
  if (!line1) {
    throw new AppError('Enter house / street address', 400);
  }
  if (!/^\d{6}$/.test(pincode)) {
    throw new AppError('Enter a valid 6-digit pincode', 400);
  }

  const rawLabel = String(raw.label || 'Home').trim();
  const label = normalizePlaceType(rawLabel);
  let savedAs = String(raw.savedAs || '').trim().slice(0, 60);
  // Migrate legacy free-text labels into savedAs.
  if (
    !savedAs &&
    rawLabel &&
    !PLACE_TYPES.some((o) => o.toLowerCase() === rawLabel.toLowerCase())
  ) {
    savedAs = rawLabel.slice(0, 60);
  }

  return {
    id: id || `addr_${Date.now()}_${Math.random().toString(36).slice(2, 8)}`,
    label,
    savedAs,
    line1,
    line2: String(raw.line2 || '').trim().slice(0, 120),
    landmark: String(raw.landmark || '').trim().slice(0, 120),
    city: String(raw.city || 'Lucknow').trim().slice(0, 80) || 'Lucknow',
    pincode,
    isDefault: raw.isDefault === true,
  };
}

function rowPlain(row) {
  return {
    id: row.id,
    label: normalizePlaceType(row.label),
    savedAs: row.savedAs || '',
    line1: row.line1,
    line2: row.line2 || '',
    landmark: row.landmark || '',
    city: row.city || 'Lucknow',
    pincode: row.pincode,
    isDefault: row.isDefault === true,
  };
}

function ensureDefault(list) {
  if (!list.length) return list;
  if (list.some((row) => row.isDefault)) return list;
  list[0].isDefault = true;
  return list;
}

async function getOrCreate(deviceId) {
  let doc = await CustomerAddresses.findOne({ deviceId });
  if (!doc) {
    doc = await CustomerAddresses.create({ deviceId, addresses: [] });
  }
  return doc;
}

async function getAddressesByDevice(deviceId) {
  const doc = await getOrCreate(requireDeviceId(deviceId));
  return doc.toPublicJSON();
}

async function replaceAddresses({ deviceId, addresses }) {
  if (!Array.isArray(addresses)) {
    throw new AppError('addresses must be an array', 400);
  }

  const normalized = addresses.map((row) =>
    normalizeAddress(row, { requireId: false })
  );
  const seen = new Set();
  const unique = [];
  for (const row of normalized) {
    if (seen.has(row.id)) continue;
    seen.add(row.id);
    unique.push(row);
  }

  const defaults = unique.filter((row) => row.isDefault);
  if (defaults.length > 1) {
    for (let i = 1; i < unique.length; i += 1) {
      unique[i].isDefault = unique[i].id === defaults[0].id;
    }
  }

  const doc = await getOrCreate(requireDeviceId(deviceId));
  doc.addresses = ensureDefault(unique);
  await doc.save();
  return doc.toPublicJSON();
}

async function upsertAddress({ deviceId, address }) {
  const normalized = normalizeAddress(address, { requireId: false });
  const doc = await getOrCreate(requireDeviceId(deviceId));
  let next = (doc.addresses || []).map(rowPlain);

  if (normalized.isDefault) {
    next = next.map((row) => ({ ...row, isDefault: false }));
  }

  const index = next.findIndex((row) => row.id === normalized.id);
  if (index >= 0) {
    next[index] = normalized;
  } else {
    next.unshift(normalized);
  }

  doc.addresses = ensureDefault(next);
  await doc.save();
  return doc.toPublicJSON();
}

async function deleteAddress({ deviceId, addressId }) {
  const id = String(addressId || '').trim();
  if (!id) throw new AppError('Address id is required', 400);

  const doc = await getOrCreate(requireDeviceId(deviceId));
  const next = (doc.addresses || [])
    .filter((row) => row.id !== id)
    .map(rowPlain);
  doc.addresses = ensureDefault(next);
  await doc.save();
  return doc.toPublicJSON();
}

async function setDefaultAddress({ deviceId, addressId }) {
  const id = String(addressId || '').trim();
  if (!id) throw new AppError('Address id is required', 400);

  const doc = await getOrCreate(requireDeviceId(deviceId));
  const exists = (doc.addresses || []).some((row) => row.id === id);
  if (!exists) throw new AppError('Address not found', 404);

  doc.addresses = (doc.addresses || []).map((row) => ({
    ...rowPlain(row),
    isDefault: row.id === id,
  }));
  await doc.save();
  return doc.toPublicJSON();
}

async function listAdminAddresses({ limit = 50 } = {}) {
  const capped = Math.min(200, Math.max(1, Number(limit) || 50));
  const rows = await CustomerAddresses.find({})
    .sort({ updatedAt: -1 })
    .limit(capped);

  return rows.map((row) => {
    const json = row.toPublicJSON();
    return {
      id: json.id,
      deviceId: json.deviceId,
      count: json.count,
      updatedAt: json.updatedAt,
      defaultAddress:
        json.addresses.find((a) => a.isDefault) || json.addresses[0] || null,
      addresses: json.addresses.slice(0, 3),
    };
  });
}

module.exports = {
  getAddressesByDevice,
  replaceAddresses,
  upsertAddress,
  deleteAddress,
  setDefaultAddress,
  listAdminAddresses,
};
