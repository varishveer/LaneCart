const {
  listRulesForAdmin,
  listCategoryOptions,
  createRule,
  updateRule,
  deleteRule,
} = require('../services/checkoutCharge.service');

async function getAdminCheckoutCharges(req, res, next) {
  try {
    const [rules, categories] = await Promise.all([
      listRulesForAdmin(),
      listCategoryOptions(),
    ]);
    res.json({
      success: true,
      data: { rules, categories },
    });
  } catch (error) {
    next(error);
  }
}

async function postAdminCheckoutCharge(req, res, next) {
  try {
    const rule = await createRule(req.body || {});
    res.status(201).json({ success: true, data: { rule } });
  } catch (error) {
    next(error);
  }
}

async function patchAdminCheckoutCharge(req, res, next) {
  try {
    const rule = await updateRule(req.params.id, req.body || {});
    res.json({ success: true, data: { rule } });
  } catch (error) {
    next(error);
  }
}

async function deleteAdminCheckoutCharge(req, res, next) {
  try {
    const result = await deleteRule(req.params.id);
    res.json({ success: true, data: result });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getAdminCheckoutCharges,
  postAdminCheckoutCharge,
  patchAdminCheckoutCharge,
  deleteAdminCheckoutCharge,
};
