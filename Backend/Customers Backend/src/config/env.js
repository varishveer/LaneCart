const path = require('path');

/** Shared env lives at Backend/.env (unified API). */
const backendRoot = path.resolve(__dirname, '../../..');
require('dotenv').config({ path: path.join(backendRoot, '.env') });

const required = ['MONGODB_URI', 'ADMIN_JWT_SECRET'];

for (const key of required) {
  if (!process.env[key]) {
    throw new Error(`Missing required environment variable: ${key}`);
  }
}

const nodeEnv = process.env.NODE_ENV || 'development';
const mongodbUri = process.env.MONGODB_URI.trim();
const useMemoryDb =
  process.env.USE_MEMORY_DB === 'true' || mongodbUri === 'memory';

if (nodeEnv === 'production' && useMemoryDb) {
  throw new Error(
    'USE_MEMORY_DB / MONGODB_URI=memory is not allowed in production'
  );
}

if (nodeEnv === 'production') {
  if (
    !process.env.ADMIN_JWT_SECRET ||
    process.env.ADMIN_JWT_SECRET.includes('change-in-production') ||
    process.env.ADMIN_JWT_SECRET.includes('dev-secret')
  ) {
    throw new Error('Set a strong ADMIN_JWT_SECRET for production');
  }
}

const uploadDirRaw = process.env.UPLOAD_DIR || 'uploads';
const uploadRoot = path.isAbsolute(uploadDirRaw)
  ? uploadDirRaw
  : path.resolve(backendRoot, uploadDirRaw);

const env = {
  nodeEnv,
  port: Number(process.env.PORT || 9100),
  useMemoryDb,
  mongodbUri,
  adminJwtSecret: process.env.ADMIN_JWT_SECRET,
  adminJwtExpiresIn: process.env.ADMIN_JWT_EXPIRES_IN || '1d',
  corsOrigins: (process.env.CORS_ORIGINS || 'http://localhost:3000')
    .split(',')
    .map((origin) => origin.trim())
    .filter(Boolean),
  uploadRoot,
  maxFileSizeMb: Number(process.env.MAX_FILE_SIZE_MB || 5),
  mediaPublicUrl: (process.env.MEDIA_PUBLIC_URL || '').replace(/\/$/, ''),
  merchantUpiId: String(
    process.env.MERCHANT_UPI_ID ||
      process.env.LANE_CART_UPI_ID ||
      'uzaifrocks27-1@oksbi'
  )
    .trim()
    .toLowerCase(),
  merchantUpiName: String(
    process.env.MERCHANT_UPI_NAME ||
      process.env.LANE_CART_UPI_PAYEE_NAME ||
      'Lane Cart'
  ).trim(),
  checkoutPlatformFee: Math.max(
    0,
    Math.round(Number(process.env.CHECKOUT_PLATFORM_FEE || 0))
  ),
  checkoutOtherCharges: Math.max(
    0,
    Math.round(Number(process.env.CHECKOUT_OTHER_CHARGES || 0))
  ),
};

module.exports = env;
