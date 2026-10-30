const mongoose = require('mongoose');
const env = require('./env');

const MAX_CONNECT_RETRIES = 5;
const RETRY_DELAY_MS = 3000;

function getConnectionOptions() {
  const options = {
    // Production-grade pool + timeouts
    maxPoolSize: env.nodeEnv === 'production' ? 20 : 10,
    minPoolSize: env.nodeEnv === 'production' ? 2 : 0,
    serverSelectionTimeoutMS: 10000,
    socketTimeoutMS: 45000,
    connectTimeoutMS: 10000,
    heartbeatFrequencyMS: 10000,
    retryWrites: true,
    retryReads: true,
  };

  // Only force IPv4 for local connections (avoids localhost → ::1 issues on Windows)
  // Do not set family: 4 on mongodb+srv:// (Atlas) as it breaks SRV replica set discovery
  if (
    env.mongodbUri &&
    !env.mongodbUri.startsWith('mongodb+srv://') &&
    (env.mongodbUri.includes('127.0.0.1') || env.mongodbUri.includes('localhost'))
  ) {
    options.family = 4;
  }

  return options;
}

function registerConnectionEvents() {
  const { connection } = mongoose;

  connection.on('connected', () => {
    console.log(
      `MongoDB connected → ${connection.host}:${connection.port}/${connection.name}`
    );
  });

  connection.on('error', (error) => {
    console.error('MongoDB connection error:', error.message);
  });

  connection.on('disconnected', () => {
    console.warn('MongoDB disconnected');
  });

  connection.on('reconnected', () => {
    console.log('MongoDB reconnected');
  });
}

function sleep(ms) {
  return new Promise((resolve) => setTimeout(resolve, ms));
}

async function connectWithRetry(uri, options) {
  let lastError;

  for (let attempt = 1; attempt <= MAX_CONNECT_RETRIES; attempt += 1) {
    try {
      await mongoose.connect(uri, options);
      return;
    } catch (error) {
      lastError = error;
      console.error(
        `MongoDB connect attempt ${attempt}/${MAX_CONNECT_RETRIES} failed: ${error.message}`
      );
      if (attempt < MAX_CONNECT_RETRIES) {
        await sleep(RETRY_DELAY_MS);
      }
    }
  }

  throw lastError;
}

async function connectDb() {
  if (env.useMemoryDb) {
    throw new Error(
      'USE_MEMORY_DB is enabled. Set USE_MEMORY_DB=false and a real MONGODB_URI ' +
        '(e.g. mongodb://127.0.0.1:27017/lanecart) for production MongoDB.'
    );
  }

  if (!env.mongodbUri || env.mongodbUri === 'memory') {
    throw new Error(
      'Invalid MONGODB_URI. Use a real MongoDB connection string, e.g. ' +
        'mongodb://127.0.0.1:27017/lanecart'
    );
  }

  mongoose.set('strictQuery', true);
  registerConnectionEvents();

  await connectWithRetry(env.mongodbUri, getConnectionOptions());
}

async function disconnectDb() {
  if (mongoose.connection.readyState !== 0) {
    await mongoose.disconnect();
    console.log('MongoDB connection closed');
  }
}

function getDbStatus() {
  const states = {
    0: 'disconnected',
    1: 'connected',
    2: 'connecting',
    3: 'disconnecting',
  };

  const { connection } = mongoose;
  return {
    state: states[connection.readyState] || 'unknown',
    readyState: connection.readyState,
    host: connection.host || null,
    port: connection.port || null,
    name: connection.name || null,
  };
}

async function setupGracefulShutdown(server) {
  let shuttingDown = false;

  const shutdown = async (signal) => {
    if (shuttingDown) return;
    shuttingDown = true;

    console.log(`\n${signal} received, shutting down gracefully...`);

    const forceTimer = setTimeout(() => {
      console.error('Forced shutdown after timeout');
      process.exit(1);
    }, 10000);
    forceTimer.unref();

    try {
      if (server) {
        await new Promise((resolve, reject) => {
          server.close((error) => (error ? reject(error) : resolve()));
        });
      }
      await disconnectDb();
      process.exit(0);
    } catch (error) {
      console.error('Error during shutdown:', error.message);
      process.exit(1);
    }
  };

  process.once('SIGINT', () => shutdown('SIGINT'));
  process.once('SIGTERM', () => shutdown('SIGTERM'));
}

module.exports = {
  connectDb,
  disconnectDb,
  getDbStatus,
  setupGracefulShutdown,
};
