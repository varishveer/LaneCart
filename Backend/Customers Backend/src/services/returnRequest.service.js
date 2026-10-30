const mongoose = require('mongoose');
const CartOrder = require('../models/CartOrder');
const Product = require('../models/Product');
const ReturnRequest = require('../models/ReturnRequest');
const AppError = require('../utils/AppError');
const { resolvePublicMediaUrl } = require('../utils/publicUrl');
const env = require('../config/env');

const RETURN_WINDOW_MINUTES = ReturnRequest.RETURN_WINDOW_MINUTES || 30;
const OPEN_STATUSES = [
  'requested',
  'approved',
  'return_pay_pending',
  'return_pay_review',
  'exchange_awaiting_receive',
  'exchange_received',
  'exchange_sent',
];
const TERMINAL_STATUSES = ['exchanged', 'refunded', 'cancelled', 'rejected'];

const POLICY_NOTE =
  `Within ${RETURN_WINDOW_MINUTES} minutes of delivery, damaged products only. Exchange if the same shop has similar stock; otherwise return with refund. After admin approval, vendor chooses Return (pay Lane Cart UPI) or Exchange (receive → send → admin marks delivered).`;

const UTR_RE = /^[A-Z0-9]{8,40}$/;

function normalizeVpa(value) {
  return String(value || '')
    .trim()
    .toLowerCase();
}

function laneCartPayee() {
  const merchantVpa = normalizeVpa(env.merchantUpiId);
  const payeeName =
    String(env.merchantUpiName || 'Lane Cart').trim() || 'Lane Cart';
  if (!merchantVpa) {
    throw new AppError(
      'Lane Cart UPI is not configured. Set MERCHANT_UPI_ID on Customers Backend.',
      500
    );
  }
  return { merchantVpa, payeeName };
}

function primaryVendorId(items = []) {
  for (const item of items) {
    const id = String(item.vendorId || '').trim();
    if (id) return id;
  }
  return '';
}

function vendorOwnsRequest(row, vendor) {
  const vendorKey = String(vendor._id || '').trim();
  const shop = String(vendor.shopId || '').trim().toUpperCase();
  const assigned = String(row.assignedVendorId || '').trim();
  if (assigned && (assigned === vendorKey || assigned.toUpperCase() === shop)) {
    return true;
  }
  return (row.items || []).some((item) => {
    const lineVendor = String(item.vendorId || '').trim();
    if (!lineVendor) return false;
    if (lineVendor === vendorKey) return true;
    if (shop && lineVendor.toUpperCase() === shop) return true;
    return false;
  });
}

function requireDeviceId(deviceId) {
  const id = String(deviceId || '').trim();
  if (!id) throw new AppError('deviceId is required', 400);
  return id;
}

async function nextRequestNumber() {
  const count = await ReturnRequest.countDocuments();
  return `RET-${String(count + 1).padStart(5, '0')}`;
}

function deliveredAtOf(order) {
  return (
    order.statusTimestamps?.deliveredAt ||
    (order.status === 'delivered' ? order.updatedAt : null)
  );
}

function windowExpiresAt(deliveredAt) {
  if (!deliveredAt) return null;
  const d = new Date(deliveredAt);
  d.setMinutes(d.getMinutes() + RETURN_WINDOW_MINUTES);
  return d;
}

function isWithinWindow(order) {
  const deliveredAt = deliveredAtOf(order);
  if (!deliveredAt) return false;
  return Date.now() <= windowExpiresAt(deliveredAt).getTime();
}

async function findOrderForDevice(orderId, deviceId) {
  const id = String(orderId || '').trim();
  if (!id) throw new AppError('orderId is required', 400);

  let order = null;
  if (mongoose.Types.ObjectId.isValid(id)) {
    order = await CartOrder.findById(id);
  }
  if (!order) {
    order = await CartOrder.findOne({ orderNumber: id });
  }
  if (!order) throw new AppError('Order not found', 404);
  if (String(order.deviceId) !== String(deviceId)) {
    throw new AppError('Order not found', 404);
  }
  return order;
}

function productQueryId(productId) {
  const raw = String(productId || '').trim();
  if (!raw) return null;
  if (mongoose.Types.ObjectId.isValid(raw)) {
    return raw;
  }
  return null;
}

async function findSimilarExchangeCandidates(line) {
  const vendorId = String(line.vendorId || '').trim();
  const productId = String(line.productId || '').trim();
  const category = String(line.category || '').trim();
  if (!vendorId || !productId) return [];

  const filter = {
    isActive: true,
    inStock: true,
    $or: [{ stockLeft: null }, { stockLeft: { $gt: 0 } }],
  };

  if (mongoose.Types.ObjectId.isValid(vendorId)) {
    filter.vendorId = vendorId;
  } else {
    return [];
  }

  const excludeId = productQueryId(productId);
  if (excludeId) {
    filter._id = { $ne: excludeId };
  }

  if (category) {
    filter.categoryName = category;
  }

  const rows = await Product.find(filter).sort({ updatedAt: -1 }).limit(8);
  return rows.map((row) => {
    const imageUrls = Array.isArray(row.imageUrls)
      ? row.imageUrls.filter(Boolean)
      : [];
    const imageUrl =
      resolvePublicMediaUrl(imageUrls[0] || row.imageUrl) || '';
    return {
      productId: row._id.toString(),
      name: row.name,
      price: Math.round(Number(row.price) || 0),
      imageUrl,
      stockLeft: row.stockLeft == null ? null : Number(row.stockLeft),
    };
  });
}

function resolveSuggestedType(candidatesByProduct) {
  for (const list of candidatesByProduct.values()) {
    if (list.length > 0) return 'exchange';
  }
  return 'refund';
}

function stamp(doc, status, actor = {}) {
  if (!doc.statusTimestamps) doc.statusTimestamps = {};
  const now = new Date();
  if (status === 'requested' && !doc.statusTimestamps.requestedAt) {
    doc.statusTimestamps.requestedAt = now;
  }
  if (status === 'approved' && !doc.statusTimestamps.approvedAt) {
    doc.statusTimestamps.approvedAt = now;
  }
  if (status === 'rejected' && !doc.statusTimestamps.rejectedAt) {
    doc.statusTimestamps.rejectedAt = now;
  }
  if (TERMINAL_STATUSES.includes(status) && !doc.statusTimestamps.closedAt) {
    doc.statusTimestamps.closedAt = now;
  }
  doc.statusUpdatedBy = {
    role: String(actor.role || '').trim().slice(0, 40),
    id: String(actor.id || '').trim().slice(0, 80),
    name: String(actor.name || '').trim().slice(0, 80),
    at: now,
  };
  doc.markModified('statusTimestamps');
  doc.markModified('statusUpdatedBy');
}

async function getReturnEligibility({ deviceId, orderId }) {
  const id = requireDeviceId(deviceId);
  const order = await findOrderForDevice(orderId, id);

  const open = await ReturnRequest.findOne({
    cartOrderId: order._id,
    status: { $in: OPEN_STATUSES },
  }).sort({ createdAt: -1 });

  const delivered = order.status === 'delivered';
  const withinWindow = delivered && isWithinWindow(order);
  const deliveredAt = deliveredAtOf(order);
  const expiresAt = deliveredAt ? windowExpiresAt(deliveredAt) : null;

  const lineOptions = [];
  const candidatesByProduct = new Map();

  if (delivered && withinWindow && !open) {
    for (const item of order.items || []) {
      const candidates = await findSimilarExchangeCandidates(item);
      candidatesByProduct.set(String(item.productId || ''), candidates);
      lineOptions.push({
        productId: item.productId || '',
        vendorId: item.vendorId || '',
        shopName: item.shopName || '',
        name: item.name,
        category: item.category || '',
        quantity: item.quantity,
        unitPrice: item.price,
        lineTotal: item.lineTotal,
        imageUrl: item.imageUrl || '',
        exchangeAvailable: candidates.length > 0,
        exchangeCandidates: candidates,
      });
    }
  }

  const suggestedType = resolveSuggestedType(candidatesByProduct);

  return {
    eligible: delivered && withinWindow && !open && lineOptions.length > 0,
    reason: !delivered
      ? 'Order must be delivered before return or exchange.'
      : open
        ? 'A return request is already open for this order.'
        : !withinWindow
          ? `Return window of ${RETURN_WINDOW_MINUTES} minutes after delivery has ended.`
          : lineOptions.length === 0
            ? 'No returnable items on this order.'
            : '',
    policyNote: POLICY_NOTE,
    returnWindowMinutes: RETURN_WINDOW_MINUTES,
    deliveredAt,
    windowExpiresAt: expiresAt,
    suggestedType,
    order: order.toPublicJSON(),
    lineOptions,
    openRequest: open ? open.toPublicJSON() : null,
  };
}

async function createReturnRequest({
  deviceId,
  orderId,
  productIds,
  reasonNote,
  selectedExchangeProductId,
}) {
  const id = requireDeviceId(deviceId);
  const eligibility = await getReturnEligibility({ deviceId: id, orderId });
  if (!eligibility.eligible) {
    throw new AppError(eligibility.reason || 'Return not available', 400);
  }

  const order = await findOrderForDevice(orderId, id);
  const wanted = new Set(
    (Array.isArray(productIds) ? productIds : [])
      .map((value) => String(value || '').trim())
      .filter(Boolean)
  );
  if (wanted.size === 0) {
    throw new AppError('Select at least one product to return', 400);
  }

  const selectedLines = (order.items || []).filter((item) =>
    wanted.has(String(item.productId || ''))
  );
  if (selectedLines.length === 0) {
    throw new AppError('Selected products were not found on this order', 400);
  }

  const candidatesByProduct = new Map();
  const items = [];
  let refundAmount = 0;
  const allCandidates = [];

  for (const item of selectedLines) {
    const candidates = await findSimilarExchangeCandidates(item);
    candidatesByProduct.set(String(item.productId || ''), candidates);
    for (const c of candidates) allCandidates.push(c);
    const lineTotal = Math.round(Number(item.lineTotal) || 0);
    refundAmount += lineTotal;
    items.push({
      productId: item.productId || '',
      vendorId: item.vendorId || '',
      shopName: item.shopName || '',
      name: item.name,
      category: item.category || '',
      quantity: item.quantity,
      unitPrice: item.price,
      lineTotal,
      imageUrl: item.imageUrl || '',
    });
  }

  const suggestedType = resolveSuggestedType(candidatesByProduct);
  let selectedExchange = String(selectedExchangeProductId || '').trim();
  if (suggestedType === 'exchange') {
    const allowed = new Set(allCandidates.map((c) => c.productId));
    if (selectedExchange && !allowed.has(selectedExchange)) {
      throw new AppError('Selected exchange product is not available', 400);
    }
    if (!selectedExchange && allCandidates.length > 0) {
      selectedExchange = allCandidates[0].productId;
    }
  } else {
    selectedExchange = '';
  }

  const note = String(reasonNote || '').trim().slice(0, 400);
  const deliveredAt = deliveredAtOf(order);

  const doc = await ReturnRequest.create({
    requestNumber: await nextRequestNumber(),
    cartOrderId: order._id,
    orderNumber: order.orderNumber,
    deviceId: id,
    customerName: order.customerName || 'Customer',
    customerMobile: order.customerMobile || '',
    type: 'pending',
    suggestedType,
    status: 'requested',
    reason: 'damaged',
    reasonNote: note,
    items,
    exchangeCandidates: suggestedType === 'exchange' ? allCandidates : [],
    selectedExchangeProductId: selectedExchange,
    refundAmountInr: refundAmount,
    windowExpiresAt: windowExpiresAt(deliveredAt),
    policyNote: POLICY_NOTE,
    assignedVendorId: primaryVendorId(items),
  });
  stamp(doc, 'requested', { role: 'customer', id, name: order.customerName });
  await doc.save();

  return doc.toPublicJSON();
}

async function listReturnsByDevice(deviceId) {
  const id = requireDeviceId(deviceId);
  const rows = await ReturnRequest.find({ deviceId: id })
    .sort({ createdAt: -1 })
    .limit(100);
  return rows.map((row) => row.toPublicJSON());
}

async function enrichReturnsWithVendorContacts(rows = []) {
  const Vendor = require('../models/Vendor');
  const vendorIdSet = new Set();
  const shopIdSet = new Set();

  for (const row of rows) {
    const assigned = String(row.assignedVendorId || '').trim();
    if (assigned) {
      if (mongoose.Types.ObjectId.isValid(assigned)) vendorIdSet.add(assigned);
      else shopIdSet.add(assigned.toUpperCase());
    }
    for (const item of row.items || []) {
      const vendorId = String(item.vendorId || '').trim();
      if (!vendorId) continue;
      if (mongoose.Types.ObjectId.isValid(vendorId)) vendorIdSet.add(vendorId);
      else shopIdSet.add(vendorId.toUpperCase());
    }
  }

  const objectIds = [...vendorIdSet].map(
    (id) => new mongoose.Types.ObjectId(id)
  );
  const or = [];
  if (objectIds.length) or.push({ _id: { $in: objectIds } });
  if (shopIdSet.size) or.push({ shopId: { $in: [...shopIdSet] } });

  const vendors = or.length
    ? await Vendor.find({ $or: or })
        .select('shopName ownerName mobile location market shopId')
        .lean()
    : [];

  const byId = new Map(vendors.map((row) => [String(row._id), row]));
  const byShop = new Map(
    vendors.map((row) => [String(row.shopId || '').toUpperCase(), row])
  );

  function resolveVendor(key, fallbackShopName = '') {
    const id = String(key || '').trim();
    if (!id) {
      return {
        vendorId: '',
        shopId: '',
        shopName: fallbackShopName || 'Vendor',
        ownerName: '',
        mobile: '',
        market: '',
        location: '',
      };
    }
    const vendor =
      byId.get(id) ||
      byShop.get(id.toUpperCase()) ||
      null;
    return {
      vendorId: vendor ? String(vendor._id) : id,
      shopId: vendor?.shopId || '',
      shopName: vendor?.shopName || fallbackShopName || 'Vendor',
      ownerName: vendor?.ownerName || '',
      mobile: vendor?.mobile || '',
      market: vendor?.market || '',
      location: vendor?.location || '',
    };
  }

  return rows.map((row) => {
    const json = row.toPublicJSON();
    const seen = new Set();
    const vendorContacts = [];

    const assigned = String(row.assignedVendorId || '').trim();
    if (assigned) {
      seen.add(assigned);
      vendorContacts.push(resolveVendor(assigned));
    }

    for (const item of row.items || []) {
      const vendorId = String(item.vendorId || '').trim();
      if (!vendorId || seen.has(vendorId)) continue;
      seen.add(vendorId);
      vendorContacts.push(
        resolveVendor(vendorId, String(item.shopName || '').trim())
      );
    }

    if (!vendorContacts.length) {
      const shopName = String(row.items?.[0]?.shopName || '').trim();
      if (shopName) {
        vendorContacts.push(resolveVendor('', shopName));
      }
    }

    return {
      ...json,
      vendors: vendorContacts,
    };
  });
}

async function listReturnsForAdmin({ status, limit = 80 } = {}) {
  const filter = {};
  if (status) filter.status = status;
  const rows = await ReturnRequest.find(filter)
    .sort({ createdAt: -1 })
    .limit(Math.min(Number(limit) || 80, 200));
  return enrichReturnsWithVendorContacts(rows);
}

async function listReturnsForVendor(vendor, { status, limit = 80 } = {}) {
  const vendorKey = String(vendor._id || '').trim();
  const shop = String(vendor.shopId || '').trim().toUpperCase();
  const or = [{ assignedVendorId: vendorKey }, { 'items.vendorId': vendorKey }];
  if (shop) {
    or.push({ assignedVendorId: shop });
    or.push({ 'items.vendorId': shop });
  }

  const filter = { $or: or };
  if (status) filter.status = String(status).trim();

  const rows = await ReturnRequest.find(filter)
    .sort({ createdAt: -1 })
    .limit(Math.min(Number(limit) || 80, 200));

  return rows
    .filter((row) => vendorOwnsRequest(row, vendor))
    .map((row) => row.toPublicJSON());
}

async function updateReturnStatus({
  requestId,
  status,
  adminNote,
  selectedExchangeProductId,
  actor,
}) {
  const allowed = [
    'requested',
    'approved',
    'rejected',
    'refunded',
    'exchanged',
    'cancelled',
  ];
  if (!allowed.includes(status)) {
    throw new AppError(
      'Use dedicated endpoints for payment verify / exchange delivered / vendor steps',
      400
    );
  }

  const row = await ReturnRequest.findById(requestId);
  if (!row) throw new AppError('Return request not found', 404);

  const current = row.status;

  if (status === 'approved' && current !== 'requested') {
    throw new AppError('Only requested returns can be approved', 400);
  }
  if (status === 'rejected' && !['requested', 'approved'].includes(current)) {
    throw new AppError('Cannot reject at this stage', 400);
  }
  if (status === 'refunded') {
    throw new AppError('Use payment verify action for refunds', 400);
  }
  if (status === 'exchanged') {
    throw new AppError('Use mark-delivered action for exchanges', 400);
  }

  if (selectedExchangeProductId != null) {
    const next = String(selectedExchangeProductId || '').trim();
    if (next) row.selectedExchangeProductId = next;
  }

  if (adminNote !== undefined) {
    row.adminNote = String(adminNote || '').trim().slice(0, 500);
  }

  if (status === 'approved') {
    row.type = 'pending';
    if (!row.assignedVendorId) {
      row.assignedVendorId = primaryVendorId(row.items);
    }
  }

  row.status = status;
  stamp(row, status, actor || { role: 'admin' });
  await row.save();
  return row.toPublicJSON();
}

async function vendorChoosePath({ vendor, requestId, choice }) {
  const path = String(choice || '').trim().toLowerCase();
  if (!['return', 'refund', 'exchange'].includes(path)) {
    throw new AppError('Choose return or exchange', 400);
  }

  const row = await ReturnRequest.findById(requestId);
  if (!row) throw new AppError('Return request not found', 404);
  if (!vendorOwnsRequest(row, vendor)) {
    throw new AppError('This request is not for your shop', 403);
  }
  if (row.status !== 'approved') {
    throw new AppError(
      'Wait for admin approval before choosing return or exchange',
      400
    );
  }

  row.assignedVendorId = String(vendor._id);
  row.vendorDecisionAt = new Date();

  if (path === 'exchange') {
    row.type = 'exchange';
    row.status = 'exchange_awaiting_receive';
    stamp(row, row.status, {
      role: 'vendor',
      id: String(vendor._id),
      name: vendor.shopName || vendor.ownerName || 'Vendor',
    });
    await row.save();
    return row.toPublicJSON();
  }

  const payee = laneCartPayee();
  const amount = Math.max(0, Math.round(Number(row.refundAmountInr) || 0));
  if (amount <= 0) {
    throw new AppError('Refund amount is missing on this request', 400);
  }

  row.type = 'refund';
  row.status = 'return_pay_pending';
  row.returnPayment = {
    amountInr: amount,
    merchantVpa: payee.merchantVpa,
    payeeName: payee.payeeName,
    utr: '',
    utrSubmittedAt: null,
    verifiedAt: null,
    failedAt: null,
    failNote: '',
  };
  stamp(row, row.status, {
    role: 'vendor',
    id: String(vendor._id),
    name: vendor.shopName || vendor.ownerName || 'Vendor',
  });
  await row.save();
  return row.toPublicJSON();
}

async function vendorSubmitReturnUtr({ vendor, requestId, utr }) {
  const row = await ReturnRequest.findById(requestId);
  if (!row) throw new AppError('Return request not found', 404);
  if (!vendorOwnsRequest(row, vendor)) {
    throw new AppError('This request is not for your shop', 403);
  }
  if (!['return_pay_pending', 'return_pay_review'].includes(row.status)) {
    throw new AppError('UTR can only be submitted on return payment step', 400);
  }

  const normalized = String(utr || '')
    .trim()
    .toUpperCase();
  if (!UTR_RE.test(normalized)) {
    throw new AppError(
      'Enter a valid UTR / transaction ID (8–40 letters/numbers)',
      400
    );
  }

  if (!row.returnPayment) row.returnPayment = {};
  row.returnPayment.utr = normalized;
  row.returnPayment.utrSubmittedAt = new Date();
  row.returnPayment.failedAt = null;
  row.returnPayment.failNote = '';
  row.status = 'return_pay_review';
  row.markModified('returnPayment');
  stamp(row, row.status, {
    role: 'vendor',
    id: String(vendor._id),
    name: vendor.shopName || vendor.ownerName || 'Vendor',
  });
  await row.save();
  return row.toPublicJSON();
}

async function adminVerifyReturnPayment({
  requestId,
  approve,
  failNote,
  actor,
}) {
  const row = await ReturnRequest.findById(requestId);
  if (!row) throw new AppError('Return request not found', 404);
  if (row.status !== 'return_pay_review') {
    throw new AppError('No UTR waiting for verification', 400);
  }

  if (approve) {
    if (!row.returnPayment) row.returnPayment = {};
    row.returnPayment.verifiedAt = new Date();
    row.status = 'refunded';
    row.markModified('returnPayment');
    stamp(row, row.status, actor || { role: 'admin' });
    await row.save();
    return row.toPublicJSON();
  }

  if (!row.returnPayment) row.returnPayment = {};
  row.returnPayment.failedAt = new Date();
  row.returnPayment.failNote = String(failNote || '').trim().slice(0, 400);
  row.returnPayment.utr = '';
  row.returnPayment.utrSubmittedAt = null;
  row.status = 'return_pay_pending';
  row.markModified('returnPayment');
  stamp(row, row.status, actor || { role: 'admin' });
  await row.save();
  return row.toPublicJSON();
}

async function vendorMarkExchangeStep({ vendor, requestId, step }) {
  const action = String(step || '').trim().toLowerCase();
  if (!['received', 'sent'].includes(action)) {
    throw new AppError('step must be received or sent', 400);
  }

  const row = await ReturnRequest.findById(requestId);
  if (!row) throw new AppError('Return request not found', 404);
  if (!vendorOwnsRequest(row, vendor)) {
    throw new AppError('This request is not for your shop', 403);
  }
  if (row.type !== 'exchange') {
    throw new AppError('This is not an exchange request', 400);
  }

  if (!row.exchangeTimestamps) row.exchangeTimestamps = {};

  if (action === 'received') {
    if (row.status !== 'exchange_awaiting_receive') {
      throw new AppError('Mark received only when awaiting product', 400);
    }
    row.exchangeTimestamps.receivedAt = new Date();
    row.status = 'exchange_received';
  } else {
    if (row.status !== 'exchange_received') {
      throw new AppError('Mark sent only after product received', 400);
    }
    row.exchangeTimestamps.sentAt = new Date();
    row.status = 'exchange_sent';
  }

  row.markModified('exchangeTimestamps');
  stamp(row, row.status, {
    role: 'vendor',
    id: String(vendor._id),
    name: vendor.shopName || vendor.ownerName || 'Vendor',
  });
  await row.save();
  return row.toPublicJSON();
}

async function adminMarkExchangeDelivered({ requestId, actor }) {
  const row = await ReturnRequest.findById(requestId);
  if (!row) throw new AppError('Return request not found', 404);
  if (row.status !== 'exchange_sent') {
    throw new AppError(
      'Mark delivered only after vendor marks product sent',
      400
    );
  }
  if (!row.exchangeTimestamps) row.exchangeTimestamps = {};
  row.exchangeTimestamps.deliveredAt = new Date();
  row.status = 'exchanged';
  row.markModified('exchangeTimestamps');
  stamp(row, row.status, actor || { role: 'admin' });
  await row.save();
  return row.toPublicJSON();
}

module.exports = {
  RETURN_WINDOW_MINUTES,
  POLICY_NOTE,
  OPEN_STATUSES,
  getReturnEligibility,
  createReturnRequest,
  listReturnsByDevice,
  listReturnsForAdmin,
  listReturnsForVendor,
  updateReturnStatus,
  vendorChoosePath,
  vendorSubmitReturnUtr,
  adminVerifyReturnPayment,
  vendorMarkExchangeStep,
  adminMarkExchangeDelivered,
  vendorOwnsRequest,
};
