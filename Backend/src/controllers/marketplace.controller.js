const {
  listMarketplaceProducts,
  listMarketplaceShops,
  getMarketplaceOverview,
} = require('../services/marketplace.service');
const CartOrder = require('../models/CartOrder');
const { getEnquiryStats } = require('../services/enquiry.service');

function cartOrderStats(rows) {
  const activeStatuses = ['placed', 'confirming', 'out_for_delivery'];
  return {
    total: rows.length,
    active: rows.filter((row) => activeStatuses.includes(row.status)).length,
    delivered: rows.filter((row) => row.status === 'delivered').length,
    cancelled: rows.filter((row) => row.status === 'cancelled').length,
  };
}

async function getAdminMarketplaceOverview(req, res, next) {
  try {
    const marketRaw = req.query.market?.toString() || '';
    const market =
      !marketRaw || marketRaw === 'all' || marketRaw === 'All'
        ? undefined
        : marketRaw;
    const [overview, recentOrders, enquiryStats] = await Promise.all([
      getMarketplaceOverview({ market }),
      CartOrder.find({})
        .sort({ createdAt: -1 })
        .limit(200)
        .then((rows) => rows.map((row) => row.toPublicJSON())),
      getEnquiryStats(),
    ]);

    res.json({
      success: true,
      data: {
        ...overview,
        orderStats: cartOrderStats(recentOrders),
        enquiryStats,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function listMarketplaceOrdersForAdmin(req, res, next) {
  try {
    const status = req.query.status?.toString();
    const limit = Math.min(200, Number(req.query.limit) || 80);
    const filter = {};
    if (status && status !== 'all') {
      filter.status = String(status).trim();
    }

    const orders = await CartOrder.find(filter)
      .sort({ createdAt: -1 })
      .limit(limit);
    const rows = orders.map((order) => order.toPublicJSON());

    res.json({
      success: true,
      data: {
        orders: rows,
        stats: cartOrderStats(rows),
      },
    });
  } catch (error) {
    next(error);
  }
}

async function getMarketplaceProducts(req, res, next) {
  try {
    const market = req.query.market?.toString();
    const category = req.query.category?.toString();
    const categoryName = req.query.categoryName?.toString();

    const products = await listMarketplaceProducts({
      market:
        !market || market === 'all' || market === 'All' ? undefined : market,
      category,
      categoryName,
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
    const shops = await listMarketplaceShops({
      market:
        !market || market === 'all' || market === 'All' ? undefined : market,
    });

    res.json({
      success: true,
      data: { shops },
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getAdminMarketplaceOverview,
  listMarketplaceOrdersForAdmin,
  getMarketplaceProducts,
  getMarketplaceShops,
};
