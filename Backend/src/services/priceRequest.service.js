const PriceRequest = require('../models/PriceRequest');
const AppError = require('../utils/AppError');

async function listVendorPriceRequests(vendorId, { status } = {}) {
  const id = String(vendorId);
  const filter = { vendorId: id };
  if (status && status !== 'all') filter.status = String(status);
  const rows = await PriceRequest.find(filter).sort({ createdAt: -1 }).limit(100);
  return rows.map((row) => row.toPublicJSON());
}

async function updateVendorPriceRequest({
  vendorId,
  requestId,
  status,
  vendorNote,
}) {
  const id = String(vendorId);
  const row = await PriceRequest.findById(requestId);
  if (!row || String(row.vendorId) !== id) {
    throw new AppError('Price request not found', 404);
  }

  if (status) {
    const allowed = ['pending', 'accepted', 'rejected'];
    if (!allowed.includes(status)) {
      throw new AppError('Invalid status', 400);
    }
    row.status = status;
  }
  if (vendorNote !== undefined) {
    row.vendorNote = String(vendorNote || '').trim().slice(0, 500);
  }
  await row.save();
  return row.toPublicJSON();
}

module.exports = {
  listVendorPriceRequests,
  updateVendorPriceRequest,
};
