const path = require('path');
const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
const rateLimit = require('express-rate-limit');
const fs = require('fs');

const env = require('./config/env');
const { connectDb, getDbStatus, setupGracefulShutdown } = require('./config/db');
const { notFoundHandler, errorHandler } = require('./middleware/errorHandler');

const customerRoutes = require('./routes/customer.routes');
const adminRoutes = require('./routes/admin.routes');

async function bootstrap() {
  await connectDb();

  if (!fs.existsSync(env.uploadRoot)) {
    console.warn(
      `Upload directory missing: ${env.uploadRoot} (product images may 404)`
    );
  } else {
    console.log(`Serving uploads from ${env.uploadRoot}`);
  }

  const app = express();
  app.set('trust proxy', 1);

  app.use(
    helmet({
      crossOriginResourcePolicy: { policy: 'cross-origin' },
      // Public legal HTML pages use a small stylesheet; API does not need CSP.
      contentSecurityPolicy: false,
    })
  );

  app.use(
    cors({
      origin(origin, callback) {
        return callback(null, true);
      },
      credentials: true,
    })
  );

  app.use(express.json({ limit: '1mb' }));
  app.use(express.urlencoded({ extended: true }));
  app.use(morgan(env.nodeEnv === 'production' ? 'combined' : 'dev'));

  app.use(
    '/uploads',
    express.static(env.uploadRoot, {
      maxAge: env.nodeEnv === 'production' ? '7d' : 0,
    })
  );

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
        ? 'Lane Cart Customers API is running'
        : 'Lane Cart Customers API degraded',
      service: 'customers',
      env: env.nodeEnv,
      time: new Date().toISOString(),
      db,
    });
  });

  app.use('/api/customers', apiLimiter, customerRoutes);
  app.use('/api/admin', apiLimiter, adminRoutes);

  app.use(notFoundHandler);
  app.use(errorHandler);

  const server = app.listen(env.port, '0.0.0.0', () => {
    console.log(
      `Lane Cart Customers API listening on http://0.0.0.0:${env.port}`
    );
  });

  setupGracefulShutdown(server);
}

bootstrap().catch((error) => {
  console.error('Failed to start Customers API:', error);
  process.exit(1);
});
