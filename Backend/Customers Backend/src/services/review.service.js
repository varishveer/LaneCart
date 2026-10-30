const Product = require('../models/Product');
const CartOrder = require('../models/CartOrder');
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

async function submitProductReview({
  productId,
  orderId,
  deviceId,
  rating,
  comment,
  customerName,
}) {
  const pId = String(productId || '').trim();
  if (!pId || !/^[a-f\d]{24}$/i.test(pId)) {
    throw new AppError('Invalid product ID', 400);
  }

  const numericRating = Number(rating);
  if (isNaN(numericRating) || numericRating < 1 || numericRating > 5) {
    throw new AppError('Rating must be between 1 and 5 stars', 400);
  }

  const product = await Product.findById(pId);
  if (!product || !product.isActive) {
    throw new AppError('Product not found', 404);
  }

  const vendor = await Vendor.findById(product.vendorId);

  const devId = String(deviceId || '').trim();
  const ordId = String(orderId || '').trim();

  // Verify that customer actually purchased this product
  const query = {
    $or: [
      { _id: /^[a-f\d]{24}$/i.test(ordId) ? ordId : null },
      { orderNumber: ordId },
      { deviceId: devId },
    ].filter(Boolean),
    'items.productId': pId,
  };

  const matchingOrder = await CartOrder.findOne(query);
  if (!matchingOrder) {
    throw new AppError(
      'Only customers who have purchased this product can submit a review',
      403
    );
  }

  const effectiveOrderId = matchingOrder.orderNumber || matchingOrder._id.toString();
  const effectiveName =
    customerName?.trim() || matchingOrder.customerName || 'Verified Buyer';

  // Upsert review (resets status to pending upon edit so admin can re-review)
  let review = await ProductReview.findOne({
    productId: product._id,
    $or: [{ orderId: effectiveOrderId }, { deviceId: devId }],
  });

  if (review) {
    review.rating = numericRating;
    review.comment = String(comment || '').trim();
    review.customerName = effectiveName;
    review.productName = product.name;
    review.vendorId = vendor ? vendor._id.toString() : '';
    review.vendorName = vendor ? vendor.shopName : 'Vendor';
    review.vendorMarket = vendor ? vendor.market : 'Aminabad';
    review.status = 'pending';
    await review.save();
  } else {
    review = await ProductReview.create({
      productId: product._id,
      productName: product.name,
      vendorId: vendor ? vendor._id.toString() : '',
      vendorName: vendor ? vendor.shopName : 'Vendor',
      vendorMarket: vendor ? vendor.market : 'Aminabad',
      orderId: effectiveOrderId,
      deviceId: devId || 'unknown_device',
      customerName: effectiveName,
      rating: numericRating,
      comment: String(comment || '').trim(),
      verifiedPurchase: true,
      status: 'pending',
    });
  }

  return {
    review: {
      id: review._id.toString(),
      productId: review.productId.toString(),
      productName: review.productName,
      vendorName: review.vendorName,
      vendorMarket: review.vendorMarket,
      orderId: review.orderId,
      customerName: review.customerName,
      rating: review.rating,
      comment: review.comment,
      status: review.status,
      createdAt: review.createdAt,
    },
    message: 'Review submitted and sent for admin approval',
  };
}

async function getProductReviews(productId) {
  const pId = String(productId || '').trim();
  if (!pId || !/^[a-f\d]{24}$/i.test(pId)) {
    throw new AppError('Invalid product ID', 400);
  }

  const product = await Product.findById(pId);
  if (!product) {
    throw new AppError('Product not found', 404);
  }

  // Only return approved reviews for live display
  const reviews = await ProductReview.find({
    productId: product._id,
    status: 'approved',
  })
    .sort({ createdAt: -1 })
    .limit(50);

  const formattedReviews = reviews.map((r) => ({
    id: r._id.toString(),
    customerName: r.customerName || 'Verified Buyer',
    rating: r.rating,
    comment: r.comment || '',
    verifiedPurchase: r.verifiedPurchase !== false,
    createdAt: r.createdAt,
  }));

  return {
    productId: product._id.toString(),
    averageRating: product.averageRating || 5.0,
    reviewCount: product.reviewCount || formattedReviews.length,
    reviews: formattedReviews,
  };
}

async function getMyReviews(deviceId) {
  const devId = String(deviceId || '').trim();
  if (!devId) return [];

  const reviews = await ProductReview.find({ deviceId: devId }).sort({
    createdAt: -1,
  });

  return reviews.map((r) => ({
    id: r._id.toString(),
    productId: r.productId.toString(),
    orderId: r.orderId,
    rating: r.rating,
    comment: r.comment,
    status: r.status,
    createdAt: r.createdAt,
  }));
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
  submitProductReview,
  getProductReviews,
  getMyReviews,
  listAdminReviews,
  updateAdminReviewStatus,
};
