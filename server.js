/**
 * Lane Cart Unified Production Server for Hostinger
 * Serves both Backend API (/api/*) and Admin Web Panel (/*) on single domain.
 */
const path = require('path');

// Change working directory to Backend so environment and uploads resolve cleanly
process.chdir(path.join(__dirname, 'Backend'));

// Start the unified backend & admin server
require('./Backend/src/server.js');

