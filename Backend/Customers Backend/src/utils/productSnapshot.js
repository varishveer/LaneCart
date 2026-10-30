const AppError = require('./AppError');

function normalizeProductSnapshot(raw = {}) {
  const productId = String(raw.productId || raw.id || '').trim();
  if (!productId) {
    throw new AppError('Each item needs a productId', 400);
  }
  if (/^mock[-_]/i.test(productId)) {
    throw new AppError('Preview products cannot be saved', 400);
  }

  const imageUrls = Array.isArray(raw.imageUrls)
    ? raw.imageUrls.map((url) => String(url || '').trim()).filter(Boolean)
    : [];
  const imageUrl =
    String(raw.imageUrl || '').trim() || imageUrls[0] || '';

  return {
    productId,
    vendorId: String(raw.vendorId || '').trim(),
    shopId: String(raw.shopId || '').trim(),
    shopName: String(raw.shopName || 'Shop').trim().slice(0, 120) || 'Shop',
    name: String(raw.name || 'Product').trim().slice(0, 160) || 'Product',
    category: String(raw.category || '').trim().slice(0, 80),
    categoryName: String(raw.categoryName || raw.category || '')
      .trim()
      .slice(0, 80),
    price: Math.max(0, Number(raw.price) || 0),
    minPrice:
      raw.minPrice == null || raw.minPrice === ''
        ? undefined
        : Math.max(0, Number(raw.minPrice) || 0),
    maxPrice:
      raw.maxPrice == null || raw.maxPrice === ''
        ? undefined
        : Math.max(0, Number(raw.maxPrice) || 0),
    imageUrl,
    imageUrls: imageUrls.length ? imageUrls : imageUrl ? [imageUrl] : [],
    market: String(raw.market || 'Aminabad').trim().slice(0, 80) || 'Aminabad',
    inStock: raw.inStock !== false,
    customerVisible: raw.customerVisible !== false,
    description: String(raw.description || '').trim().slice(0, 2000),
    details: String(raw.details || '').trim().slice(0, 4000),
  };
}

module.exports = { normalizeProductSnapshot };
