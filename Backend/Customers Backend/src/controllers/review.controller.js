const {
  submitProductReview,
  getProductReviews,
  getMyReviews,
  listAdminReviews,
  updateAdminReviewStatus,
} = require('../services/review.service');

async function createReview(req, res, next) {
  try {
    const { productId } = req.params;
    const { orderId, deviceId, rating, comment, customerName } = req.body;

    const data = await submitProductReview({
      productId,
      orderId,
      deviceId: deviceId || req.query.deviceId,
      rating,
      comment,
      customerName,
    });

    res.status(201).json({
      success: true,
      message: 'Thank you! Your review has been submitted for admin approval.',
      data,
    });
  } catch (error) {
    next(error);
  }
}

async function listReviews(req, res, next) {
  try {
    const { productId } = req.params;
    const data = await getProductReviews(productId);

    res.json({
      success: true,
      data,
    });
  } catch (error) {
    next(error);
  }
}

async function listMyReviews(req, res, next) {
  try {
    const deviceId = req.query.deviceId?.toString();
    const reviews = await getMyReviews(deviceId);

    res.json({
      success: true,
      data: { reviews },
    });
  } catch (error) {
    next(error);
  }
}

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
  createReview,
  listReviews,
  listMyReviews,
  getAdminReviews,
  patchAdminReviewStatus,
};
