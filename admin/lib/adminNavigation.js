export const LAST_ADMIN_PATH_KEY = 'lane_cart_admin_last_path';

export function isAuthExemptPath(pathname = '') {
  const path = String(pathname || '').split('?')[0];
  return !path || path === '/' || path === '/login';
}

export function saveLastAdminPath(pathname = '', search = '') {
  if (typeof window === 'undefined') return;
  const path = String(pathname || '');
  if (isAuthExemptPath(path)) return;
  const full = search ? `${path}${search}` : path;
  sessionStorage.setItem(LAST_ADMIN_PATH_KEY, full);
}

export function getLastAdminPath(fallback = '/dashboard') {
  if (typeof window === 'undefined') return fallback;
  const stored = sessionStorage.getItem(LAST_ADMIN_PATH_KEY);
  if (stored && !isAuthExemptPath(stored)) return stored;
  return fallback;
}

export function resolveRedirectPath(nextParam, fallback = '/dashboard') {
  const next = typeof nextParam === 'string' ? nextParam.trim() : '';
  if (next && next.startsWith('/') && !isAuthExemptPath(next)) {
    return next;
  }
  return getLastAdminPath(fallback);
}

export function buildLoginUrl(returnPath) {
  if (typeof window === 'undefined') return '/login';

  const path =
    returnPath ||
    `${window.location.pathname || ''}${window.location.search || ''}`;

  if (!path || isAuthExemptPath(path.split('?')[0])) return '/login';
  return `/login?next=${encodeURIComponent(path)}`;
}
