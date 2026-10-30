const Product = require('../models/Product');
const CartOrder = require('../../Customers Backend/src/models/CartOrder');
const Vendor = require('../models/Vendor');
const ProductReview = require('../models/ProductReview');
const AppError = require('../utils/AppError');

async function recalculateProductRating(productId) {
  const product = await Product.findById(productId);
  if (!product) return;

  const approvedReviews = await ProductReview.find({
    productId: product._id,
    status: 'approved',
  });

  const reviewCount = approvedReviews.length;
  const totalRating = approvedReviews.reduce((sum, r) => sum + r.rating, 0);
  const averageRating =
    reviewCount > 0 ? Number((totalRating / reviewCount).toFixed(1)) : 5.0;

  product.averageRating = averageRating;
  product.reviewCount = reviewCount;
  await product.save();

  return { averageRating, reviewCount };
}

async function listAdminReviews({ status } = {}) {
  const filter = {};
  if (status && ['pending', 'approved', 'rejected'].includes(status)) {
    filter.status = status;
  }

  const reviews = await ProductReview.find(filter).sort({ createdAt: -1 });

  return reviews.map((r) => ({
    id: r._id.toString(),
    productId: r.productId.toString(),
    productName: r.productName || 'Product',
    vendorId: r.vendorId,
    vendorName: r.vendorName || 'Shop',
    vendorMarket: r.vendorMarket || 'Market',
    orderId: r.orderId,
    customerName: r.customerName || 'Customer',
    rating: r.rating,
    comment: r.comment || '',
    status: r.status || 'pending',
    createdAt: r.createdAt,
  }));
}

async function updateAdminReviewStatus(reviewId, status) {
  const rId = String(reviewId || '').trim();
  if (!rId || !/^[a-f\d]{24}$/i.test(rId)) {
    throw new AppError('Invalid review ID', 400);
  }

  if (!['approved', 'rejected', 'pending'].includes(status)) {
    throw new AppError('Invalid status value', 400);
  }

  const review = await ProductReview.findById(rId);
  if (!review) {
    throw new AppError('Review not found', 404);
  }

  review.status = status;
  await review.save();

  // Recalculate product rating & count for live display
  await recalculateProductRating(review.productId);

  return {
    id: review._id.toString(),
    productId: review.productId.toString(),
    productName: review.productName,
    vendorName: review.vendorName,
    vendorMarket: review.vendorMarket,
    rating: review.rating,
    comment: review.comment,
    status: review.status,
    updatedAt: review.updatedAt,
  };
}

module.exports = {
  listAdminReviews,
  updateAdminReviewStatus,
};
