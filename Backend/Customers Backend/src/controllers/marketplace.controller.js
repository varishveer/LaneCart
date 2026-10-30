const {
  listMarketplaceProducts,
  listMarketplaceShops,
  getMarketplaceProductById,
  listMarketplaceMarkets,
} = require('../services/marketplace.service');

async function getMarketplaceProducts(req, res, next) {
  try {
    const market = req.query.market?.toString();
    const category = req.query.category?.toString();
    const categoryName = req.query.categoryName?.toString();
    const q = req.query.q?.toString();
    const minPrice = req.query.minPrice?.toString();
    const maxPrice = req.query.maxPrice?.toString();
    const inStockOnly = req.query.inStockOnly === 'true';

    const products = await listMarketplaceProducts({
      market,
      category,
      categoryName,
      q,
      minPrice,
      maxPrice,
      inStockOnly,
    });

    res.json({
      success: true,
      data: { products },
    });
  } catch (error) {
    next(error);
  }
}

async function getMarketplaceShops(req, res, next) {
  try {
    const market = req.query.market?.toString();
    const shops = await listMarketplaceShops({ market });

    res.json({
      success: true,
      data: { shops },
    });
  } catch (error) {
    next(error);
  }
}

async function getMarketplaceProduct(req, res, next) {
  try {
    const product = await getMarketplaceProductById(req.params.id);
    res.json({
      success: true,
      data: { product },
    });
  } catch (error) {
    next(error);
  }
}

async function getMarketplaceMarkets(req, res, next) {
  try {
    const markets = await listMarketplaceMarkets();
    res.json({
      success: true,
      data: { markets },
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getMarketplaceProducts,
  getMarketplaceShops,
  getMarketplaceProduct,
  getMarketplaceMarkets,
};
