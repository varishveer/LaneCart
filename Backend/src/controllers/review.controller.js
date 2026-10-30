const {
  listAdminReviews,
  updateAdminReviewStatus,
} = require('../services/review.service');

async function getAdminReviews(req, res, next) {
  try {
    const status = req.query.status?.toString();
    const reviews = await listAdminReviews({ status });

    res.json({
      success: true,
      data: { reviews },
    });
  } catch (error) {
    next(error);
  }
}

async function patchAdminReviewStatus(req, res, next) {
  try {
    const { reviewId } = req.params;
    const { status } = req.body;

    const review = await updateAdminReviewStatus(reviewId, status);

    res.json({
      success: true,
      message: `Review ${status} successfully`,
      data: { review },
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getAdminReviews,
  patchAdminReviewStatus,
};
