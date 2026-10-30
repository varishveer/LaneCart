require('dotenv').config();

const { connectDb, disconnectDb } = require('../config/db');
const { ensureAdmin } = require('./ensureAdmin');

async function seedAdmin() {
  await connectDb();
  await ensureAdmin();
  await disconnectDb();
  process.exit(0);
}

seedAdmin().catch((error) => {
  console.error(error);
  process.exit(1);
});
