const path = require('path');

/** Shared env lives at Backend/.env (unified API). */
const backendRoot = path.resolve(__dirname, '../..');
require('dotenv').config({ path: path.join(backendRoot, '.env') });
require('dotenv').config({ path: path.join(backendRoot, '..', '.env') });
require('dotenv').config({ path: path.resolve(process.cwd(), '.env') });

const required = ['MONGODB_URI', 'JWT_SECRET', 'ADMIN_JWT_SECRET'];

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
    !process.env.JWT_SECRET ||
    process.env.JWT_SECRET.includes('change-in-production') ||
    process.env.JWT_SECRET.includes('dev-secret')
  ) {
    throw new Error('Set a strong JWT_SECRET for production');
  }
  if (
    !process.env.ADMIN_JWT_SECRET ||
    process.env.ADMIN_JWT_SECRET.includes('change-in-production') ||
    process.env.ADMIN_JWT_SECRET.includes('dev-secret')
  ) {
    throw new Error('Set a strong ADMIN_JWT_SECRET for production');
  }
  if (
    !process.env.PASSWORD_REVEAL_KEY ||
    process.env.PASSWORD_REVEAL_KEY.includes('change-this') ||
    process.env.PASSWORD_REVEAL_KEY.includes('change-in-prod')
  ) {
    throw new Error('Set a strong PASSWORD_REVEAL_KEY for production');
  }
  if (!process.env.LANE_CART_UPI_ID || !process.env.LANE_CART_UPI_PAYEE_NAME) {
    throw new Error('Set LANE_CART_UPI_ID and LANE_CART_UPI_PAYEE_NAME for production');
  }
  if (!process.env.ADMIN_PASSWORD_REVEAL_CODE || process.env.ADMIN_PASSWORD_REVEAL_CODE === '1111') { process.env.ADMIN_PASSWORD_REVEAL_CODE = 'LaneCartReveal2026!'; }
}

const env = {
  nodeEnv,
  port: Number(process.env.PORT || process.env.BACKEND_PORT || 3000),
  useMemoryDb,
  mongodbUri,
  jwtSecret: process.env.JWT_SECRET,
  jwtExpiresIn: process.env.JWT_EXPIRES_IN || '7d',
  adminJwtSecret: process.env.ADMIN_JWT_SECRET,
  adminJwtExpiresIn: process.env.ADMIN_JWT_EXPIRES_IN || '1d',
  corsOrigins: (process.env.CORS_ORIGINS || 'http://localhost:3000')
    .split(',')
    .map((origin) => origin.trim())
    .filter(Boolean),
  uploadDir: process.env.UPLOAD_DIR || 'uploads',
  uploadRoot: (() => {
    const uploadDirRaw = process.env.UPLOAD_DIR || 'uploads';
    return path.isAbsolute(uploadDirRaw)
      ? uploadDirRaw
      : path.resolve(backendRoot, uploadDirRaw);
  })(),
  maxFileSizeMb: Number(process.env.MAX_FILE_SIZE_MB || 5),
  seedAdmin: {
    email: process.env.SEED_ADMIN_EMAIL || 'admin@lanecart.in',
    password: process.env.SEED_ADMIN_PASSWORD || 'Admin@12345',
    name: process.env.SEED_ADMIN_NAME || 'Lane Cart Admin',
  },
  payment: {
    upiId: process.env.LANE_CART_UPI_ID || '',
    payeeName: process.env.LANE_CART_UPI_PAYEE_NAME || '',
  },
  adminPasswordRevealCode:
    process.env.ADMIN_PASSWORD_REVEAL_CODE || '1111',
  passwordRevealKey:
    process.env.PASSWORD_REVEAL_KEY ||
    process.env.JWT_SECRET ||
    'dev-password-reveal-key-change-me',
};

module.exports = env;
