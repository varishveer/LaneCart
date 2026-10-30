const path = require('path');
const Module = require('module');
const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
const rateLimit = require('express-rate-limit');
const fs = require('fs');

/**
 * Unified Lane Cart API — Vendor + Customers + Delivery on one port (:9100).
 *
 * Nested packages each ship their own node_modules/mongoose. Force every
 * `require('mongoose')` to resolve to this host package so models share one DB.
 */
const hostMongooseResolved = require.resolve('mongoose');
const originalLoad = Module._load;
Module._load = function patchedLoad(request, parent, isMain) {
  if (request === 'mongoose') {
    return originalLoad.call(this, hostMongooseResolved, parent, isMain);
  }
  return originalLoad.call(this, request, parent, isMain);
};

const env = require('./config/env');
const { connectDb, getDbStatus, setupGracefulShutdown } = require('./config/db');
const { notFoundHandler, errorHandler } = require('./middleware/errorHandler');
const { uploadRoot } = require('./middleware/upload');
const { ensureAdmin } = require('./utils/ensureAdmin');

const customersRoot = path.join(__dirname, '..', 'Customers Backend', 'src');
const deliveryRoot = path.join(__dirname, '..', 'Delivery Backend', 'src');

// Prefer the richest shared-collection schemas (first registration wins).
require(path.join(customersRoot, 'models', 'Coupon.js'));
require(path.join(customersRoot, 'models', 'CartOrder.js'));
require(path.join(customersRoot, 'models', 'Product.js'));
require(path.join(customersRoot, 'models', 'Enquiry.js'));
require(path.join(customersRoot, 'models', 'PriceRequest.js'));
require(path.join(customersRoot, 'models', 'ReturnRequest.js'));
require(path.join(customersRoot, 'models', 'SupportMessage.js'));
require(path.join(customersRoot, 'models', 'PasswordResetRequest.js'));
require(path.join(deliveryRoot, 'models', 'Rider.js'));
require(path.join(deliveryRoot, 'models', 'Coupon.js'));
require('./models/Vendor');
require('./models/Admin');
require('./models/ProductCategory');

const authRoutes = require('./routes/auth.routes');
const vendorRoutes = require('./routes/vendor.routes');
const vendorAdminRoutes = require('./routes/admin.routes');
const couponRoutes = require('./routes/coupons.routes');

const customersCustomerRoutes = require(path.join(
  customersRoot,
  'routes',
  'customer.routes.js'
));
const customersAdminRoutes = require(path.join(
  customersRoot,
  'routes',
  'admin.routes.js'
));
const deliveryRiderRoutes = require(path.join(
  deliveryRoot,
  'routes',
  'rider.routes.js'
));
const deliveryAdminRoutes = require(path.join(
  deliveryRoot,
  'routes',
  'admin.routes.js'
));

async function bootstrap() {
  if (!process.env.RIDER_JWT_SECRET) {
    throw new Error(
      'Missing RIDER_JWT_SECRET — required for Delivery routes on the unified API'
    );
  }

  await connectDb();
  await ensureAdmin();
  const { migrateLoginPasswords } = require('./utils/migrateLoginPasswords');
  await migrateLoginPasswords();
  const { seedDefaultCategories } = require('./utils/seedDefaultCategories');
  await seedDefaultCategories();
  const { seedDefaultMarkets } = require('./utils/seedDefaultMarkets');
  await seedDefaultMarkets();

  const app = express();
  app.set('trust proxy', 1);

  app.use(
    helmet({
      crossOriginResourcePolicy: { policy: 'cross-origin' },
      contentSecurityPolicy: false,
    })
  );

  app.use(
    cors({
      origin(origin, callback) {
        // Allow all incoming origins to prevent CORS blocks on production/preview IPs
        return callback(null, true);
      },
      credentials: true,
    })
  );

  app.use(express.json({ limit: '1mb' }));
  app.use(express.urlencoded({ extended: true }));
  app.use(morgan(env.nodeEnv === 'production' ? 'combined' : 'dev'));

  // Shared uploads (vendor + customers product media).
  if (!fs.existsSync(uploadRoot)) {
    fs.mkdirSync(uploadRoot, { recursive: true });
  }
  console.log(`Serving vendor uploads from ${uploadRoot}`);
  app.use(
    '/uploads',
    express.static(uploadRoot, {
      maxAge: env.nodeEnv === 'production' ? '7d' : 0,
    })
  );

  // Legacy fallback when server was started from repo root (uploads/ beside Backend/).
  const legacyUploadRoot = path.resolve(process.cwd(), env.uploadDir);
  if (legacyUploadRoot !== uploadRoot && fs.existsSync(legacyUploadRoot)) {
    console.log(`Serving legacy uploads from ${legacyUploadRoot}`);
    app.use(
      '/uploads',
      express.static(legacyUploadRoot, {
        maxAge: env.nodeEnv === 'production' ? '7d' : 0,
      })
    );
  }

  // Delivery proof / UPI QR uploads live under Delivery Backend/uploads.
  try {
    const deliveryUpload = require(path.join(
      deliveryRoot,
      'middleware',
      'upload.js'
    ));
    if (deliveryUpload.uploadRoot && deliveryUpload.uploadRoot !== uploadRoot) {
      console.log(`Serving delivery uploads from ${deliveryUpload.uploadRoot}`);
      app.use('/uploads', express.static(deliveryUpload.uploadRoot));
    }
  } catch (err) {
    console.warn('Delivery uploads mount skipped:', err.message);
  }

  app.use('/uploads', (req, res, next) => {
    if (req.method !== 'GET' && req.method !== 'HEAD') {
      return next();
    }
    res.status(404).type('text/plain').send('File not found');
  });

  const authLimiter = rateLimit({
    windowMs: 15 * 60 * 1000,
    max: env.nodeEnv === 'development' ? 200 : 30,
    standardHeaders: true,
    legacyHeaders: false,
    message: {
      success: false,
      message: 'Too many requests. Please try again later.',
    },
  });

  const apiLimiter = rateLimit({
    windowMs: 15 * 60 * 1000,
    max: env.nodeEnv === 'development' ? 5000 : 600,
    standardHeaders: true,
    legacyHeaders: false,
    message: {
      success: false,
      message: 'Too many requests. Please try again later.',
    },
  });

  app.get('/health', (req, res) => {
    const db = getDbStatus();
    const healthy = db.readyState === 1;

    res.status(healthy ? 200 : 503).json({
      success: healthy,
      message: healthy
        ? 'Lane Cart unified API is running'
        : 'Lane Cart unified API degraded',
      services: ['vendors', 'customers', 'delivery'],
      env: env.nodeEnv,
      time: new Date().toISOString(),
      db,
    });
  });

  const legalRoot = path.join(__dirname, '..', 'public', 'legal');
  app.use(
    '/legal',
    express.static(legalRoot, {
      maxAge: env.nodeEnv === 'production' ? '1d' : 0,
    })
  );
  app.get('/privacy', (req, res) => {
    res.sendFile(path.join(legalRoot, 'privacy.html'));
  });
  app.get('/terms', (req, res) => {
    res.sendFile(path.join(legalRoot, 'terms.html'));
  });

  const { listPublicCategories } = require('./controllers/category.controller');
  app.get('/api/categories', apiLimiter, listPublicCategories);
  const { listPublicMarkets } = require('./controllers/market.controller');
  app.get('/api/markets', apiLimiter, listPublicMarkets);

  // —— App APIs (full Customers + Delivery implementations) ——
  app.use('/api/customers', apiLimiter, customersCustomerRoutes);
  app.use('/api/riders', apiLimiter, deliveryRiderRoutes);

  // —— Vendor app ——
  app.use('/api/auth', authLimiter, authRoutes);
  app.use('/api/vendors', apiLimiter, vendorRoutes);
  app.use('/api/coupons', apiLimiter, couponRoutes);

  // —— Admin (order matters for overlapping paths) ——
  // 1) Delivery: riders, delivery-orders, overview, earnings, rider-password-resets
  // 2) Customers: cart-orders, coupons, marketplace, customer password-resets, …
  // 3) Vendor: vendors, dashboard, subscriptions, …
  app.use('/api/admin', apiLimiter, deliveryAdminRoutes);
  app.use('/api/admin', apiLimiter, customersAdminRoutes);
  app.use('/api/admin', apiLimiter, vendorAdminRoutes);

  // —— Optional Next.js Admin Panel Integration ——
  const adminDirs = [
    path.resolve(__dirname, '../../admin'),
    path.resolve(__dirname, '../admin'),
    path.resolve(process.cwd(), 'admin'),
    path.resolve(process.cwd()),
    path.resolve(__dirname, '../..'),
  ];
  const adminDir = adminDirs.find((d) => fs.existsSync(path.join(d, '.next')));

  if (!process.env.NEXT_RUNTIME && !process.env.NEXT_STANDALONE_RUNNING && !global.__NEXT_RUNNING__ && adminDir) {
    try {
      let next;
      try {
        next = require('next');
      } catch {
        next = require(path.join(adminDir, 'node_modules', 'next'));
      }
      const nextApp = next({ dev: false, dir: adminDir });
      const handle = nextApp.getRequestHandler();
      await nextApp.prepare();
      console.log('Next.js Admin Panel mounted from:', adminDir);

      app.all('*', (req, res, nextRoute) => {
        if (
          req.path.startsWith('/api') ||
          req.path.startsWith('/uploads') ||
          req.path === '/health' ||
          req.path.startsWith('/legal') ||
          req.path === '/privacy' ||
          req.path === '/terms'
        ) {
          return nextRoute();
        }
        return handle(req, res);
      });
    } catch (err) {
      console.warn('Next.js Admin integration skipped:', err.message);
    }
  }

  app.use(notFoundHandler);
  app.use(errorHandler);

  const http = require('http');
  const net = require('net');
  const server = http.createServer(app);

  // Bypass LiteSpeed (lsnode.js) http.Server.prototype.listen single-instance patch
  net.Server.prototype.listen.call(server, env.port, '0.0.0.0', () => {
    console.log(
      `Lane Cart unified API (vendors+customers+delivery) on http://0.0.0.0:${env.port}`
    );
  });

  setupGracefulShutdown(server);
}

bootstrap().catch((error) => {
  console.error('Failed to start unified server:', error);
  process.exit(1);
});
