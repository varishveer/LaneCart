const fs = require('fs');
const path = require('path');
const { z } = require('zod');
const Product = require('../models/Product');
const AppError = require('../utils/AppError');
const { listProducts } = require('../services/home.service');
const {
  assertCanCreateProduct,
  assertCanMoveProductToCategory,
  ensureCategory,
} = require('../services/catalog.service');
const { productPhotoPublicUrl } = require('../utils/publicUrl');
const { uploadRoot } = require('../middleware/upload');

const parseAvailableSizes = (val) => {
  if (!val) return undefined;
  if (Array.isArray(val)) return val.map((s) => String(s).trim()).filter(Boolean);
  if (typeof val === 'string') {
    try {
      const parsed = JSON.parse(val);
      if (Array.isArray(parsed)) return parsed.map((s) => String(s).trim()).filter(Boolean);
    } catch (_) {}
    return val.split(',').map((s) => s.trim()).filter(Boolean);
  }
  return [];
};

const parseSizeQuantities = (val) => {
  if (!val) return undefined;
  let obj = val;
  if (typeof val === 'string') {
    try {
      obj = JSON.parse(val);
    } catch (_) {
      return {};
    }
  }
  if (typeof obj === 'object' && obj !== null) {
    const res = {};
    for (const [k, v] of Object.entries(obj)) {
      const num = Number(v);
      if (!isNaN(num) && num >= 0) {
        res[k.trim()] = num;
      }
    }
    return res;
  }
  return {};
};

const productFieldsSchema = z.object({
  name: z.string().trim().min(2, 'Product name is required').max(120),
  price: z.coerce.number().min(1, 'Average price must be 1 or more'),
  minPrice: z.coerce.number().min(1, 'Minimum price must be 1 or more'),
  maxPrice: z.coerce.number().min(1, 'Maximum price must be 1 or more'),
  category: z.string().trim().min(2, 'Category is required').max(40),
  description: z.string().trim().max(1000).optional().default(''),
  details: z.string().trim().max(320).optional().default(''),
  imageUrl: z.string().trim().optional().nullable(),
  stockLeft: z.coerce.number().min(0).optional().nullable(),
  availableSizes: z.any().optional().transform(parseAvailableSizes),
  sizeQuantities: z.any().optional().transform(parseSizeQuantities),
  inStock: z
    .union([z.boolean(), z.enum(['true', 'false'])])
    .optional()
    .default(true)
    .transform((value) => value === true || value === 'true'),
});

function refineProductPrices(data, ctx) {
  if (
    data.minPrice != null &&
    data.price != null &&
    data.minPrice > data.price
  ) {
    ctx.addIssue({
      code: z.ZodIssueCode.custom,
      message: 'Minimum price cannot be greater than average price',
      path: ['minPrice'],
    });
  }
  if (
    data.maxPrice != null &&
    data.price != null &&
    data.maxPrice < data.price
  ) {
    ctx.addIssue({
      code: z.ZodIssueCode.custom,
      message: 'Maximum price cannot be less than average price',
      path: ['maxPrice'],
    });
  }
}

// Create needs all required fields + price rules.
const productSchema = productFieldsSchema.superRefine(refineProductPrices);

// Update: no .default() — missing keys must stay undefined so stock-only
// patches (and similar) do not wipe description/details/inStock.
const updateProductSchema = z
  .object({
    name: z.string().trim().min(2, 'Product name is required').max(120).optional(),
    price: z.coerce.number().min(1, 'Average price must be 1 or more').optional(),
    minPrice: z.coerce
      .number()
      .min(1, 'Minimum price must be 1 or more')
      .optional(),
    maxPrice: z.coerce
      .number()
      .min(1, 'Maximum price must be 1 or more')
      .optional(),
    category: z.string().trim().min(2, 'Category is required').max(40).optional(),
    description: z.string().trim().max(1000).optional(),
    details: z.string().trim().max(320).optional(),
    imageUrl: z.string().trim().optional().nullable(),
    stockLeft: z.coerce.number().min(0).optional().nullable(),
    availableSizes: z.any().optional().transform(parseAvailableSizes),
    sizeQuantities: z.any().optional().transform(parseSizeQuantities),
    inStock: z
      .union([z.boolean(), z.enum(['true', 'false'])])
      .optional()
      .transform((value) => {
        if (value === undefined) return undefined;
        return value === true || value === 'true';
      }),
  })
  .superRefine(refineProductPrices);

function buildUploadedImageUrls(req) {
  const urls = [];
  for (const file of req.files || []) {
    const absolutePath = path.join(uploadRoot, 'product-photos', file.filename);
    if (!fs.existsSync(absolutePath)) {
      throw new AppError('Product photo upload failed to save on disk', 500);
    }
    urls.push(productPhotoPublicUrl(req, file.filename));
  }
  return urls;
}

async function listInventory(req, res, next) {
  try {
    const products = await listProducts(req.vendor._id, req.query.category);
    res.json({
      success: true,
      data: {
        products,
        totalProducts: products.length,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function createProduct(req, res, next) {
  try {
    const parsed = productSchema.safeParse(req.body);
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Invalid product data',
        400
      );
    }

    await assertCanCreateProduct(req.vendor, parsed.data.category);
    const category = await ensureCategory(req.vendor, parsed.data.category);
    const uploadedImageUrls = buildUploadedImageUrls(req);

    const sizeQuantities = parsed.data.sizeQuantities || {};
    let availableSizes = parsed.data.availableSizes || [];
    if (!availableSizes.length && Object.keys(sizeQuantities).length > 0) {
      availableSizes = Object.keys(sizeQuantities);
    }

    let stockLeft =
      parsed.data.stockLeft === undefined || parsed.data.stockLeft === null
        ? null
        : parsed.data.stockLeft;
    if (Object.keys(sizeQuantities).length > 0 && stockLeft === null) {
      stockLeft = Object.values(sizeQuantities).reduce((a, b) => a + Number(b), 0);
    }

    const inStock =
      parsed.data.inStock === false
        ? false
        : stockLeft === 0
          ? false
          : true;

    const product = await Product.create({
      vendorId: req.vendor._id,
      categoryId: category._id,
      categoryName: category.name,
      name: parsed.data.name,
      price: parsed.data.price,
      minPrice: parsed.data.minPrice,
      maxPrice: parsed.data.maxPrice,
      description: parsed.data.description || '',
      details: parsed.data.details || '',
      imageUrls: uploadedImageUrls.length
        ? uploadedImageUrls
        : parsed.data.imageUrl?.trim()
          ? [parsed.data.imageUrl.trim()]
          : [],
      imageUrl: uploadedImageUrls[0] || parsed.data.imageUrl?.trim() || null,
      availableSizes,
      sizeQuantities,
      stockLeft,
      inStock,
      isActive: true,
    });

    res.status(201).json({
      success: true,
      message: 'Product added to inventory',
      data: { product: product.toPublicJSON() },
    });
  } catch (error) {
    if (error.isOperational) {
      next(new AppError(error.message, error.statusCode || 400));
      return;
    }
    next(error);
  }
}

async function updateProduct(req, res, next) {
  try {
    const product = await Product.findOne({
      _id: req.params.id,
      vendorId: req.vendor._id,
    });
    if (!product) throw new AppError('Product not found', 404);

    const parsed = updateProductSchema.safeParse(req.body);
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Invalid product data',
        400
      );
    }

    if (parsed.data.category) {
      await assertCanMoveProductToCategory(
        req.vendor,
        product,
        parsed.data.category
      );
      const category = await ensureCategory(req.vendor, parsed.data.category);
      product.categoryId = category._id;
      product.categoryName = category.name;
    }

    if (parsed.data.name !== undefined) product.name = parsed.data.name;
    if (parsed.data.price !== undefined) product.price = parsed.data.price;
    if (parsed.data.minPrice !== undefined) {
      product.minPrice = parsed.data.minPrice;
    }
    if (parsed.data.maxPrice !== undefined) {
      product.maxPrice = parsed.data.maxPrice;
    }
    if (parsed.data.description !== undefined) {
      product.description = parsed.data.description;
    }
    if (parsed.data.details !== undefined) product.details = parsed.data.details;
    if (parsed.data.availableSizes !== undefined) {
      product.availableSizes = parsed.data.availableSizes;
    }
    if (parsed.data.sizeQuantities !== undefined) {
      product.sizeQuantities = parsed.data.sizeQuantities;
      if (!product.availableSizes || product.availableSizes.length === 0) {
        product.availableSizes = Object.keys(parsed.data.sizeQuantities);
      }
      if (parsed.data.stockLeft === undefined && Object.keys(parsed.data.sizeQuantities).length > 0) {
        product.stockLeft = Object.values(parsed.data.sizeQuantities).reduce(
          (a, b) => a + Number(b),
          0
        );
      }
    }
    if (parsed.data.stockLeft !== undefined) {
      product.stockLeft = parsed.data.stockLeft;
    }
    if (parsed.data.inStock !== undefined) {
      product.inStock = parsed.data.inStock;
    } else if (parsed.data.stockLeft === 0 || product.stockLeft === 0) {
      product.inStock = false;
    }

    const finalMin =
      product.minPrice != null ? Number(product.minPrice) : null;
    const finalAvg = Number(product.price);
    const finalMax =
      product.maxPrice != null ? Number(product.maxPrice) : null;
    if (finalMin != null && finalMin > finalAvg) {
      throw new AppError(
        'Minimum price cannot be greater than average price',
        400
      );
    }
    if (finalMax != null && finalMax < finalAvg) {
      throw new AppError(
        'Maximum price cannot be less than average price',
        400
      );
    }

    const uploadedImageUrls = buildUploadedImageUrls(req);
    const hasKeepField =
      Object.prototype.hasOwnProperty.call(req.body, 'keepImageUrls');
    if (uploadedImageUrls.length > 0 || hasKeepField) {
      let keepUrls = [];
      if (hasKeepField) {
        const raw = req.body.keepImageUrls;
        if (typeof raw === 'string' && raw.trim()) {
          try {
            const parsedKeep = JSON.parse(raw);
            keepUrls = Array.isArray(parsedKeep)
              ? parsedKeep.map((item) => String(item).trim()).filter(Boolean)
              : [];
          } catch (_) {
            throw new AppError('Invalid keepImageUrls payload', 400);
          }
        } else if (Array.isArray(raw)) {
          keepUrls = raw.map((item) => String(item).trim()).filter(Boolean);
        }
      } else {
        keepUrls = Array.isArray(product.imageUrls)
          ? product.imageUrls.filter(Boolean)
          : [];
        if (!keepUrls.length && product.imageUrl) {
          keepUrls = [product.imageUrl];
        }
      }

      const nextUrls = [...keepUrls, ...uploadedImageUrls].slice(0, 4);
      product.imageUrls = nextUrls;
      product.imageUrl = nextUrls[0] || null;
    } else if (parsed.data.imageUrl !== undefined) {
      product.imageUrl = parsed.data.imageUrl?.trim() || null;
      if (product.imageUrl) {
        product.imageUrls = [product.imageUrl];
      }
    }

    await product.save();

    res.json({
      success: true,
      message: 'Product updated',
      data: { product: product.toPublicJSON() },
    });
  } catch (error) {
    if (error.isOperational) {
      next(new AppError(error.message, error.statusCode || 400));
      return;
    }
    next(error);
  }
}

async function deleteProduct(req, res, next) {
  try {
    const product = await Product.findOne({
      _id: req.params.id,
      vendorId: req.vendor._id,
    });
    if (!product) throw new AppError('Product not found', 404);

    await product.deleteOne();
    res.json({ success: true, message: 'Product deleted' });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  listInventory,
  createProduct,
  updateProduct,
  deleteProduct,
};
