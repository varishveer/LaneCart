/**
 * Store media as relative /uploads/... paths so customer phones never get
 * localhost / LAN-only absolute URLs that cannot load on-device.
 */
function toUploadsPath(filename, folder) {
  if (!filename) return null;
  const raw = String(filename).trim();
  if (!raw) return null;
  if (/^https?:\/\//i.test(raw)) {
    try {
      const u = new URL(raw);
      return u.pathname || raw;
    } catch (_) {
      return raw;
    }
  }
  if (raw.includes('/uploads/')) {
    return raw.startsWith('/') ? raw : `/${raw}`;
  }
  return `/uploads/${folder}/${raw}`;
}

function shopPhotoPublicUrl(_req, filename) {
  return toUploadsPath(filename, 'shop-photos');
}

function productPhotoPublicUrl(_req, filename) {
  return toUploadsPath(filename, 'product-photos');
}

function paymentQrPublicUrl(_req, filename) {
  return toUploadsPath(filename, 'payment-qr');
}

module.exports = {
  shopPhotoPublicUrl,
  productPhotoPublicUrl,
  paymentQrPublicUrl,
  toUploadsPath,
};
