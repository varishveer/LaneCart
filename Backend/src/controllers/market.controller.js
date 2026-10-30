const MarketplaceMarket = require('../models/MarketplaceMarket');
const AppError = require('../utils/AppError');

async function listPublicMarkets(req, res, next) {
  try {
    const markets = await MarketplaceMarket.find({ isActive: true })
      .sort({ sortOrder: 1, name: 1 })
      .lean();

    const marketNames = markets.map((m) => m.name);

    res.json({
      success: true,
      data: {
        markets,
        marketNames,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function listAdminMarkets(req, res, next) {
  try {
    const markets = await MarketplaceMarket.find({})
      .sort({ sortOrder: 1, createdAt: -1 })
      .lean();

    res.json({
      success: true,
      data: { markets },
    });
  } catch (error) {
    next(error);
  }
}

async function createMarket(req, res, next) {
  try {
    const { name, city, sortOrder } = req.body;
    const cleanName = String(name || '').trim();

    if (!cleanName) {
      throw new AppError('Market location name is required', 400);
    }

    const existing = await MarketplaceMarket.findOne({
      name: { $regex: new RegExp(`^${cleanName}$`, 'i') },
    });

    if (existing) {
      throw new AppError('A market location with this name already exists', 400);
    }

    const market = await MarketplaceMarket.create({
      name: cleanName,
      slug: cleanName.toLowerCase().replace(/[^a-z0-9]+/g, '-'),
      city: String(city || 'Lucknow').trim(),
      sortOrder: Number(sortOrder) || 0,
      isActive: true,
    });

    res.status(201).json({
      success: true,
      message: 'Market location created successfully',
      data: { market },
    });
  } catch (error) {
    next(error);
  }
}

async function updateMarket(req, res, next) {
  try {
    const { id } = req.params;
    const { name, city, sortOrder, isActive } = req.body;

    const market = await MarketplaceMarket.findById(id);
    if (!market) {
      throw new AppError('Market location not found', 404);
    }

    if (name && String(name).trim()) {
      const cleanName = String(name).trim();
      const existing = await MarketplaceMarket.findOne({
        _id: { $ne: id },
        name: { $regex: new RegExp(`^${cleanName}$`, 'i') },
      });
      if (existing) {
        throw new AppError('A market location with this name already exists', 400);
      }
      market.name = cleanName;
      market.slug = cleanName.toLowerCase().replace(/[^a-z0-9]+/g, '-');
    }

    if (city !== undefined) market.city = String(city).trim();
    if (sortOrder !== undefined) market.sortOrder = Number(sortOrder) || 0;
    if (isActive !== undefined) market.isActive = Boolean(isActive);

    await market.save();

    res.json({
      success: true,
      message: 'Market location updated successfully',
      data: { market },
    });
  } catch (error) {
    next(error);
  }
}

async function deleteMarket(req, res, next) {
  try {
    const { id } = req.params;
    const market = await MarketplaceMarket.findByIdAndDelete(id);
    if (!market) {
      throw new AppError('Market location not found', 404);
    }

    res.json({
      success: true,
      message: 'Market location deleted successfully',
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  listPublicMarkets,
  listAdminMarkets,
  createMarket,
  updateMarket,
  deleteMarket,
};
