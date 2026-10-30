const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const morgan = require('morgan');
const rateLimit = require('express-rate-limit');

const env = require('./config/env');
const { connectDb, getDbStatus, setupGracefulShutdown } = require('./config/db');
const { notFoundHandler, errorHandler } = require('./middleware/errorHandler');

const riderRoutes = require('./routes/rider.routes');
const adminRoutes = require('./routes/admin.routes');

async function bootstrap() {
  await connectDb();

  const app = express();
  app.set('trust proxy', 1);

  app.use(
    helmet({
      crossOriginResourcePolicy: { policy: 'cross-origin' },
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

  const { uploadRoot } = require('./middleware/upload');
  app.use('/uploads', express.static(uploadRoot));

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
        ? 'Lane Cart Delivery API is running'
        : 'Lane Cart Delivery API degraded',
      service: 'delivery',
      env: env.nodeEnv,
      time: new Date().toISOString(),
      db,
    });
  });

  app.use('/api/riders', apiLimiter, riderRoutes);
  app.use('/api/admin', apiLimiter, adminRoutes);

  app.use(notFoundHandler);
  app.use(errorHandler);

  const server = app.listen(env.port, '0.0.0.0', () => {
    console.log(
      `Lane Cart Delivery API listening on http://0.0.0.0:${env.port}`
    );
  });

  setupGracefulShutdown(server);
}

bootstrap().catch((error) => {
  console.error('Failed to start Delivery API:', error);
  process.exit(1);
});
