const jwt = require('jsonwebtoken');
const { z } = require('zod');
const env = require('../config/env');
const Admin = require('../models/Admin');
const Vendor = require('../models/Vendor');
const Product = require('../models/Product');
const ProductCategory = require('../models/ProductCategory');
const Order = require('../models/Order');
const AppError = require('../utils/AppError');
const { getVendorCatalogCounts } = require('../services/catalog.service');

const adminLoginSchema = z.object({
  email: z.string().email('Valid email is required'),
  password: z.string().min(6, 'Password is required'),
});

const reviewSchema = z.object({
  rejectionReason: z.string().trim().optional(),
});

function signAdminToken(admin) {
  return jwt.sign(
    {
      sub: admin._id.toString(),
      role: 'admin',
      email: admin.email,
    },
    env.adminJwtSecret,
    { expiresIn: env.adminJwtExpiresIn }
  );
}

async function adminLogin(req, res, next) {
  try {
    const parsed = adminLoginSchema.safeParse(req.body);
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Invalid login data',
        400
      );
    }

    const email = parsed.data.email.toLowerCase().trim();
    const admin = await Admin.findOne({ email });
    if (!admin || !admin.isActive) {
      throw new AppError('Invalid credentials', 401);
    }

    const isMatch = await admin.comparePassword(parsed.data.password);
    if (!isMatch) {
      throw new AppError('Invalid credentials', 401);
    }

    const token = signAdminToken(admin);

    res.json({
      success: true,
      message: 'Admin login successful',
      data: {
        token,
        admin: {
          id: admin._id,
          name: admin.name,
          email: admin.email,
          role: admin.role,
        },
      },
    });
  } catch (error) {
    next(error);
  }
}

async function adminMe(req, res, next) {
  try {
    res.json({
      success: true,
      data: {
        admin: {
          id: req.admin._id,
          name: req.admin.name,
          email: req.admin.email,
          role: req.admin.role,
        },
      },
    });
  } catch (error) {
    next(error);
  }
}

async function getDashboardStats(req, res, next) {
  try {
    const [pendingVendors, activeVendors, rejectedVendors, suspendedVendors] =
      await Promise.all([
        Vendor.countDocuments({ status: 'pending' }),
        Vendor.countDocuments({ status: 'active' }),
        Vendor.countDocuments({ status: 'rejected' }),
        Vendor.countDocuments({ status: 'suspended' }),
      ]);

    res.json({
      success: true,
      data: {
        pendingVendors,
        activeVendors,
        rejectedVendors,
        suspendedVendors,
        totalVendors:
          pendingVendors + activeVendors + rejectedVendors + suspendedVendors,
      },
    });
  } catch (error) {
    next(error);
  }
}

async function listVendors(req, res, next) {
  try {
    const { status, market, category, sortBy } = req.query;
    const filter = {};
    if (
      status &&
      ['pending', 'active', 'rejected', 'suspended', 'all'].includes(status)
    ) {
      if (status !== 'all') {
        filter.status = status;
      }
    }
    if (market && market !== 'all') {
      filter.market = market;
    }
    if (category && category !== 'all') {
      filter.category = category;
    }

    let sortQuery = { createdAt: -1 };
    if (sortBy === 'market') {
      sortQuery = { market: 1, shopName: 1 };
    } else if (sortBy === 'shopName') {
      sortQuery = { shopName: 1 };
    } else if (sortBy === 'oldest') {
      sortQuery = { createdAt: 1 };
    }

    const vendors = await Vendor.find(filter)
      .sort(sortQuery)
      .select('-passwordHash -loginPassword')
      .lean();

    const vendorIds = vendors.map((vendor) => vendor._id);
    const { productsByVendor, categoriesByVendor } =
      await getVendorCatalogCounts(vendorIds);

    const vendorsWithCatalog = vendors.map((vendor) => {
      const id = String(vendor._id);
      return {
        ...vendor,
        productCount: productsByVendor[id] || 0,
        categoryCount: categoriesByVendor[id] || 0,
      };
    });

    res.json({
      success: true,
      data: { vendors: vendorsWithCatalog },
    });
  } catch (error) {
    next(error);
  }
}

async function approveVendor(req, res, next) {
  try {
    const vendor = await Vendor.findById(req.params.id);
    if (!vendor) {
      throw new AppError('Vendor not found', 404);
    }
    if (vendor.status !== 'pending') {
      throw new AppError('Only pending vendors can be approved', 400);
    }

    if (req.body && typeof req.body.market === 'string' && req.body.market.trim()) {
      vendor.market = req.body.market.trim();
    }
    if (req.body && typeof req.body.category === 'string' && req.body.category.trim()) {
      vendor.category = req.body.category.trim();
    }

    vendor.status = 'active';
    vendor.approvedBy = req.admin._id;
    vendor.approvedAt = new Date();
    vendor.rejectionReason = null;
    await vendor.save();

    res.json({
      success: true,
      message: 'Vendor approved successfully',
      data: {
        vendor: vendor.toPublicJSON(),
        credentials: {
          shopId: vendor.shopId,
          mobile: vendor.mobile,
          note: 'Shop is now active. Open the vendor profile to manage the shop.',
        },
      },
    });
  } catch (error) {
    next(error);
  }
}

async function rejectVendor(req, res, next) {
  try {
    const parsed = reviewSchema.safeParse(req.body || {});
    if (!parsed.success) {
      throw new AppError('Invalid rejection data', 400);
    }

    const vendor = await Vendor.findById(req.params.id);
    if (!vendor) {
      throw new AppError('Vendor not found', 404);
    }
    if (vendor.status !== 'pending') {
      throw new AppError('Only pending vendors can be rejected', 400);
    }

    vendor.status = 'rejected';
    vendor.rejectionReason =
      parsed.data.rejectionReason?.trim() || 'Registration rejected by admin';
    await vendor.save();

    res.json({
      success: true,
      message: 'Vendor rejected',
      data: { vendor: vendor.toPublicJSON() },
    });
  } catch (error) {
    next(error);
  }
}

async function deleteVendor(req, res, next) {
  try {
    const vendor = await Vendor.findById(req.params.id);
    if (!vendor) {
      throw new AppError('Vendor not found', 404);
    }

    const vendorId = vendor._id;

    await Promise.all([
      Product.deleteMany({ vendorId }),
      ProductCategory.deleteMany({ vendorId }),
      Order.deleteMany({ vendorId }),
    ]);

    await vendor.deleteOne();

    res.json({
      success: true,
      message: 'Vendor and related catalog/orders deleted',
      data: {
        deletedVendorId: String(vendorId),
        shopId: vendor.shopId,
      },
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  adminLogin,
  adminMe,
  getDashboardStats,
  listVendors,
  approveVendor,
  rejectVendor,
  deleteVendor,
};
