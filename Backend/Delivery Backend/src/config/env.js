const path = require('path');

/** Shared env lives at Backend/.env (unified API). */
const backendRoot = path.resolve(__dirname, '../../..');
require('dotenv').config({ path: path.join(backendRoot, '.env') });

const required = ['MONGODB_URI', 'ADMIN_JWT_SECRET', 'RIDER_JWT_SECRET'];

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
  for (const key of ['ADMIN_JWT_SECRET', 'RIDER_JWT_SECRET']) {
    const value = process.env[key] || '';
    if (
      value.includes('change-in-production') ||
      value.includes('dev-secret')
    ) {
      throw new Error(`Set a strong ${key} for production`);
    }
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
  riderJwtSecret: process.env.RIDER_JWT_SECRET,
  riderJwtExpiresIn: process.env.RIDER_JWT_EXPIRES_IN || '30d',
  corsOrigins: (process.env.CORS_ORIGINS || 'http://localhost:3000')
    .split(',')
    .map((origin) => origin.trim())
    .filter(Boolean),
  uploadDir: uploadDirRaw,
  uploadRoot,
  /** Fallback rider payout (₹) when order has no delivery fee / otherCharges. */
  defaultRiderEarning: Math.max(
    0,
    Number(process.env.DEFAULT_RIDER_EARNING || 40) || 40
  ),
  /** Uzaif / Lane Cart UPI — door collection QR for riders. */
  payment: {
    upiId: String(
      process.env.LANE_CART_UPI_ID || 'uzaifrocks27-1@oksbi'
    )
      .trim()
      .toLowerCase(),
    payeeName: String(
      process.env.LANE_CART_UPI_PAYEE_NAME || 'UZAIF Khan'
    ).trim(),
  },
};

module.exports = env;
