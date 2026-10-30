const { z } = require('zod');
const AppError = require('../utils/AppError');
const { subscriptionPlans } = require('../utils/vendorConstants');
const {
  getPendingRequestForVendor,
  getLatestRequestForVendor,
  formatRequestPublic,
  buildSubscriptionPaymentPreview,
  createSubscriptionChangeRequest,
  cancelPendingRequest,
  approveSubscriptionRequest,
  rejectSubscriptionRequest,
  listSubscriptionRequests,
  submitPaymentUtr,
} = require('../services/subscription.service');

const utrField = z
  .string()
  .trim()
  .min(8, 'Enter a valid UTR / transaction reference (8–40 characters)')
  .max(40, 'UTR is too long')
  .regex(/^[A-Za-z0-9]+$/, 'UTR should contain only letters and numbers');

const planSchema = z.object({
  subscriptionPlan: z.enum(subscriptionPlans),
});

const requestSchema = planSchema.extend({
  paymentUtr: utrField,
  couponCode: z.string().trim().max(32).optional(),
});

const utrSchema = z.object({
  paymentUtr: utrField,
});

const rejectSchema = z.object({
  rejectionReason: z.string().trim().max(300).optional(),
});

async function getSubscriptionRequest(req, res, next) {
  try {
    const pending = await getPendingRequestForVendor(req.vendor._id);
    const latest = pending
      ? null
      : await getLatestRequestForVendor(req.vendor._id);
    res.json({
      success: true,
      data: {
        request: pending
          ? await formatRequestPublic(pending, req.vendor)
          : null,
        latest: latest
          ? await formatRequestPublic(latest, req.vendor)
          : null,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function getSubscriptionPaymentPreview(req, res, next) {
  try {
    const parsed = planSchema.safeParse({
      subscriptionPlan: req.query.subscriptionPlan,
    });
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Invalid subscription plan',
        400
      );
    }

    const preview = await buildSubscriptionPaymentPreview(
      req.vendor,
      parsed.data.subscriptionPlan,
      req.query.couponCode
    );

    res.json({
      success: true,
      data: { preview },
    });
  } catch (error) {
    next(error);
  }
}

async function requestSubscriptionChange(req, res, next) {
  try {
    const parsed = requestSchema.safeParse(req.body);
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Invalid subscription data',
        400
      );
    }

    const request = await createSubscriptionChangeRequest(
      req.vendor,
      parsed.data.subscriptionPlan,
      parsed.data.paymentUtr,
      parsed.data.couponCode || ''
    );

    res.status(201).json({
      success: true,
      message:
        'Payment request submitted with UTR. Waiting for admin verification.',
      data: { request },
    });
  } catch (error) {
    next(error);
  }
}

async function submitSubscriptionPaymentUtr(req, res, next) {
  try {
    const parsed = utrSchema.safeParse(req.body);
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Invalid UTR data',
        400
      );
    }

    const request = await submitPaymentUtr(
      req.vendor._id,
      parsed.data.paymentUtr
    );

    res.json({
      success: true,
      message: 'UTR updated. Waiting for admin verification.',
      data: { request },
    });
  } catch (error) {
    next(error);
  }
}

async function cancelSubscriptionRequest(req, res, next) {
  try {
    await cancelPendingRequest(req.vendor._id);
    res.json({
      success: true,
      message: 'Subscription change request cancelled',
    });
  } catch (error) {
    next(error);
  }
}

async function adminListSubscriptionRequests(req, res, next) {
  try {
    const status = req.query.status || 'pending';
    const requests = await listSubscriptionRequests({ status });
    res.json({
      success: true,
      data: { requests },
    });
  } catch (error) {
    next(error);
  }
}

async function adminApproveSubscriptionRequest(req, res, next) {
  try {
    const result = await approveSubscriptionRequest(
      req.params.id,
      req.admin._id
    );
    res.json({
      success: true,
      message: `${result.request.requestedPlanLabel || result.request.requestedPlan} plan activated for vendor`,
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

async function adminRejectSubscriptionRequest(req, res, next) {
  try {
    const parsed = rejectSchema.safeParse(req.body || {});
    if (!parsed.success) {
      throw new AppError('Invalid rejection data', 400);
    }

    const result = await rejectSubscriptionRequest(
      req.params.id,
      req.admin._id,
      parsed.data.rejectionReason
    );
    res.json({
      success: true,
      message: 'Subscription change request rejected',
      data: result,
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getSubscriptionRequest,
  getSubscriptionPaymentPreview,
  requestSubscriptionChange,
  submitSubscriptionPaymentUtr,
  cancelSubscriptionRequest,
  adminListSubscriptionRequests,
  adminApproveSubscriptionRequest,
  adminRejectSubscriptionRequest,
};
