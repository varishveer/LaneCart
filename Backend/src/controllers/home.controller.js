const { z } = require('zod');
const Product = require('../models/Product');
const ProductCategory = require('../models/ProductCategory');
const AppError = require('../utils/AppError');
const { assertCanCreateCategory } = require('../services/catalog.service');
const { assertVendorAccountActive } = require('../services/billing.service');
const {
  buildHomePayload,
  listCategories,
  listProducts,
} = require('../services/home.service');

const categorySchema = z.object({
  name: z.string().trim().min(2, 'Category name is required').max(40),
});

async function getHome(req, res, next) {
  try {
    const data = await buildHomePayload(req.vendor);
    res.json({ success: true, data });
  } catch (error) {
    next(error);
  }
}

async function getCategories(req, res, next) {
  try {
    const categories = await listCategories(req.vendor._id);
    res.json({
      success: true,
      data: {
        categories: categories.map((item) => ({
          id: item._id,
          name: item.name,
        })),
      },
    });
  } catch (error) {
    next(error);
  }
}

async function createCategory(req, res, next) {
  try {
    const parsed = categorySchema.safeParse(req.body);
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Invalid category data',
        400
      );
    }

    assertVendorAccountActive(req.vendor);
    await assertCanCreateCategory(req.vendor);

    const name = parsed.data.name.trim();
    if (name.toLowerCase() === 'all products') {
      throw new AppError('This category name is reserved', 400);
    }

    const existing = await ProductCategory.findOne({
      vendorId: req.vendor._id,
      name: new RegExp(`^${name}$`, 'i'),
    });
    if (existing) {
      throw new AppError('Category already exists', 409);
    }

    const count = await ProductCategory.countDocuments({
      vendorId: req.vendor._id,
    });

    const category = await ProductCategory.create({
      vendorId: req.vendor._id,
      name,
      sortOrder: count,
    });

    res.status(201).json({
      success: true,
      message: 'Category created',
      data: {
        category: {
          id: category._id,
          name: category.name,
        },
      },
    });
  } catch (error) {
    if (error.code === 11000) {
      next(new AppError('Category already exists', 409));
      return;
    }
    next(error);
  }
}

async function deleteCategory(req, res, next) {
  try {
    const category = await ProductCategory.findOne({
      _id: req.params.categoryId,
      vendorId: req.vendor._id,
    });
    if (!category) throw new AppError('Category not found', 404);

    const productCount = await Product.countDocuments({
      vendorId: req.vendor._id,
      categoryId: category._id,
    });
    if (productCount > 0) {
      throw new AppError(
        'Remove all products in this category before deleting it',
        400
      );
    }

    await category.deleteOne();
    res.json({
      success: true,
      message: 'Category deleted',
      data: {
        category: {
          id: category._id,
          name: category.name,
        },
      },
    });
  } catch (error) {
    next(error);
  }
}

async function getProducts(req, res, next) {
  try {
    const products = await listProducts(req.vendor._id, req.query.category);
    res.json({ success: true, data: { products } });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getHome,
  getCategories,
  createCategory,
  deleteCategory,
  getProducts,
};
