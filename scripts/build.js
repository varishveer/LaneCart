const { execSync } = require('child_process');
const fs = require('fs');
const path = require('path');

console.log('==> Building Next.js Admin Panel with Standalone output...');

const isWin = process.platform === 'win32';
const npmCmd = isWin ? 'npm.cmd' : 'npm';

try {
  execSync(`${npmCmd} --prefix admin run build`, { stdio: 'inherit' });
} catch (error) {
  console.error('Next.js build failed:', error.message);
  process.exit(1);
}

const adminNextDir = path.resolve(__dirname, '..', 'admin', '.next');
const rootNextDir = path.resolve(__dirname, '..', '.next');

if (fs.existsSync(adminNextDir)) {
  console.log('==> Syncing build artifacts to root .next directory...');
  fs.cpSync(adminNextDir, rootNextDir, { recursive: true });
}

const standaloneDir = path.join(rootNextDir, 'standalone');
if (fs.existsSync(standaloneDir)) {
  console.log('==> SUCCESS: Standalone server verified at:', standaloneDir);
} else {
  console.warn('==> Standalone directory not found at root .next/standalone');
}

console.log('==> Build completed successfully!');
process.exit(0);
