const SubscriptionChangeRequest = require('../models/SubscriptionChangeRequest');
const Vendor = require('../models/Vendor');
const AppError = require('../utils/AppError');
const env = require('../config/env');
const {
  subscriptionPlanPrices,
  subscriptionPlanLabels,
} = require('../utils/vendorConstants');
const {
  assertSubscriptionBillingEnabled,
  getEffectiveSubscriptionActive,
  getSubscriptionExpiryDate,
} = require('./billing.service');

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

function getPlanPrice(plan) {
  const price = subscriptionPlanPrices[plan];
  if (!price) throw new AppError('Invalid subscription plan', 400);
  return price;
}

async function getPendingRequestForVendor(vendorId) {
  return SubscriptionChangeRequest.findOne({
    vendorId,
    status: 'pending',
  })
    .sort({ createdAt: -1 })
    .lean();
}

async function getLatestRequestForVendor(vendorId) {
  return SubscriptionChangeRequest.findOne({ vendorId })
    .sort({ updatedAt: -1 })
    .lean();
}

async function formatRequestPublic(request, vendor = null) {
  if (!request) return null;

  let vendorDoc = vendor;
  if (!vendorDoc) {
    vendorDoc = await Vendor.findById(request.vendorId).lean();
  }

  return {
    ...request,
    id: request._id.toString(),
    vendorId: request.vendorId.toString(),
    payerUpiId: request.payerUpiId || null,
    originalAmount:
      request.originalAmount != null ? request.originalAmount : request.amount,
    couponCode: request.couponCode || '',
    couponDiscount: Number(request.couponDiscount) || 0,
    currentPlanLabel: subscriptionPlanLabels[request.currentPlan] || request.currentPlan,
    requestedPlanLabel:
      subscriptionPlanLabels[request.requestedPlan] || request.requestedPlan,
    vendor: vendorDoc
      ? {
          shopName: vendorDoc.shopName,
          shopId: vendorDoc.shopId,
          mobile: vendorDoc.mobile,
          ownerName: vendorDoc.ownerName,
        }
      : null,
  };
}

function formatSubscriptionExpiryDate(date) {
  if (!date) return '—';
  const parsed = new Date(date);
  if (Number.isNaN(parsed.getTime())) return '—';
  return parsed.toLocaleDateString('en-IN', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
  });
}

function getSubscriptionDaysRemaining(vendor, now = new Date()) {
  if (!getEffectiveSubscriptionActive(vendor) || !vendor.subscriptionExpiresAt) {
    return null;
  }
  const expiresAt = new Date(vendor.subscriptionExpiresAt);
  const msLeft = expiresAt.getTime() - now.getTime();
  if (msLeft <= 0) return 0;
  return Math.ceil(msLeft / (24 * 60 * 60 * 1000));
}

/** Last N days of an active plan — renew/switch allowed so vendors avoid downtime. */
const SUBSCRIPTION_RENEWAL_WINDOW_DAYS = 3;

function isInSubscriptionRenewalWindow(vendor, now = new Date()) {
  if (!getEffectiveSubscriptionActive(vendor)) return false;
  const daysLeft = getSubscriptionDaysRemaining(vendor, now);
  return daysLeft !== null && daysLeft <= SUBSCRIPTION_RENEWAL_WINDOW_DAYS;
}

function assertCanRequestSubscriptionChange(vendor, now = new Date()) {
  if (!getEffectiveSubscriptionActive(vendor)) {
    return;
  }

  const expiresAt = vendor.subscriptionExpiresAt
    ? new Date(vendor.subscriptionExpiresAt)
    : null;
  if (!expiresAt || expiresAt.getTime() <= now.getTime()) {
    return;
  }

  if (isInSubscriptionRenewalWindow(vendor, now)) {
    return;
  }

  const daysLeft = getSubscriptionDaysRemaining(vendor, now);
  const expiryLabel = formatSubscriptionExpiryDate(expiresAt);
  const dayLabel = daysLeft === 1 ? '1 day' : `${daysLeft} days`;

  throw new AppError(
    `Your current plan is active until ${expiryLabel} (${dayLabel} left). You can renew or switch in the last ${SUBSCRIPTION_RENEWAL_WINDOW_DAYS} days before expiry.`,
    400
  );
}

function assertLaneCartUpiConfigured() {
  const upiId = env.payment.upiId?.trim() || '';
  const payeeName = env.payment.payeeName?.trim() || '';
  if (!upiId || !payeeName) {
    throw new AppError(
      'Lane Cart UPI is not configured. Set LANE_CART_UPI_ID and LANE_CART_UPI_PAYEE_NAME.',
      503
    );
  }
  return { upiId, payeeName };
}

async function assertPaymentUtrAvailable(paymentUtr, { excludeRequestId } = {}) {
  const filter = {
    paymentUtr,
    status: { $in: ['pending', 'approved'] },
  };
  if (excludeRequestId) {
    filter._id = { $ne: excludeRequestId };
  }
  const existing = await SubscriptionChangeRequest.findOne(filter).lean();
  if (existing) {
    throw new AppError(
      'This UTR is already used on another subscription payment. Enter a different transaction ID.',
      400
    );
  }
}

async function buildSubscriptionPaymentPreview(
  vendor,
  requestedPlan,
  couponCode = ''
) {
  assertCanRequestSubscriptionChange(vendor);
  const { isSubscriptionUnlocked, subscriptionUnlockError } = require('./billing.service');
  if (!isSubscriptionUnlocked(vendor)) {
    throw subscriptionUnlockError(vendor);
  }
  assertSubscriptionBillingEnabled(vendor);

  const currentPlan = vendor.subscriptionPlan || 'basic';
  const renewingSamePlan =
    currentPlan === requestedPlan && isInSubscriptionRenewalWindow(vendor);

  if (
    currentPlan === requestedPlan &&
    getEffectiveSubscriptionActive(vendor) &&
    !renewingSamePlan
  ) {
    throw new AppError('You are already on this subscription plan', 400);
  }

  const originalAmount = getPlanPrice(requestedPlan);
  let amount = originalAmount;
  let couponDiscount = 0;
  let appliedCouponCode = '';

  const code = String(couponCode || '').trim();
  if (code) {
    const {
      validateCouponForApp,
    } = require('./couponApp.service');
    const validated = await validateCouponForApp({
      code,
      app: 'vendor',
      userId: String(vendor._id),
      orderAmount: originalAmount,
    });
    couponDiscount = Math.round(Number(validated.discountAmount) || 0);
    amount = Math.max(0, originalAmount - couponDiscount);
    appliedCouponCode = validated.coupon?.code || code.toUpperCase();
  }

  const { upiId, payeeName } = assertLaneCartUpiConfigured();
  const isRenewal = currentPlan === requestedPlan;
  const paymentNote = isRenewal
    ? `Lane Cart ${subscriptionPlanLabels[requestedPlan]} plan renewal`
    : `Lane Cart ${subscriptionPlanLabels[requestedPlan]} plan`;

  return {
    currentPlan,
    requestedPlan,
    amount,
    originalAmount,
    couponCode: appliedCouponCode,
    couponDiscount,
    upiId,
    payeeName,
    paymentNote,
    qrPayload: buildUpiQrPayload({
      upiId,
      payeeName,
      amount: Math.max(1, amount),
      note: paymentNote,
    }),
    currentPlanLabel: subscriptionPlanLabels[currentPlan] || currentPlan,
    requestedPlanLabel:
      subscriptionPlanLabels[requestedPlan] || requestedPlan,
  };
}

async function createSubscriptionChangeRequest(
  vendor,
  requestedPlan,
  paymentUtr,
  couponCode = ''
) {
  assertCanRequestSubscriptionChange(vendor);
  const { isSubscriptionUnlocked, subscriptionUnlockError } = require('./billing.service');
  if (!isSubscriptionUnlocked(vendor)) {
    throw subscriptionUnlockError(vendor);
  }
  assertSubscriptionBillingEnabled(vendor);

  const currentPlan = vendor.subscriptionPlan || 'basic';
  const renewingSamePlan =
    currentPlan === requestedPlan && isInSubscriptionRenewalWindow(vendor);

  if (
    currentPlan === requestedPlan &&
    getEffectiveSubscriptionActive(vendor) &&
    !renewingSamePlan
  ) {
    throw new AppError('You are already on this subscription plan', 400);
  }

  const existingPending = await SubscriptionChangeRequest.findOne({
    vendorId: vendor._id,
    status: 'pending',
  });

  if (existingPending) {
    if (existingPending.paymentUtr?.trim()) {
      throw new AppError(
        'You already have a payment waiting for admin verification. Open the pending request or cancel it before starting a new one.',
        400
      );
    }
    existingPending.status = 'cancelled';
    await existingPending.save();
  }

  const originalAmount = getPlanPrice(requestedPlan);
  let amount = originalAmount;
  let couponDiscount = 0;
  let appliedCouponCode = '';

  const code = String(couponCode || '').trim();
  if (code) {
    const {
      validateCouponForApp,
      redeemCouponForApp,
    } = require('./couponApp.service');
    const validated = await validateCouponForApp({
      code,
      app: 'vendor',
      userId: String(vendor._id),
      orderAmount: originalAmount,
    });
    couponDiscount = Math.round(Number(validated.discountAmount) || 0);
    amount = Math.max(0, originalAmount - couponDiscount);
    appliedCouponCode = validated.coupon?.code || code.toUpperCase();

    // Reserve redemption now so concurrent uses cannot oversell slots.
    await redeemCouponForApp({
      code: appliedCouponCode,
      app: 'vendor',
      userId: String(vendor._id),
      note: `subscription:${requestedPlan}`,
    });
  }

  const { upiId, payeeName } = assertLaneCartUpiConfigured();
  const isRenewal = currentPlan === requestedPlan;
  const paymentNote = isRenewal
    ? `Lane Cart ${subscriptionPlanLabels[requestedPlan]} plan renewal`
    : `Lane Cart ${subscriptionPlanLabels[requestedPlan]} plan`;
  const normalizedUtr = normalizePaymentUtr(paymentUtr);
  await assertPaymentUtrAvailable(normalizedUtr);

  const request = await SubscriptionChangeRequest.create({
    vendorId: vendor._id,
    currentPlan,
    requestedPlan,
    amount,
    originalAmount,
    couponCode: appliedCouponCode,
    couponDiscount,
    upiId,
    payeeName,
    payerUpiId: null,
    paymentUtr: normalizedUtr,
    utrSubmittedAt: new Date(),
    paymentNote,
    qrPayload: buildUpiQrPayload({
      upiId,
      payeeName,
      amount: Math.max(1, amount),
      note: paymentNote,
    }),
    status: 'pending',
  });

  return formatRequestPublic(request.toObject(), vendor);
}

function normalizePaymentUtr(utr) {
  const trimmed = utr?.trim().toUpperCase();
  if (!trimmed || trimmed.length < 8 || trimmed.length > 40) {
    throw new AppError(
      'Enter a valid UTR / transaction reference (8–40 characters)',
      400
    );
  }
  if (!/^[A-Z0-9]+$/.test(trimmed)) {
    throw new AppError('UTR should contain only letters and numbers', 400);
  }
  return trimmed;
}

async function submitPaymentUtr(vendorId, paymentUtr) {
  const request = await SubscriptionChangeRequest.findOne({
    vendorId,
    status: 'pending',
  });
  if (!request) {
    throw new AppError('No pending subscription request found', 404);
  }

  const normalizedUtr = normalizePaymentUtr(paymentUtr);
  await assertPaymentUtrAvailable(normalizedUtr, {
    excludeRequestId: request._id,
  });
  request.paymentUtr = normalizedUtr;
  request.utrSubmittedAt = new Date();
  await request.save();

  const vendor = await Vendor.findById(vendorId).lean();
  return formatRequestPublic(request.toObject(), vendor);
}

async function cancelPendingRequest(vendorId) {
  const request = await SubscriptionChangeRequest.findOne({
    vendorId,
    status: 'pending',
  });
  if (!request) {
    throw new AppError('No pending subscription request found', 404);
  }

  if (request.couponCode) {
    try {
      const { releaseCouponRedemption } = require('./couponApp.service');
      await releaseCouponRedemption({
        code: request.couponCode,
        app: 'vendor',
        userId: String(vendorId),
      });
    } catch (_) {
      // Non-fatal — cancel should still succeed.
    }
  }

  request.status = 'cancelled';
  await request.save();
  return formatRequestPublic(request.toObject());
}

async function approveSubscriptionRequest(requestId, adminId) {
  const request = await SubscriptionChangeRequest.findById(requestId);
  if (!request) throw new AppError('Subscription request not found', 404);
  if (request.status !== 'pending') {
    throw new AppError('Only pending requests can be approved', 400);
  }

  if (!request.paymentUtr?.trim()) {
    throw new AppError(
      'Vendor has not submitted payment UTR yet. Ask them to enter UTR after paying.',
      400
    );
  }

  const vendor = await Vendor.findById(request.vendorId);
  if (!vendor) throw new AppError('Vendor not found', 404);

  if ((vendor.billingMode || 'free') !== 'subscription') {
    throw new AppError('Vendor is not in subscription billing mode', 400);
  }

  const activatedAt = new Date();
  const currentExpiry = vendor.subscriptionExpiresAt
    ? new Date(vendor.subscriptionExpiresAt)
    : null;
  // Renewals during an active window stack from the current end date.
  const expiryBase =
    getEffectiveSubscriptionActive(vendor, activatedAt) &&
    currentExpiry &&
    currentExpiry.getTime() > activatedAt.getTime()
      ? currentExpiry
      : activatedAt;

  vendor.billingMode = 'subscription';
  vendor.billingModeForcedFree = false;
  vendor.subscriptionPlan = request.requestedPlan;
  vendor.subscriptionActive = true;
  vendor.subscriptionActivatedAt = activatedAt;
  vendor.subscriptionExpiresAt = getSubscriptionExpiryDate(expiryBase);
  await vendor.save();

  request.status = 'approved';
  request.reviewedBy = adminId;
  request.reviewedAt = new Date();
  await request.save();

  await SubscriptionChangeRequest.updateMany(
    {
      vendorId: vendor._id,
      status: 'pending',
      _id: { $ne: request._id },
    },
    { status: 'cancelled' }
  );

  return {
    request: await formatRequestPublic(request.toObject(), vendor),
    vendor: vendor.toPublicJSON(),
  };
}

async function rejectSubscriptionRequest(requestId, adminId, rejectionReason) {
  const request = await SubscriptionChangeRequest.findById(requestId);
  if (!request) throw new AppError('Subscription request not found', 404);
  if (request.status !== 'pending') {
    throw new AppError('Only pending requests can be rejected', 400);
  }

  request.status = 'rejected';
  request.rejectionReason =
    rejectionReason?.trim() || 'Payment could not be verified';
  request.reviewedBy = adminId;
  request.reviewedAt = new Date();
  await request.save();

  const vendor = await Vendor.findById(request.vendorId).lean();
  return {
    request: await formatRequestPublic(request.toObject(), vendor),
  };
}

async function listSubscriptionRequests({ status = 'pending' } = {}) {
  const filter = {};
  if (status && status !== 'all') {
    filter.status = status;
  }
  if (status === 'pending') {
    filter.paymentUtr = { $exists: true, $nin: [null, ''] };
  }

  const requests = await SubscriptionChangeRequest.find(filter)
    .sort({ createdAt: -1 })
    .limit(100)
    .lean();

  const vendorIds = [...new Set(requests.map((item) => String(item.vendorId)))];
  const vendors = await Vendor.find({ _id: { $in: vendorIds } }).lean();
  const vendorMap = Object.fromEntries(
    vendors.map((vendor) => [String(vendor._id), vendor])
  );

  return Promise.all(
    requests.map((request) =>
      formatRequestPublic(request, vendorMap[String(request.vendorId)])
    )
  );
}

module.exports = {
  buildUpiQrPayload,
  buildSubscriptionPaymentPreview,
  getPendingRequestForVendor,
  getLatestRequestForVendor,
  formatRequestPublic,
  createSubscriptionChangeRequest,
  submitPaymentUtr,
  cancelPendingRequest,
  approveSubscriptionRequest,
  rejectSubscriptionRequest,
  listSubscriptionRequests,
  SUBSCRIPTION_RENEWAL_WINDOW_DAYS,
};
