const { z } = require('zod');
const AppError = require('../utils/AppError');
const {
  createEnquiry,
  listEnquiries,
  getEnquiryStats,
  updateEnquiry,
} = require('../services/enquiry.service');

const createSchema = z.object({
  productName: z.string().trim().min(1).max(120),
  description: z.string().trim().max(1000).optional().default(''),
  market: z.string().trim().max(80).optional().default('Aminabad'),
  photoUrl: z.string().trim().max(500).optional().nullable(),
  customerName: z.string().trim().max(80).optional().default('Customer'),
  customerMobile: z.string().trim().max(20).optional().default(''),
  source: z.enum(['customer_app', 'admin', 'mock']).optional().default('customer_app'),
});

const updateSchema = z.object({
  status: z.enum(['searching', 'found', 'not_found']).optional(),
  responseNote: z.string().trim().max(1000).optional(),
  productName: z.string().trim().min(1).max(120).optional(),
  description: z.string().trim().max(1000).optional(),
});

async function createCustomerEnquiry(req, res, next) {
  try {
    const parsed = createSchema.safeParse(req.body);
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Invalid enquiry data',
        400
      );
    }

    const enquiry = await createEnquiry({
      ...parsed.data,
      photoUrl: parsed.data.photoUrl || '',
      source: 'customer_app',
    });

    res.status(201).json({
      success: true,
      message: 'Enquiry submitted',
      data: { enquiry },
    });
  } catch (error) {
    next(error);
  }
}

async function listEnquiriesForAdmin(req, res, next) {
  try {
    const status = req.query.status?.toString();
    const limit = Number(req.query.limit) || 100;
    const [enquiries, stats] = await Promise.all([
      listEnquiries({ status, limit }),
      getEnquiryStats(),
    ]);

    res.json({
      success: true,
      data: { enquiries, stats },
    });
  } catch (error) {
    next(error);
  }
}

async function updateEnquiryForAdmin(req, res, next) {
  try {
    const parsed = updateSchema.safeParse(req.body);
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Invalid enquiry update',
        400
      );
    }

    const enquiry = await updateEnquiry(req.params.id, parsed.data);

    res.json({
      success: true,
      message: 'Enquiry updated',
      data: { enquiry },
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  createCustomerEnquiry,
  listEnquiriesForAdmin,
  updateEnquiryForAdmin,
};
