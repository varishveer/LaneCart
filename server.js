/**
 * Lane Cart Unified Production Server for Hostinger
 * Serves both Backend API (/api/*) and Admin Web Panel (/*) on single domain.
 */
const path = require('path');

// Ensure working directory is set to root so .next, uploads, and Backend resolve cleanly
process.chdir(__dirname);

// Load environment variables
require('dotenv').config({ path: path.join(__dirname, '.env') });
require('dotenv').config({ path: path.join(__dirname, 'Backend', '.env') });

// Start the unified backend & admin server
require('./Backend/src/server.js');
