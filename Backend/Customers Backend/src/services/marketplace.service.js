const Vendor = require('../models/Vendor');
const Product = require('../models/Product');
const AppError = require('../utils/AppError');
const { resolvePublicMediaUrl } = require('../utils/publicUrl');
const { isVendorVisibleToCustomersAsync } = require('./visibility.service');

function toCustomerProduct(product, vendor, customerVisible) {
  const json = product.toPublicJSON();
  const inStock = customerVisible && json.inStock !== false;

  return {
    ...json,
    inStock,
    customerVisible,
    shopName: vendor.shopName,
    shopId: vendor.shopId,
    vendorId: vendor._id.toString(),
    market: vendor.market,
    category: vendor.category,
  };
}

function normalizeCategoryText(value) {
  return String(value || '')
    .toLowerCase()
    .replace(/&/g, ' and ')
    .replace(/[^a-z0-9]+/g, ' ')
    .trim();
}

function browseLaneTokens(filterCategory) {
  const normalized = normalizeCategoryText(filterCategory);
  if (!normalized || normalized === 'all' || normalized === 'all products') {
    return [];
  }

  const aliasMap = {
    'chikan and embroidery': ['chikan', 'embroid'],
    'women s fashion': ['women', 'fashion', 'clothing', 'kurta', 'saree', 'apparel'],
    'toys and gifts': ['toy', 'gift'],
    'decorative items': ['decor', 'craft', 'handicraft'],
    'artificial jewelry': ['jewel', 'accessories', 'artificial'],
  };

  if (aliasMap[normalized]) return aliasMap[normalized];

  return normalized.split(' ').filter((token) => token.length > 2);
}

function categoryMatchesBrowseLane(productCategoryName, vendorCategoryName, filterCategory) {
  const filter = String(filterCategory || '').trim();
  if (!filter || /^all$/i.test(filter) || /^all products$/i.test(filter)) return true;

  const product = normalizeCategoryText(productCategoryName);
  const vendorCat = normalizeCategoryText(vendorCategoryName);
  const normalizedFilter = normalizeCategoryText(filterCategory);

  if (product === normalizedFilter || vendorCat === normalizedFilter) return true;
  if (product && (product.includes(normalizedFilter) || normalizedFilter.includes(product))) {
    return true;
  }
  if (vendorCat && (vendorCat.includes(normalizedFilter) || normalizedFilter.includes(vendorCat))) {
    return true;
  }

  const tokens = browseLaneTokens(filter);
  if (tokens.length === 0) return true;
  return tokens.some((token) => product.includes(token) || vendorCat.includes(token));
}

function applyProductFilters(products, filters = {}) {
  let list = products;

  const q = String(filters.q || '').trim().toLowerCase();
  if (q) {
    const searchWords = q.split(/\s+/).filter(Boolean);
    list = list.filter((product) => {
      const haystack = [
        product.name,
        product.description,
        product.details,
        product.categoryName,
        product.category,
        product.shopName,
        product.market,
        Array.isArray(product.availableSizes) ? product.availableSizes.join(' ') : '',
      ]
        .filter(Boolean)
        .join(' ')
        .toLowerCase();
      return searchWords.every((word) => haystack.includes(word));
    });
  }

  const minPrice =
    filters.minPrice == null || filters.minPrice === ''
      ? null
      : Number(filters.minPrice);
  if (minPrice != null && !Number.isNaN(minPrice)) {
    list = list.filter((product) => (product.price || 0) >= minPrice);
  }

  const maxPrice =
    filters.maxPrice == null || filters.maxPrice === ''
      ? null
      : Number(filters.maxPrice);
  if (maxPrice != null && !Number.isNaN(maxPrice)) {
    list = list.filter((product) => (product.price || 0) <= maxPrice);
  }

  if (filters.inStockOnly) {
    list = list.filter((product) => product.inStock !== false);
  }

  return list;
}

async function listMarketplaceProducts({
  market,
  category,
  categoryName,
  q,
  minPrice,
  maxPrice,
  inStockOnly,
} = {}) {
  const vendorFilter = { status: { $in: ['active', 'pending'] } };
  if (market && market.trim() && !/^all/i.test(market.trim())) {
    vendorFilter.market = market.trim();
  }

  const vendors = await Vendor.find(vendorFilter).sort({ shopName: 1 });
  const products = [];

  const browseCategory = String(categoryName || category || '').trim();

  for (const vendor of vendors) {
    const customerVisible = await isVendorVisibleToCustomersAsync(vendor);
    if (!customerVisible) continue;

    const productFilter = {
      vendorId: vendor._id,
      isActive: true,
    };

    const vendorProducts = await Product.find(productFilter).sort({
      createdAt: -1,
    });

    for (const product of vendorProducts) {
      if (
        browseCategory &&
        !categoryMatchesBrowseLane(product.categoryName, vendor.category, browseCategory)
      ) {
        continue;
      }

      products.push(toCustomerProduct(product, vendor, customerVisible));
    }
  }

  return applyProductFilters(products, {
    q,
    minPrice,
    maxPrice,
    inStockOnly,
  });
}

async function listMarketplaceShops({ market } = {}) {
  const vendorFilter = { status: { $in: ['active', 'pending'] } };
  if (market && market.trim() && !/^all/i.test(market.trim())) {
    vendorFilter.market = market.trim();
  }

  const vendors = await Vendor.find(vendorFilter).sort({ shopName: 1 });
  const shops = [];

  for (const vendor of vendors) {
    const customerVisible = await isVendorVisibleToCustomersAsync(vendor);
    if (!customerVisible) continue;

    const productCount = await Product.countDocuments({
      vendorId: vendor._id,
      isActive: true,
    });

    shops.push({
      id: vendor._id.toString(),
      shopId: vendor.shopId,
      shopName: vendor.shopName,
      shopTagline:
        vendor.shopTagline || "Lucknow's authentic heritage craftsmanship",
      category: vendor.category,
      market: vendor.market,
      shopPhotoUrl: resolvePublicMediaUrl(vendor.shopPhotoUrl),
      productCount,
      customerVisible,
    });
  }

  return shops;
}

async function getMarketplaceOverview({ market } = {}) {
  const [products, shops] = await Promise.all([
    listMarketplaceProducts({ market }),
    listMarketplaceShops({ market }),
  ]);

  const activeVendors = await Vendor.countDocuments({
    status: 'active',
    ...(market ? { market } : {}),
  });

  // Admin UI expects `topProducts` (sorted by sales / newest).
  const topProducts = [...products]
    .sort((a, b) => {
      const salesDiff =
        (Number(b.salesCount) || 0) - (Number(a.salesCount) || 0);
      if (salesDiff !== 0) return salesDiff;
      return String(b.createdAt || '').localeCompare(String(a.createdAt || ''));
    })
    .slice(0, 24);

  return {
    market: market || 'All',
    visibleShops: shops.length,
    visibleProducts: products.length,
    activeVendors,
    shops,
    products,
    topProducts,
  };
}

async function getMarketplaceProductById(productId) {
  const id = String(productId || '').trim();
  if (!id || !/^[a-f\d]{24}$/i.test(id)) {
    throw new AppError('Product not found', 404);
  }

  const product = await Product.findOne({ _id: id, isActive: true });
  if (!product) {
    throw new AppError('Product not found', 404);
  }

  const vendor = await Vendor.findById(product.vendorId);
  if (!vendor || !['active', 'pending'].includes(vendor.status)) {
    throw new AppError('Product not found', 404);
  }

  const customerVisible = await isVendorVisibleToCustomersAsync(vendor);
  if (!customerVisible) {
    throw new AppError('Product not available', 404);
  }

  return toCustomerProduct(product, vendor, customerVisible);
}

async function listMarketplaceMarkets() {
  const activeMarkets = await Vendor.distinct('market', { status: 'active' });
  const presetMarkets = [
    'Aminabad',
    'Chowk',
    'Hazratganj',
    'Alambagh',
    'Gomti Nagar',
    'Charbagh',
    'Indira Nagar',
  ];
  const combined = Array.from(
    new Set([
      ...activeMarkets.map((m) => m?.trim()).filter(Boolean),
      ...presetMarkets,
    ])
  );
  return combined;
}

module.exports = {
  listMarketplaceProducts,
  listMarketplaceShops,
  getMarketplaceOverview,
  getMarketplaceProductById,
  listMarketplaceMarkets,
};
