const { z } = require('zod');
const Vendor = require('../models/Vendor');
const AppError = require('../utils/AppError');
const {
  generateShopId,
  generatePassword,
} = require('../utils/generateCredentials');
const { signVendorToken } = require('../utils/vendorAuth');

const { categories, markets } = require('../utils/vendorConstants');
const {
  shopPhotoPublicUrl,
  paymentQrPublicUrl,
} = require('../utils/publicUrl');
const { encryptLoginPassword } = require('../utils/passwordVault');
const { assertValidShopPaymentId } = require('../utils/shopPaymentId');
const Product = require('../models/Product');
const ProductCategory = require('../models/ProductCategory');
const Order = require('../models/Order');

const registerSchema = z.object({
  shopName: z.string().trim().min(2, 'Shop name is required'),
  ownerName: z.string().trim().min(2, 'Owner name is required'),
  mobile: z
    .string()
    .trim()
    .regex(/^\d{10}$/, 'Mobile must be a valid 10-digit number'),
  category: z
    .any()
    .transform((val) => (val != null ? String(val).trim() : '')),
  market: z
    .any()
    .transform((val) => (val != null ? String(val).trim() : '')),
  paymentUtrId: z.string().trim().min(1, 'UPI ID / UTR is required').max(80),
});

async function purgeVendorById(vendorId) {
  await Promise.all([
    Product.deleteMany({ vendorId }),
    ProductCategory.deleteMany({ vendorId }),
    Order.deleteMany({ vendorId }),
  ]);
  await Vendor.deleteOne({ _id: vendorId });
}

async function registerShop(req, res, next) {
  try {
    const parsed = registerSchema.safeParse(req.body);
    if (!parsed.success) {
      throw new AppError(
        parsed.error.errors[0]?.message || 'Invalid registration data',
        400
      );
    }

    const shopPhotoFile = req.files?.shopPhoto?.[0] || req.file;
    const paymentQrFile = req.files?.paymentQr?.[0];

    if (!shopPhotoFile) {
      throw new AppError('Shop photo is required', 400);
    }
    if (!paymentQrFile) {
      throw new AppError('Payment QR is required', 400);
    }

    const { shopName, ownerName, mobile, category, market, paymentUtrId } =
      parsed.data;
    const normalizedPaymentId = assertValidShopPaymentId(paymentUtrId);

    const existingVendor = await Vendor.findOne({ mobile });
    if (existingVendor) {
      if (existingVendor.status === 'pending') {
        throw new AppError(
          'A registration request is already pending for this mobile number',
          409
        );
      }
      if (existingVendor.status === 'rejected') {
        // Allow a fresh registration after rejection.
        await purgeVendorById(existingVendor._id);
      } else {
        throw new AppError(
          'A vendor account already exists for this mobile number',
          409
        );
      }
    }

    let shopId = generateShopId();
    // eslint-disable-next-line no-await-in-loop
    while (await Vendor.exists({ shopId })) {
      shopId = generateShopId();
    }

    const plainPassword = generatePassword(10);
    const passwordHash = await Vendor.hashPassword(plainPassword);

    const vendor = await Vendor.create({
      shopId,
      shopName,
      ownerName,
      mobile,
      category,
      market,
      shopPhotoUrl: shopPhotoPublicUrl(req, shopPhotoFile.filename),
      paymentQrUrl: paymentQrPublicUrl(req, paymentQrFile.filename),
      paymentUtrId: normalizedPaymentId,
      passwordHash,
      loginPassword: encryptLoginPassword(plainPassword),
      status: 'pending',
    });

    const token = signVendorToken(vendor);

    res.status(201).json({
      success: true,
      message:
        'Registration submitted successfully. Save your login details below. Full app access unlocks after admin approval.',
      data: {
        token,
        vendor: vendor.toPublicJSON(),
        credentials: {
          mobile: vendor.mobile,
          password: plainPassword,
        },
      },
    });
  } catch (error) {
    next(error);
  }
}

module.exports = { registerShop, categories, markets };
