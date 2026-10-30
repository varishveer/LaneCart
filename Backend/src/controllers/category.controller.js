const MarketplaceCategory = require('../models/MarketplaceCategory');
const AppError = require('../utils/AppError');

async function listPublicCategories(req, res, next) {
  try {
    const categories = await MarketplaceCategory.find({ isActive: true })
      .sort({ sortOrder: 1, name: 1 })
      .lean();

    const categoryNames = categories.map((c) => c.name);

    res.json({
      success: true,
      data: {
        categories,
        categoryNames,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function listAdminCategories(req, res, next) {
  try {
    const categories = await MarketplaceCategory.find({})
      .sort({ sortOrder: 1, createdAt: -1 })
      .lean();

    res.json({
      success: true,
      data: { categories },
    });
  } catch (error) {
    next(error);
  }
}

async function createCategory(req, res, next) {
  try {
    const { name, icon, sortOrder } = req.body;
    const cleanName = String(name || '').trim();

    if (!cleanName) {
      throw new AppError('Category name is required', 400);
    }

    const existing = await MarketplaceCategory.findOne({
      name: { $regex: new RegExp(`^${cleanName}$`, 'i') },
    });

    if (existing) {
      throw new AppError('A category with this name already exists', 400);
    }

    const category = await MarketplaceCategory.create({
      name: cleanName,
      slug: cleanName.toLowerCase().replace(/[^a-z0-9]+/g, '-'),
      icon: String(icon || 'category').trim(),
      sortOrder: Number(sortOrder) || 0,
      isActive: true,
    });

    res.status(201).json({
      success: true,
      message: 'Category created successfully',
      data: { category },
    });
  } catch (error) {
    next(error);
  }
}

async function updateCategory(req, res, next) {
  try {
    const { id } = req.params;
    const { name, icon, sortOrder, isActive } = req.body;

    const category = await MarketplaceCategory.findById(id);
    if (!category) {
      throw new AppError('Category not found', 404);
    }

    if (name && String(name).trim()) {
      const cleanName = String(name).trim();
      const existing = await MarketplaceCategory.findOne({
        _id: { $ne: id },
        name: { $regex: new RegExp(`^${cleanName}$`, 'i') },
      });
      if (existing) {
        throw new AppError('A category with this name already exists', 400);
      }
      category.name = cleanName;
      category.slug = cleanName.toLowerCase().replace(/[^a-z0-9]+/g, '-');
    }

    if (icon !== undefined) category.icon = String(icon).trim();
    if (sortOrder !== undefined) category.sortOrder = Number(sortOrder) || 0;
    if (isActive !== undefined) category.isActive = Boolean(isActive);

    await category.save();

    res.json({
      success: true,
      message: 'Category updated successfully',
      data: { category },
    });
  } catch (error) {
    next(error);
  }
}

async function deleteCategory(req, res, next) {
  try {
    const { id } = req.params;
    const category = await MarketplaceCategory.findByIdAndDelete(id);
    if (!category) {
      throw new AppError('Category not found', 404);
    }

    res.json({
      success: true,
      message: 'Category deleted successfully',
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  listPublicCategories,
  listAdminCategories,
  createCategory,
  updateCategory,
  deleteCategory,
};
