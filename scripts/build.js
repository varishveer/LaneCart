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

const rootDir = path.resolve(__dirname, '..');
const adminDir = path.resolve(rootDir, 'admin');
const adminNextDir = path.resolve(adminDir, '.next');
const rootNextDir = path.resolve(rootDir, '.next');

// 1. Copy admin/.next to root .next
if (fs.existsSync(adminNextDir)) {
  console.log('==> Syncing build artifacts to root .next directory...');
  fs.cpSync(adminNextDir, rootNextDir, { recursive: true });
}

const standaloneDir = path.join(rootNextDir, 'standalone');
if (fs.existsSync(standaloneDir)) {
  console.log('==> Preparing standalone runtime requirements...');

  // A. Copy public/ to standalone/public
  const adminPublic = path.join(adminDir, 'public');
  const standalonePublic = path.join(standaloneDir, 'public');
  if (fs.existsSync(adminPublic)) {
    fs.cpSync(adminPublic, standalonePublic, { recursive: true });
  }

  // B. Copy .next/static to standalone/.next/static
  const staticDir = path.join(rootNextDir, 'static');
  const standaloneStatic = path.join(standaloneDir, '.next', 'static');
  if (fs.existsSync(staticDir)) {
    fs.cpSync(staticDir, standaloneStatic, { recursive: true });
  }

  // C. Copy Backend/ to standalone/Backend
  const backendDir = path.join(rootDir, 'Backend');
  const standaloneBackend = path.join(standaloneDir, 'Backend');
  if (fs.existsSync(backendDir)) {
    fs.cpSync(backendDir, standaloneBackend, {
      recursive: true,
      filter: (src) => !src.includes('node_modules') && !src.includes('.data')
    });
  }

  // D. Copy .env to standalone/.env
  const envFile = path.join(rootDir, '.env');
  const standaloneEnv = path.join(standaloneDir, '.env');
  if (fs.existsSync(envFile)) {
    fs.copyFileSync(envFile, standaloneEnv);
  }

  // E. Merge root node_modules into standalone node_modules so Express & dependencies are present
  const rootModules = path.join(rootDir, 'node_modules');
  const standaloneModules = path.join(standaloneDir, 'node_modules');
  if (fs.existsSync(rootModules)) {
    console.log('==> Copying backend dependencies into standalone runtime...');
    fs.cpSync(rootModules, standaloneModules, { recursive: true });
  }

  console.log('==> Standalone bundle prepared with Backend and all dependencies.');
}

console.log('==> Build completed successfully!');
process.exit(0);
