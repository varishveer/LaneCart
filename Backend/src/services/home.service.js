const mongoose = require('mongoose');
const ProductCategory = require('../models/ProductCategory');
const Product = require('../models/Product');
const Order = require('../models/Order');
const {
  buildCatalogLimits,
  buildCatalogCompliance,
  getCatalogUsage,
} = require('./catalog.service');
const { buildBillingState, syncSubscriptionStatus, syncVendorSalesCounts } = require('./billing.service');

function toValidObjectId(vendorId) {
  if (!vendorId) return null;
  const str = typeof vendorId === 'object' && vendorId._id ? String(vendorId._id) : String(vendorId);
  if (mongoose.Types.ObjectId.isValid(str)) {
    return new mongoose.Types.ObjectId(str);
  }
  return null;
}

async function getVendorStats(vendorId) {
  const startOfMonth = new Date();
  startOfMonth.setDate(1);
  startOfMonth.setHours(0, 0, 0, 0);
  const vendorObjectId = toValidObjectId(vendorId);

  if (!vendorObjectId) {
    return { totalOrders: 0, monthlySales: 0 };
  }

  const [totalOrders, monthlySalesAgg] = await Promise.all([
    Order.countDocuments({
      vendorId: vendorObjectId,
      status: { $nin: ['cancelled'] },
    }),
    Order.aggregate([
      {
        $match: {
          vendorId: vendorObjectId,
          status: { $in: ['delivered', 'completed'] },
          createdAt: { $gte: startOfMonth },
        },
      },
      { $group: { _id: null, total: { $sum: '$totalAmount' } } },
    ]),
  ]);

  return {
    totalOrders,
    monthlySales: monthlySalesAgg[0]?.total || 0,
  };
}

async function listCategories(vendorId) {
  return ProductCategory.find({ vendorId, isActive: true })
    .sort({ sortOrder: 1, createdAt: 1 })
    .lean();
}

async function listProducts(vendorId, categoryName, { admin = false } = {}) {
  const filter = { vendorId, isActive: true };
  if (categoryName && categoryName !== 'All Products') {
    filter.categoryName = categoryName;
  }

  const products = await Product.find(filter).sort({ createdAt: -1 });
  return products.map((product) =>
    admin && typeof product.toAdminJSON === 'function'
      ? product.toAdminJSON()
      : product.toPublicJSON()
  );
}

async function listCustomerVisibleProducts(vendor, categoryName) {
  const { isVendorVisibleToCustomersAsync } = require('./billing.service');
  if (!(await isVendorVisibleToCustomersAsync(vendor))) {
    return [];
  }
  return listProducts(vendor._id || vendor, categoryName);
}

async function buildHomePayload(vendor, { admin = false } = {}) {
  await syncSubscriptionStatus(vendor);
  await syncVendorSalesCounts(vendor);

  const vendorId = vendor._id;
  const [stats, categories, products, catalogUsage, catalogCompliance] =
    await Promise.all([
      getVendorStats(vendorId),
      listCategories(vendorId),
      listProducts(vendorId, undefined, { admin }),
      getCatalogUsage(vendorId),
      buildCatalogCompliance(vendor),
    ]);

  return {
    shop: {
      id: vendor._id,
      shopId: vendor.shopId,
      shopName: vendor.shopName,
      shopTagline:
        vendor.shopTagline || "Lucknow's authentic heritage craftsmanship",
      ownerName: vendor.ownerName,
      mobile: vendor.mobile,
      market: vendor.market,
      category: vendor.category,
      location: vendor.location || '',
      description: vendor.description || '',
      subscriptionPlan: vendor.subscriptionPlan || 'basic',
      shopPhotoUrl: vendor.shopPhotoUrl,
      status: vendor.status,
    },
    billing: buildBillingState(vendor, { catalogCompliance }),
    stats,
    categories: categories.map((item) => ({
      id: item._id,
      name: item.name,
    })),
    products,
    catalogLimits: buildCatalogLimits(vendor),
    catalogUsage,
    catalogCompliance,
  };
}

module.exports = {
  getVendorStats,
  listCategories,
  listProducts,
  listCustomerVisibleProducts,
  buildHomePayload,
};
