const Enquiry = require('../models/Enquiry');
const AppError = require('../utils/AppError');

async function generateEnquiryNumber() {
  const count = await Enquiry.countDocuments();
  return `#ENQ-${String(count + 1).padStart(5, '0')}`;
}

async function createEnquiry(payload = {}) {
  const productName = payload.productName?.trim();
  if (!productName) {
    throw new AppError('Product name is required', 400);
  }

  const enquiry = await Enquiry.create({
    enquiryNumber: await generateEnquiryNumber(),
    productName,
    description: payload.description?.trim() || '',
    market: payload.market?.trim() || 'Aminabad',
    photoUrl: payload.photoUrl?.trim() || '',
    customerName: payload.customerName?.trim() || 'Customer',
    customerMobile: payload.customerMobile?.trim() || '',
    status: 'searching',
    responseNote: '',
    source: payload.source || 'customer_app',
    updates: [
      {
        title: 'Enquiry received',
        detail: 'Lane Cart will search local shops for this product.',
        at: new Date(),
      },
      {
        title: 'Searching market',
        detail: 'Looking across Aminabad vendors.',
        at: new Date(),
      },
    ],
  });

  return enquiry.toPublicJSON();
}

async function listEnquiries({ status, limit = 100 } = {}) {
  const filter = {};
  if (status) filter.status = status;

  const rows = await Enquiry.find(filter)
    .sort({ createdAt: -1 })
    .limit(Math.min(Number(limit) || 100, 200));

  return rows.map((row) => row.toPublicJSON());
}

async function getEnquiryStats() {
  const [total, searching, found, notFound] = await Promise.all([
    Enquiry.countDocuments(),
    Enquiry.countDocuments({ status: 'searching' }),
    Enquiry.countDocuments({ status: 'found' }),
    Enquiry.countDocuments({ status: 'not_found' }),
  ]);

  return { total, searching, found, notFound };
}

async function updateEnquiry(enquiryId, payload = {}) {
  const enquiry = await Enquiry.findById(enquiryId);
  if (!enquiry) throw new AppError('Enquiry not found', 404);

  if (payload.productName !== undefined) {
    const name = payload.productName.trim();
    if (!name) throw new AppError('Product name is required', 400);
    enquiry.productName = name;
  }

  if (payload.description !== undefined) {
    enquiry.description = payload.description.trim();
  }

  if (payload.responseNote !== undefined) {
    enquiry.responseNote = payload.responseNote.trim();
  }

  if (payload.status) {
    const next = payload.status;
    if (!['searching', 'found', 'not_found'].includes(next)) {
      throw new AppError('Invalid enquiry status', 400);
    }

    if (enquiry.status !== next) {
      enquiry.status = next;
      const titles = {
        searching: 'Searching again',
        found: 'Found in market',
        not_found: 'Not available',
      };
      const details = {
        searching: 'Admin marked this enquiry as searching.',
        found: payload.responseNote?.trim() || 'A matching product was found.',
        not_found:
          payload.responseNote?.trim() ||
          'No exact match was found for this enquiry.',
      };
      enquiry.updates.push({
        title: titles[next],
        detail: details[next],
        at: new Date(),
      });
    }
  }

  await enquiry.save();
  return enquiry.toPublicJSON();
}

module.exports = {
  createEnquiry,
  listEnquiries,
  getEnquiryStats,
  updateEnquiry,
};
