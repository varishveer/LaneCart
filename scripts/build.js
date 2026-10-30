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

  // A. Check if Next.js nested standalone files inside an 'admin' directory
  const nestedAdminDir = path.join(standaloneDir, 'admin');
  if (fs.existsSync(nestedAdminDir) && fs.existsSync(path.join(nestedAdminDir, 'server.js'))) {
    console.log('==> Flattening nested admin standalone structure into root standalone...');
    fs.cpSync(nestedAdminDir, standaloneDir, { recursive: true });
  }

  // B. Copy public/ to standalone/public
  const adminPublic = path.join(adminDir, 'public');
  const standalonePublic = path.join(standaloneDir, 'public');
  if (fs.existsSync(adminPublic)) {
    fs.cpSync(adminPublic, standalonePublic, { recursive: true });
  }

  // C. Copy .next/static to standalone/.next/static
  const staticDir = path.join(rootNextDir, 'static');
  const standaloneStatic = path.join(standaloneDir, '.next', 'static');
  if (fs.existsSync(staticDir)) {
    fs.cpSync(staticDir, standaloneStatic, { recursive: true });
  }

  // D. Copy Backend/ to standalone/Backend
  const backendDir = path.join(rootDir, 'Backend');
  const standaloneBackend = path.join(standaloneDir, 'Backend');
  if (fs.existsSync(backendDir)) {
    fs.cpSync(backendDir, standaloneBackend, {
      recursive: true,
      filter: (src) => !src.includes('node_modules') && !src.includes('.data') && !src.includes('uploads')
    });
  }

  // E. Copy .env to standalone/.env
  const envFile = path.join(rootDir, '.env');
  const standaloneEnv = path.join(standaloneDir, '.env');
  if (fs.existsSync(envFile)) {
    fs.copyFileSync(envFile, standaloneEnv);
  }

  // F. Merge root node_modules into standalone node_modules so Next, Express & all dependencies are present
  const rootModules = path.join(rootDir, 'node_modules');
  const standaloneModules = path.join(standaloneDir, 'node_modules');
  if (fs.existsSync(rootModules)) {
    console.log('==> Copying root dependencies into standalone/node_modules...');
    fs.cpSync(rootModules, standaloneModules, { recursive: true });
  }

  // G. Also merge admin node_modules if present
  const adminModules = path.join(adminDir, 'node_modules');
  if (fs.existsSync(adminModules)) {
    console.log('==> Merging admin dependencies into standalone/node_modules...');
    fs.cpSync(adminModules, standaloneModules, { recursive: true });
  }

  // Verify server.js and node_modules/next exist at standalone root!
  const standaloneServer = path.join(standaloneDir, 'server.js');
  const standaloneNext = path.join(standaloneDir, 'node_modules', 'next');
  if (fs.existsSync(standaloneServer) && fs.existsSync(standaloneNext)) {
    console.log('==> VERIFIED: Standalone server.js and node_modules/next are correctly located at standalone root!');
  } else {
    console.warn('==> WARNING: Verify standalone root files:', {
      serverExists: fs.existsSync(standaloneServer),
      nextModuleExists: fs.existsSync(standaloneNext)
    });
  }
}

console.log('==> Build completed successfully!');
process.exit(0);
