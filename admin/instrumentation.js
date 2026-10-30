export async function register() {
  if (process.env.NEXT_RUNTIME === 'nodejs') {
    if (!global.__LANECART_BACKEND_INITIALIZED__) {
      global.__LANECART_BACKEND_INITIALIZED__ = true;
      try {
        process.env.NEXT_STANDALONE_RUNNING = 'true';
        global.__NEXT_RUNNING__ = true;

        const path = require('path');
        const fs = require('fs');
        const candidates = [
          path.resolve(process.cwd(), 'Backend', 'src', 'server.js'),
          path.resolve(__dirname, 'Backend', 'src', 'server.js'),
          path.resolve(__dirname, '..', 'Backend', 'src', 'server.js'),
          path.resolve(__dirname, '..', '..', 'Backend', 'src', 'server.js'),
        ];
        const serverPath = candidates.find((p) => fs.existsSync(p));
        if (serverPath) {
          console.log('[Instrumentation] Bootstrapping LaneCart unified backend from:', serverPath);
          // Use native Node.js require to bypass Webpack bundling interception
          const nodeRequire = typeof __non_webpack_require__ !== 'undefined'
            ? __non_webpack_require__
            : eval('require');
          nodeRequire(serverPath);
        } else {
          console.warn('[Instrumentation] Backend server.js not found in candidates');
        }
      } catch (err) {
        console.warn('[Instrumentation] Backend bootstrap error:', err);
      }
    }
  }
}
