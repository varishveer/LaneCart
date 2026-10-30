const env = require('../config/env');

/**
 * Rewrites media paths so the customer app can load vendor photos on a phone.
 *
 * - Relative `/uploads/...` → MEDIA_PUBLIC_URL + path (or leave relative for app)
 * - Absolute localhost / 127.0.0.1 URLs → strip host (phones cannot load PC localhost)
 */
function resolvePublicMediaUrl(url) {
  if (!url || typeof url !== 'string') return null;
  const trimmed = url.trim();
  if (!trimmed) return null;

  if (/^https?:\/\//i.test(trimmed)) {
    try {
      const parsed = new URL(trimmed);
      const host = (parsed.hostname || '').toLowerCase();
      const isLoopback =
        host === 'localhost' ||
        host === '127.0.0.1' ||
        host === '0.0.0.0' ||
        host === '::1';

      if (!isLoopback) {
        return trimmed;
      }

      const pathPart = parsed.pathname.startsWith('/')
        ? parsed.pathname
        : `/${parsed.pathname}`;
      if (env.mediaPublicUrl) {
        return `${env.mediaPublicUrl}${pathPart}`;
      }
      return pathPart;
    } catch (_) {
      return trimmed;
    }
  }

  const pathPart = trimmed.startsWith('/') ? trimmed : `/${trimmed}`;
  if (env.mediaPublicUrl) {
    return `${env.mediaPublicUrl}${pathPart}`;
  }
  return pathPart;
}

function mapMediaList(urls) {
  if (!Array.isArray(urls)) return [];
  return urls.map(resolvePublicMediaUrl).filter(Boolean);
}

module.exports = {
  resolvePublicMediaUrl,
  mapMediaList,
};
