const ReturnRequest = require('../models/ReturnRequest');
const AppError = require('../utils/AppError');
const env = require('../config/env');

const TERMINAL_STATUSES = ['exchanged', 'refunded', 'cancelled', 'rejected'];
const UTR_RE = /^[A-Z0-9]{8,40}$/;

function normalizeVpa(value) {
  return String(value || '')
    .trim()
    .toLowerCase();
}

function buildUpiQrPayload({ upiId, payeeName, amount, note }) {
  const amountStr = Number(amount).toFixed(2);
  const params = [
    `pa=${encodeURIComponent(upiId.trim())}`,
    `pn=${encodeURIComponent(payeeName.trim())}`,
    `am=${amountStr}`,
    `mam=${amountStr}`,
    'cu=INR',
    `tn=${encodeURIComponent(note.trim())}`,
  ];
  return `upi://pay?${params.join('&')}`;
}

function laneCartPayee() {
  const merchantVpa = normalizeVpa(env.payment?.upiId);
  const payeeName =
    String(env.payment?.payeeName || 'Lane Cart').trim() || 'Lane Cart';
  if (!merchantVpa) {
    throw new AppError(
      'Lane Cart UPI is not configured. Set LANE_CART_UPI_ID and LANE_CART_UPI_PAYEE_NAME.',
      503
    );
  }
  return { merchantVpa, payeeName };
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

async function getReturnForVendor(vendor, requestId) {
  const row = await ReturnRequest.findById(requestId);
  if (!row) throw new AppError('Return request not found', 404);
  if (!vendorOwnsRequest(row, vendor)) {
    throw new AppError('This request is not for your shop', 403);
  }
  return row;
}

async function getReturnPaymentPreview(vendor, requestId) {
  const row = await getReturnForVendor(vendor, requestId);
  if (!['return_pay_pending', 'return_pay_review'].includes(row.status)) {
    throw new AppError(
      'Payment preview is only available on the return payment step',
      400
    );
  }

  const payee = laneCartPayee();
  const amount = Math.max(
    0,
    Math.round(
      Number(row.returnPayment?.amountInr || row.refundAmountInr) || 0
    )
  );
  if (amount <= 0) {
    throw new AppError('Refund amount is missing on this request', 400);
  }

  const paymentNote = `Lane Cart return ${row.requestNumber}`;
  return {
    requestId: row._id.toString(),
    requestNumber: row.requestNumber,
    status: row.status,
    amount,
    upiId: payee.merchantVpa,
    payeeName: payee.payeeName,
    paymentNote,
    qrPayload: buildUpiQrPayload({
      upiId: payee.merchantVpa,
      payeeName: payee.payeeName,
      amount,
      note: paymentNote,
    }),
    existingUtr: row.returnPayment?.utr || '',
    failNote: row.returnPayment?.failNote || '',
  };
}

async function vendorChoosePath({ vendor, requestId, choice }) {
  const path = String(choice || '').trim().toLowerCase();
  if (!['return', 'refund', 'exchange'].includes(path)) {
    throw new AppError('Choose return or exchange', 400);
  }

  const row = await getReturnForVendor(vendor, requestId);
  if (row.status !== 'approved') {
    throw new AppError(
      'Wait for admin approval before choosing return or exchange',
      400
    );
  }

  row.assignedVendorId = String(vendor._id);
  row.vendorDecisionAt = new Date();

  const actor = {
    role: 'vendor',
    id: String(vendor._id),
    name: vendor.shopName || vendor.ownerName || 'Vendor',
  };

  if (path === 'exchange') {
    row.type = 'exchange';
    row.status = 'exchange_awaiting_receive';
    stamp(row, row.status, actor);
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
  stamp(row, row.status, actor);
  await row.save();
  return row.toPublicJSON();
}

async function vendorSubmitReturnUtr({ vendor, requestId, utr }) {
  const row = await getReturnForVendor(vendor, requestId);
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

async function vendorMarkExchangeStep({ vendor, requestId, step }) {
  const action = String(step || '').trim().toLowerCase();
  if (!['received', 'sent'].includes(action)) {
    throw new AppError('step must be received or sent', 400);
  }

  const row = await getReturnForVendor(vendor, requestId);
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

module.exports = {
  listReturnsForVendor,
  getReturnPaymentPreview,
  vendorChoosePath,
  vendorSubmitReturnUtr,
  vendorMarkExchangeStep,
  vendorOwnsRequest,
};
