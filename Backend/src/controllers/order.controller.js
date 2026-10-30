const { z } = require('zod');
const AppError = require('../utils/AppError');
const {
  listVendorOrders,
  getVendorOrder,
  updateVendorOrderStatus,
  getVendorOrderStats,
  requiresClosureReason,
} = require('../services/order.service');

const statusSchema = z
  .object({
    status: z.enum([
      'new',
      'preparing',
      'ready',
      'out_for_delivery',
      'delivered',
      'cancelled',
      'return_requested',
      'returned',
      'exchange_requested',
      'exchanged',
    ]),
    closureReason: z.string().trim().max(500).optional(),
  })
  .superRefine((data, ctx) => {
    if (
      requiresClosureReason(data.status) &&
      (!data.closureReason || data.closureReason.trim().length < 3)
    ) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        message: 'Reason is required (at least 3 characters)',
        path: ['closureReason'],
      });
    }
  });

async function listOrders(req, res, next) {
  try {
    const status = req.query.status?.toString();
    const orders = await listVendorOrders(req.vendor._id, { status });
    const stats = await getVendorOrderStats(req.vendor._id);

    res.json({
      success: true,
      data: { orders, stats },
    });
  } catch (error) {
    next(error);
  }
}

async function getOrderStats(req, res, next) {
  try {
    const stats = await getVendorOrderStats(req.vendor._id);
    res.json({ success: true, data: { stats } });
  } catch (error) {
    next(error);
  }
}

async function getOrder(req, res, next) {
  try {
    const order = await getVendorOrder(req.vendor._id, req.params.id);
    res.json({ success: true, data: { order } });
  } catch (error) {
    next(error);
  }
}

async function updateOrderStatus(req, res, next) {
  try {
    const parsed = statusSchema.safeParse(req.body);
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Invalid status',
        400
      );
    }

    const order = await updateVendorOrderStatus(
      req.vendor._id,
      req.params.id,
      parsed.data.status,
      {
        closureReason: parsed.data.closureReason,
        closedBy: 'vendor',
      }
    );

    res.json({
      success: true,
      message: 'Order status updated',
      data: { order },
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  listOrders,
  getOrderStats,
  getOrder,
  updateOrderStatus,
};
