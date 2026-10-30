const fs = require('fs');
const path = require('path');
const multer = require('multer');
const env = require('../config/env');
const AppError = require('../utils/AppError');

const uploadRoot = env.uploadRoot;
const shopPhotosDir = path.join(uploadRoot, 'shop-photos');
const productPhotosDir = path.join(uploadRoot, 'product-photos');
const paymentQrDir = path.join(uploadRoot, 'payment-qr');

for (const dir of [uploadRoot, shopPhotosDir, productPhotosDir, paymentQrDir]) {
  if (!fs.existsSync(dir)) {
    fs.mkdirSync(dir, { recursive: true });
  }
}

const storage = multer.diskStorage({
  destination: (req, file, cb) => {
    cb(null, shopPhotosDir);
  },
  filename: (req, file, cb) => {
    const ext = path.extname(file.originalname || '').toLowerCase() || '.jpg';
    const safeExt = ['.jpg', '.jpeg', '.png', '.webp'].includes(ext)
      ? ext
      : '.jpg';
    cb(null, `shop-${Date.now()}-${Math.round(Math.random() * 1e9)}${safeExt}`);
  },
});

function fileFilter(req, file, cb) {
  const allowed = ['image/jpeg', 'image/png', 'image/webp', 'image/jpg'];
  if (!allowed.includes(file.mimetype)) {
    cb(new AppError('Only JPG, PNG, or WEBP images are allowed', 400));
    return;
  }
  cb(null, true);
}

const uploadShopPhoto = multer({
  storage,
  fileFilter,
  limits: {
    fileSize: env.maxFileSizeMb * 1024 * 1024,
  },
}).single('shopPhoto');

const productStorage = multer.diskStorage({
  destination: (req, file, cb) => {
    cb(null, productPhotosDir);
  },
  filename: (req, file, cb) => {
    const ext = path.extname(file.originalname || '').toLowerCase() || '.jpg';
    const safeExt = ['.jpg', '.jpeg', '.png', '.webp'].includes(ext)
      ? ext
      : '.jpg';
    cb(null, `product-${Date.now()}-${Math.round(Math.random() * 1e9)}${safeExt}`);
  },
});

const uploadProductPhotos = multer({
  storage: productStorage,
  fileFilter,
  limits: {
    fileSize: env.maxFileSizeMb * 1024 * 1024,
  },
}).array('productPhotos', 4);

const paymentQrStorage = multer.diskStorage({
  destination: (req, file, cb) => {
    cb(null, paymentQrDir);
  },
  filename: (req, file, cb) => {
    const ext = path.extname(file.originalname || '').toLowerCase() || '.jpg';
    const safeExt = ['.jpg', '.jpeg', '.png', '.webp'].includes(ext)
      ? ext
      : '.jpg';
    cb(
      null,
      `payment-qr-${Date.now()}-${Math.round(Math.random() * 1e9)}${safeExt}`
    );
  },
});

const uploadPaymentQr = multer({
  storage: paymentQrStorage,
  fileFilter,
  limits: {
    fileSize: env.maxFileSizeMb * 1024 * 1024,
  },
}).single('paymentQr');

const registerStorage = multer.diskStorage({
  destination: (req, file, cb) => {
    if (file.fieldname === 'paymentQr') {
      cb(null, paymentQrDir);
      return;
    }
    cb(null, shopPhotosDir);
  },
  filename: (req, file, cb) => {
    const ext = path.extname(file.originalname || '').toLowerCase() || '.jpg';
    const safeExt = ['.jpg', '.jpeg', '.png', '.webp'].includes(ext)
      ? ext
      : '.jpg';
    const prefix = file.fieldname === 'paymentQr' ? 'payment-qr' : 'shop';
    cb(null, `${prefix}-${Date.now()}-${Math.round(Math.random() * 1e9)}${safeExt}`);
  },
});

const uploadRegisterPhotos = multer({
  storage: registerStorage,
  fileFilter,
  limits: {
    fileSize: env.maxFileSizeMb * 1024 * 1024,
  },
}).fields([
  { name: 'shopPhoto', maxCount: 1 },
  { name: 'paymentQr', maxCount: 1 },
]);

module.exports = {
  uploadShopPhoto,
  uploadProductPhotos,
  uploadPaymentQr,
  uploadRegisterPhotos,
  uploadRoot,
};
