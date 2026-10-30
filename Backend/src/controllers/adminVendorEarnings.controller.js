const {
  getAdminVendorEarningsSummary,
  getAdminVendorEarningsDetail,
} = require('../services/vendorEarnings.service');

async function getAdminVendorEarnings(req, res, next) {
  try {
    const data = await getAdminVendorEarningsSummary({
      period: req.query.period?.toString(),
    });
    res.json({ success: true, data });
  } catch (error) {
    next(error);
  }
}

async function getAdminVendorEarningsById(req, res, next) {
  try {
    const data = await getAdminVendorEarningsDetail({
      vendorId: req.params.id,
      period: req.query.period?.toString(),
    });
    res.json({ success: true, data });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getAdminVendorEarnings,
  getAdminVendorEarningsById,
};
