const fs = require('fs');
const path = require('path');
const multer = require('multer');
const env = require('../config/env');

const uploadRoot = env.uploadRoot
  ? env.uploadRoot
  : path.resolve(process.cwd(), env.uploadDir || 'uploads');
const proofDir = path.join(uploadRoot, 'delivery-proofs');
const upiQrDir = path.join(uploadRoot, 'upi-qr');
const paymentProofDir = path.join(uploadRoot, 'payment-proofs');

for (const dir of [uploadRoot, proofDir, upiQrDir, paymentProofDir]) {
  if (!fs.existsSync(dir)) {
    fs.mkdirSync(dir, { recursive: true });
  }
}

function imageFileFilter(_req, file, cb) {
  if (!String(file.mimetype || '').startsWith('image/')) {
    return cb(new Error('Only image uploads are allowed'));
  }
  return cb(null, true);
}

function safeImageExt(originalname) {
  const ext = path.extname(originalname || '').toLowerCase() || '.jpg';
  return ['.jpg', '.jpeg', '.png', '.webp'].includes(ext) ? ext : '.jpg';
}

const proofStorage = multer.diskStorage({
  destination(_req, _file, cb) {
    cb(null, proofDir);
  },
  filename(_req, file, cb) {
    cb(
      null,
      `proof-${Date.now()}-${Math.round(Math.random() * 1e6)}${safeImageExt(file.originalname)}`
    );
  },
});

const upiQrStorage = multer.diskStorage({
  destination(_req, _file, cb) {
    cb(null, upiQrDir);
  },
  filename(_req, file, cb) {
    cb(
      null,
      `upi-qr-${Date.now()}-${Math.round(Math.random() * 1e6)}${safeImageExt(file.originalname)}`
    );
  },
});

const uploadDeliveryProof = multer({
  storage: proofStorage,
  limits: { fileSize: 8 * 1024 * 1024 },
  fileFilter: imageFileFilter,
}).single('proof');

const uploadUpiQr = multer({
  storage: upiQrStorage,
  limits: { fileSize: 8 * 1024 * 1024 },
  fileFilter: imageFileFilter,
}).single('upiQr');

const paymentProofStorage = multer.diskStorage({
  destination(_req, _file, cb) {
    cb(null, paymentProofDir);
  },
  filename(_req, file, cb) {
    cb(
      null,
      `pay-proof-${Date.now()}-${Math.round(Math.random() * 1e6)}${safeImageExt(file.originalname)}`
    );
  },
});

/** Optional image for online door payment (UTR / bank screenshot). */
const uploadPaymentProof = multer({
  storage: paymentProofStorage,
  limits: { fileSize: 8 * 1024 * 1024 },
  fileFilter: imageFileFilter,
}).single('paymentProof');

module.exports = {
  uploadDeliveryProof,
  uploadUpiQr,
  uploadPaymentProof,
  uploadRoot,
  proofDir,
  upiQrDir,
  paymentProofDir,
};
