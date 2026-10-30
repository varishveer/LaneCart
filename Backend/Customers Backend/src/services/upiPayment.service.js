const env = require('../config/env');
const AppError = require('../utils/AppError');
const UpiPaymentRequest = require('../models/UpiPaymentRequest');
const { quoteCheckoutForDevice } = require('./cart.service');

const VPA_RE =
  /^[a-zA-Z0-9.\-_]{2,256}@[a-zA-Z][a-zA-Z0-9.\-_]{1,63}$/;

function requireDeviceId(deviceId) {
  const id = String(deviceId || '').trim();
  if (id.length < 8) {
    throw new AppError('Valid deviceId is required', 400);
  }
  return id;
}

function normalizeVpa(raw) {
  return String(raw || '').trim().toLowerCase();
}

function assertValidVpa(vpa, label = 'UPI ID') {
  if (!vpa) throw new AppError(`Enter ${label}`, 400);
  if (!VPA_RE.test(vpa)) {
    throw new AppError(`Enter a valid ${label} (e.g. name@oksbi)`, 400);
  }
  return vpa;
}

function getMerchantConfig() {
  const merchantVpa = normalizeVpa(env.merchantUpiId);
  if (!merchantVpa || !VPA_RE.test(merchantVpa)) {
    throw new AppError(
      'Shop UPI is not configured. Set MERCHANT_UPI_ID on Customers Backend.',
      503
    );
  }
  return {
    merchantVpa,
    merchantName: env.merchantUpiName || 'Lane Cart',
  };
}

function buildTransactionId() {
  const stamp = Date.now().toString(36).toUpperCase();
  const rand = Math.random().toString(36).slice(2, 8).toUpperCase();
  return `LC${stamp}${rand}`.slice(0, 35);
}

/**
 * Identical to vendor subscription / delivery door QR (proven working).
 */
function buildUpiPayUri({ merchantVpa, merchantName, amountInr, note }) {
  const amountStr = Number(amountInr).toFixed(2);
  const payee = String(merchantName || 'Lane Cart').trim().slice(0, 50) || 'Lane Cart';
  const txnNote = String(note || 'Lane Cart order').trim().slice(0, 80);
  const params = [
    `pa=${encodeURIComponent(String(merchantVpa).trim().toLowerCase())}`,
    `pn=${encodeURIComponent(payee)}`,
    `am=${amountStr}`,
    `mam=${amountStr}`,
    'cu=INR',
    `tn=${encodeURIComponent(txnNote)}`,
  ];
  return `upi://pay?${params.join('&')}`;
}

function appSpecificUris(baseUpiUri) {
  // Vendor app opens only generic upi:// — tez:// deep links often fail on GPay.
  return [baseUpiUri];
}

async function createUpiPaymentRequest({
  deviceId,
  customerMobile,
  customerVpa,
  amountInr,
  upiAppId,
  upiAppName,
}) {
  const device = requireDeviceId(deviceId);
  const vpa = assertValidVpa(normalizeVpa(customerVpa), 'UPI ID');
  const amount = Math.round(Number(amountInr) || 0);
  if (!Number.isFinite(amount) || amount < 1) {
    throw new AppError('Amount must be at least ₹1', 400);
  }

  const quote = await quoteCheckoutForDevice(device);
  if (amount !== quote.totalAmount) {
    throw new AppError(
      `Pay ₹${quote.totalAmount} for your current cart total`,
      400
    );
  }

  const merchant = getMerchantConfig();
  const transactionId = buildTransactionId();
  const note = `Lane Cart order ${transactionId}`;
  const upiPayUri = buildUpiPayUri({
    merchantVpa: merchant.merchantVpa,
    merchantName: merchant.merchantName,
    amountInr: amount,
    note,
  });
  const launchUris = appSpecificUris(upiPayUri);

  const row = await UpiPaymentRequest.create({
    transactionId,
    deviceId: device,
    customerMobile: String(customerMobile || '').trim(),
    customerVpa: vpa,
    merchantVpa: merchant.merchantVpa,
    merchantName: merchant.merchantName,
    amountInr: amount,
    upiAppId: String(upiAppId || 'qr').trim() || 'qr',
    upiAppName: String(upiAppName || 'QR Scan').trim() || 'QR Scan',
    note,
    status: 'opened',
  });

  return {
    request: row.toPublicJSON(),
    upiPayUri,
    launchUris,
  };
}

async function markUpiRequestCustomerConfirmed({
  deviceId,
  transactionId,
}) {
  const device = requireDeviceId(deviceId);
  const txn = String(transactionId || '').trim();
  if (!txn) throw new AppError('transactionId is required', 400);

  const row = await UpiPaymentRequest.findOne({
    transactionId: txn,
    deviceId: device,
  });
  if (!row) throw new AppError('UPI payment request not found', 404);

  if (row.status === 'opened') {
    row.status = 'customer_confirmed';
    await row.save();
  }

  return row.toPublicJSON();
}

async function listUpiPaymentRequestsForAdmin({ status, limit = 50 } = {}) {
  const filter = {};
  if (status) filter.status = String(status).trim();
  const capped = Math.min(200, Math.max(1, Number(limit) || 50));
  const rows = await UpiPaymentRequest.find(filter)
    .sort({ createdAt: -1 })
    .limit(capped)
    .lean();

  const orderIds = rows
    .map((row) => row.cartOrderId)
    .filter(Boolean);
  let orderNumberById = {};
  if (orderIds.length > 0) {
    const CartOrder = require('../models/CartOrder');
    const orders = await CartOrder.find({ _id: { $in: orderIds } })
      .select('_id orderNumber')
      .lean();
    orderNumberById = Object.fromEntries(
      orders.map((o) => [String(o._id), o.orderNumber || ''])
    );
  }

  return rows.map((row) => ({
    id: String(row._id),
    transactionId: row.transactionId,
    deviceId: row.deviceId,
    customerMobile: row.customerMobile || '',
    customerVpa: row.customerVpa,
    merchantVpa: row.merchantVpa,
    merchantName: row.merchantName,
    amountInr: row.amountInr,
    upiAppId: row.upiAppId || '',
    upiAppName: row.upiAppName || '',
    note: row.note || '',
    status: row.status,
    cartOrderId: row.cartOrderId ? String(row.cartOrderId) : null,
    orderNumber: row.cartOrderId
      ? orderNumberById[String(row.cartOrderId)] || null
      : null,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
  }));
}

async function updateUpiPaymentRequestForAdmin({
  id,
  status,
  cancelReason,
}) {
  const allowed = ['opened', 'customer_confirmed', 'paid', 'failed', 'expired'];
  if (!allowed.includes(status)) {
    throw new AppError('Invalid UPI payment status', 400);
  }

  const row = await UpiPaymentRequest.findById(id);
  if (!row) throw new AppError('UPI payment request not found', 404);

  // Prevent accidental regress from terminal states unless moving to failed/expired.
  if (
    row.status === 'paid' &&
    !['paid', 'failed', 'expired'].includes(status)
  ) {
    throw new AppError(
      'Paid UPI requests can only stay paid, or be marked failed/expired.',
      400
    );
  }

  const CartOrder = require('../models/CartOrder');
  const { restoreStockForCancelledOrder } = require('./cart.service');

  let linkedOrder = null;
  if (row.cartOrderId) {
    linkedOrder = await CartOrder.findById(row.cartOrderId);
  }

  if (status === 'paid' && linkedOrder && linkedOrder.status === 'cancelled') {
    throw new AppError(
      'Linked order is already cancelled — cannot mark this UPI as paid.',
      400
    );
  }

  row.status = status;
  await row.save();

  // When admin marks UPI as paid/failed, sync linked cart order payment if any.
  if (row.cartOrderId && (status === 'paid' || status === 'failed')) {
    const order = linkedOrder || (await CartOrder.findById(row.cartOrderId));
    if (order && order.paymentMethod === 'upi') {
      order.paymentStatus = status;
      if (status === 'failed' && order.status !== 'cancelled') {
        order.status = 'cancelled';
        const reason = String(cancelReason || '').trim().slice(0, 400);
        order.cancelReason =
          reason ||
          order.cancelReason ||
          'Payment could not be verified. Order has been cancelled by Lane Cart.';
        if (typeof order.stampStatus === 'function') {
          order.stampStatus('cancelled', { role: 'admin', name: 'UPI verify' });
        }
      }
      await order.save();
      if (status === 'failed') {
        await restoreStockForCancelledOrder(order);
      }
    }
  }

  return row.toPublicJSON();
}

module.exports = {
  getMerchantConfig,
  createUpiPaymentRequest,
  markUpiRequestCustomerConfirmed,
  listUpiPaymentRequestsForAdmin,
  updateUpiPaymentRequestForAdmin,
};
