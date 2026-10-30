export async function register() {
  if (process.env.NEXT_RUNTIME === 'nodejs') {
    if (!global.__LANECART_BACKEND_INITIALIZED__) {
      global.__LANECART_BACKEND_INITIALIZED__ = true;
      try {
        const path = require('path');
        const fs = require('fs');
        const candidates = [
          path.resolve(process.cwd(), 'Backend', 'src', 'server.js'),
          path.resolve(__dirname, '..', '..', 'Backend', 'src', 'server.js'),
          path.resolve(__dirname, '..', 'Backend', 'src', 'server.js'),
        ];
        const serverPath = candidates.find((p) => fs.existsSync(p));
        if (serverPath) {
          console.log('[Instrumentation] Bootstrapping LaneCart unified backend from:', serverPath);
          require(serverPath);
        } else {
          console.warn('[Instrumentation] Backend server.js not found in candidate paths');
        }
      } catch (err) {
        console.warn('[Instrumentation] Backend bootstrap notice:', err.message);
      }
    }
  }
}
