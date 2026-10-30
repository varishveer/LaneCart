const fs = require('fs');
const path = require('path');
const { z } = require('zod');
const Vendor = require('../models/Vendor');
const ProductCategory = require('../models/ProductCategory');
const Product = require('../models/Product');
const AppError = require('../utils/AppError');
const { buildHomePayload } = require('../services/home.service');
const { applyProfileUpdates } = require('../services/profile.service');
const {
  createVendorOrder: createOrderRecord,
  listVendorOrders,
  updateVendorOrderStatus,
  requiresClosureReason,
} = require('../services/order.service');
const {
  assertCanCreateProductForAdmin,
  assertCanCreateCategoryForAdmin,
  assertCanMoveProductToCategory,
} = require('../services/catalog.service');
const { productPhotoPublicUrl } = require('../utils/publicUrl');
const { uploadRoot } = require('../middleware/upload');

const shopSchema = z.object({
  shopName: z.string().trim().min(2).max(80).optional(),
  shopTagline: z.string().trim().min(2).max(160).optional(),
  ownerName: z.string().trim().min(2).max(80).optional(),
  mobile: z
    .string()
    .trim()
    .regex(/^\d{10}$/, 'Mobile must be a valid 10-digit number')
    .optional(),
  category: z.string().trim().min(2).max(80).optional(),
  market: z.string().trim().min(2).max(80).optional(),
  location: z.string().trim().max(200).optional(),
  description: z.string().trim().max(1000).optional(),
});

const categorySchema = z.object({
  name: z.string().trim().min(2).max(40),
});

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
  name: z.string().trim().min(2).max(120),
  price: z.coerce.number().min(1, 'Average price must be 1 or more'),
  minPrice: z.coerce.number().min(1, 'Minimum price must be 1 or more'),
  maxPrice: z.coerce.number().min(1, 'Maximum price must be 1 or more'),
  originalPrice: z
    .union([z.coerce.number().min(0), z.literal('')])
    .optional()
    .transform((value) => (value === '' || value === undefined ? null : value)),
  description: z.string().trim().max(1000).optional().default(''),
  details: z.string().trim().max(320).optional().default(''),
  categoryId: z.string().min(1),
  imageUrl: z.string().trim().optional().nullable(),
  stockLeft: z.coerce.number().min(0).optional().nullable(),
  availableSizes: z.any().optional().transform(parseAvailableSizes),
  sizeQuantities: z.any().optional().transform(parseSizeQuantities),
  inStock: z
    .union([z.boolean(), z.enum(['true', 'false'])])
    .optional()
    .default(true)
    .transform((value) => value === true || value === 'true'),
  isActive: z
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

const productSchema = productFieldsSchema.superRefine(refineProductPrices);

// Update: no .default() so partial patches do not wipe omitted fields.
const updateProductSchema = z
  .object({
    name: z.string().trim().min(2).max(120).optional(),
    price: z.coerce.number().min(1, 'Average price must be 1 or more').optional(),
    minPrice: z.coerce
      .number()
      .min(1, 'Minimum price must be 1 or more')
      .optional(),
    maxPrice: z.coerce
      .number()
      .min(1, 'Maximum price must be 1 or more')
      .optional(),
    originalPrice: z
      .union([z.coerce.number().min(0), z.literal('')])
      .optional()
      .transform((value) => {
        if (value === undefined) return undefined;
        return value === '' ? null : value;
      }),
    description: z.string().trim().max(1000).optional(),
    details: z.string().trim().max(320).optional(),
    categoryId: z.string().min(1).optional(),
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
    isActive: z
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

function productForAdminResponse(product) {
  return typeof product.toAdminJSON === 'function'
    ? product.toAdminJSON()
    : product.toPublicJSON();
}

const orderSchema = z
  .object({
    customerName: z.string().trim().max(80).optional(),
    note: z.string().trim().max(500).optional(),
    paymentMethod: z.string().trim().max(80).optional(),
    deliveryFee: z.coerce.number().min(0).optional().default(0),
    status: z
      .enum([
        'new',
        'preparing',
        'ready',
        'out_for_delivery',
        'delivered',
        'cancelled',
        'return_requested',
        'returned',
        'exchange_requested',
        'exchanged',
      ])
      .optional()
      .default('new'),
    closureReason: z.string().trim().max(500).optional(),
    items: z
      .array(
        z.object({
          productId: z.string().min(1),
          quantity: z.coerce.number().int().min(1).optional().default(1),
        })
      )
      .optional(),
    totalAmount: z.coerce.number().min(0).optional(),
  })
  .superRefine((data, ctx) => {
    if (
      requiresClosureReason(data.status) &&
      (!data.closureReason || data.closureReason.trim().length < 3)
    ) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        message: 'Reason is required (at least 3 characters)',
        path: ['closureReason'],
      });
    }
  });

const orderStatusSchema = z
  .object({
    status: z.enum([
      'new',
      'preparing',
      'ready',
      'out_for_delivery',
      'delivered',
      'cancelled',
      'return_requested',
      'returned',
      'exchange_requested',
      'exchanged',
    ]),
    closureReason: z.string().trim().max(500).optional(),
  })
  .superRefine((data, ctx) => {
    if (
      requiresClosureReason(data.status) &&
      (!data.closureReason || data.closureReason.trim().length < 3)
    ) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        message: 'Reason is required (at least 3 characters)',
        path: ['closureReason'],
      });
    }
  });

const mongoose = require('mongoose');

async function getVendorOrThrow(id) {
  let vendor = null;
  if (mongoose.Types.ObjectId.isValid(id)) {
    vendor = await Vendor.findById(id);
  }
  if (!vendor) {
    vendor = await Vendor.findOne({
      $or: [
        { shopId: String(id).toUpperCase() },
        { mobile: String(id) },
      ],
    });
  }
  if (!vendor) throw new AppError('Vendor not found', 404);
  return vendor;
}

async function getVendorHome(req, res, next) {
  try {
    const vendor = await getVendorOrThrow(req.params.id);
    const data = await buildHomePayload(vendor, { admin: true });
    res.json({ success: true, data });
  } catch (error) {
    next(error);
  }
}

async function updateVendorShop(req, res, next) {
  try {
    const parsed = shopSchema.safeParse(req.body);
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Invalid shop data',
        400
      );
    }

    const vendor = await getVendorOrThrow(req.params.id);
    await applyProfileUpdates(vendor, parsed.data);

    res.json({
      success: true,
      message: 'Shop details updated',
      data: { vendor: vendor.toPublicJSON() },
    });
  } catch (error) {
    next(error);
  }
}

async function createVendorCategory(req, res, next) {
  try {
    const parsed = categorySchema.safeParse(req.body);
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Invalid category data',
        400
      );
    }

    const vendor = await getVendorOrThrow(req.params.id);
    const name = parsed.data.name.trim();
    if (name.toLowerCase() === 'all products') {
      throw new AppError('This category name is reserved', 400);
    }

    const existing = await ProductCategory.findOne({
      vendorId: vendor._id,
      name: new RegExp(`^${name.replace(/[.*+?^${}()|[\]\\]/g, '\\$&')}$`, 'i'),
    });
    if (existing) {
      throw new AppError('Category already exists', 409);
    }

    await assertCanCreateCategoryForAdmin(vendor);

    const count = await ProductCategory.countDocuments({ vendorId: vendor._id });
    const category = await ProductCategory.create({
      vendorId: vendor._id,
      name,
      sortOrder: count,
    });

    res.status(201).json({
      success: true,
      message: 'Category created',
      data: { category: { id: category._id, name: category.name } },
    });
  } catch (error) {
    if (error.code === 11000) {
      next(new AppError('Category already exists', 409));
      return;
    }
    next(error);
  }
}

async function deleteVendorCategory(req, res, next) {
  try {
    const vendor = await getVendorOrThrow(req.params.id);
    const category = await ProductCategory.findOne({
      _id: req.params.categoryId,
      vendorId: vendor._id,
    });
    if (!category) throw new AppError('Category not found', 404);

    const productCount = await Product.countDocuments({
      vendorId: vendor._id,
      categoryId: category._id,
    });
    if (productCount > 0) {
      throw new AppError(
        'Remove products in this category before deleting it',
        400
      );
    }

    await category.deleteOne();
    res.json({ success: true, message: 'Category deleted' });
  } catch (error) {
    next(error);
  }
}

async function createVendorProduct(req, res, next) {
  try {
    const parsed = productSchema.safeParse(req.body);
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Invalid product data',
        400
      );
    }

    const vendor = await getVendorOrThrow(req.params.id);
    const category = await ProductCategory.findOne({
      _id: parsed.data.categoryId,
      vendorId: vendor._id,
      isActive: true,
    });
    if (!category) throw new AppError('Category not found', 404);

    await assertCanCreateProductForAdmin(vendor, category.name);

    const uploadedImageUrls = buildUploadedImageUrls(req);
    const imageUrls = uploadedImageUrls.length
      ? uploadedImageUrls.slice(0, 4)
      : parsed.data.imageUrl?.trim()
        ? [parsed.data.imageUrl.trim()]
        : [];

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
      vendorId: vendor._id,
      categoryId: category._id,
      categoryName: category.name,
      name: parsed.data.name,
      price: parsed.data.price,
      minPrice: parsed.data.minPrice,
      maxPrice: parsed.data.maxPrice,
      originalPrice: parsed.data.originalPrice ?? null,
      description: parsed.data.description || '',
      details: parsed.data.details || '',
      imageUrl: imageUrls[0] || null,
      imageUrls,
      availableSizes,
      sizeQuantities,
      stockLeft,
      inStock,
      isActive: parsed.data.isActive,
    });

    res.status(201).json({
      success: true,
      message: 'Product created',
      data: { product: productForAdminResponse(product) },
    });
  } catch (error) {
    next(error);
  }
}

async function updateVendorProduct(req, res, next) {
  try {
    const vendor = await getVendorOrThrow(req.params.id);
    const product = await Product.findOne({
      _id: req.params.productId,
      vendorId: vendor._id,
    });
    if (!product) throw new AppError('Product not found', 404);

    const parsed = updateProductSchema.safeParse(req.body);
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Invalid product data',
        400
      );
    }

    if (parsed.data.categoryId) {
      const category = await ProductCategory.findOne({
        _id: parsed.data.categoryId,
        vendorId: vendor._id,
      });
      if (!category) throw new AppError('Category not found', 404);
      await assertCanMoveProductToCategory(vendor, product, category.name);
      product.categoryId = category._id;
      product.categoryName = category.name;
    }

    if (parsed.data.name !== undefined) product.name = parsed.data.name;
    if (parsed.data.price !== undefined) product.price = parsed.data.price;
    if (parsed.data.minPrice !== undefined) product.minPrice = parsed.data.minPrice;
    if (parsed.data.maxPrice !== undefined) product.maxPrice = parsed.data.maxPrice;
    if (parsed.data.originalPrice !== undefined) {
      product.originalPrice = parsed.data.originalPrice;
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
      product.stockLeft =
        parsed.data.stockLeft === null ? null : parsed.data.stockLeft;
    }
    if (parsed.data.inStock !== undefined) {
      product.inStock = parsed.data.inStock;
    } else if (product.stockLeft === 0) {
      product.inStock = false;
    }
    if (parsed.data.isActive !== undefined) product.isActive = parsed.data.isActive;

    const finalAvg = Number(product.price);
    const finalMin =
      product.minPrice == null ? null : Number(product.minPrice);
    const finalMax =
      product.maxPrice == null ? null : Number(product.maxPrice);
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
      const next = parsed.data.imageUrl?.trim() || null;
      product.imageUrl = next;
      product.imageUrls = next ? [next] : [];
    }

    await product.save();

    res.json({
      success: true,
      message: 'Product updated',
      data: { product: productForAdminResponse(product) },
    });
  } catch (error) {
    next(error);
  }
}

async function deleteVendorProduct(req, res, next) {
  try {
    const vendor = await getVendorOrThrow(req.params.id);
    const product = await Product.findOne({
      _id: req.params.productId,
      vendorId: vendor._id,
    });
    if (!product) throw new AppError('Product not found', 404);

    await product.deleteOne();
    res.json({ success: true, message: 'Product deleted' });
  } catch (error) {
    next(error);
  }
}

async function createVendorOrder(req, res, next) {
  try {
    const parsed = orderSchema.safeParse(req.body);
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Invalid order data',
        400
      );
    }

    const vendor = await getVendorOrThrow(req.params.id);
    const order = await createOrderRecord(vendor, parsed.data);

    res.status(201).json({
      success: true,
      message: 'Order sent to vendor app',
      data: { order: order.toPublicJSON() },
    });
  } catch (error) {
    next(error);
  }
}

async function listVendorOrdersForAdmin(req, res, next) {
  try {
    const vendor = await getVendorOrThrow(req.params.id);
    const status = req.query.status?.toString();
    const orders = await listVendorOrders(vendor._id, { status });

    res.json({
      success: true,
      data: { orders },
    });
  } catch (error) {
    next(error);
  }
}

async function updateVendorOrderStatusForAdmin(req, res, next) {
  try {
    const parsed = orderStatusSchema.safeParse(req.body);
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Invalid order status',
        400
      );
    }

    const vendor = await getVendorOrThrow(req.params.id);
    const order = await updateVendorOrderStatus(
      vendor._id,
      req.params.orderId,
      parsed.data.status,
      {
        closureReason: parsed.data.closureReason,
        closedBy: 'admin',
      }
    );

    res.json({
      success: true,
      message: 'Order status updated',
      data: { order },
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getVendorHome,
  updateVendorShop,
  createVendorCategory,
  deleteVendorCategory,
  createVendorProduct,
  updateVendorProduct,
  deleteVendorProduct,
  createVendorOrder,
  listVendorOrdersForAdmin,
  updateVendorOrderStatusForAdmin,
};
