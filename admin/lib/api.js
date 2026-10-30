import { buildLoginUrl } from './adminNavigation';

function getResolvedUrl(envUrl, defaultPort = '9100') {
  let url = envUrl || `http://localhost:${defaultPort}`;
  if (typeof window !== 'undefined') {
    const hostname = window.location.hostname;
    if (hostname && hostname !== 'localhost' && hostname !== '127.0.0.1') {
      if (url.includes('localhost') || url.includes('127.0.0.1')) {
        const protocol = window.location.protocol;
        return `${protocol}//${hostname}:${defaultPort}`;
      }
    }
  }
  return url;
}

export function getApiUrl() {
  return getResolvedUrl(process.env.NEXT_PUBLIC_API_URL, '9100');
}

export function getCustomersApiUrl() {
  return getResolvedUrl(process.env.NEXT_PUBLIC_CUSTOMERS_API_URL, '9100');
}

export function getDeliveryApiUrl() {
  return getResolvedUrl(process.env.NEXT_PUBLIC_DELIVERY_API_URL, '2200');
}

function migrateLegacyStorage() {
  if (typeof window === 'undefined') return;

  const legacyToken = localStorage.getItem('locolo_admin_token');
  if (legacyToken && !localStorage.getItem('lane_cart_admin_token')) {
    localStorage.setItem('lane_cart_admin_token', legacyToken);
  }

  const legacyUser = localStorage.getItem('locolo_admin_user');
  if (legacyUser && !localStorage.getItem('lane_cart_admin_user')) {
    localStorage.setItem('lane_cart_admin_user', legacyUser);
  }

  localStorage.removeItem('locolo_admin_token');
  localStorage.removeItem('locolo_admin_user');
}

function normalizeAdminUser(admin) {
  if (!admin) return admin;

  const next = { ...admin };

  if (typeof next.email === 'string' && next.email.toLowerCase().includes('locolo')) {
    next.email = 'admin@lanecart.in';
  }

  if (typeof next.name === 'string' && /locolo/i.test(next.name)) {
    next.name = 'Lane Cart Admin';
  }

  return next;
}

export function resolveMediaUrl(url) {
  if (!url) return null;
  if (/^https?:\/\//i.test(url)) return url;
  const baseUrl = getApiUrl();
  if (url.startsWith('/')) {
    return `${baseUrl}${url}`;
  }
  return `${baseUrl}/${url}`;
}

/** Prefer Customers API uploads, then fall back to vendor API uploads. */
export function resolveCustomerMediaUrl(url) {
  if (!url) return null;
  if (/^https?:\/\//i.test(url)) return url;
  const baseUrl = getCustomersApiUrl();
  const path = url.startsWith('/') ? url : `/${url}`;
  return `${baseUrl}${path}`;
}

/** Delivery proof photos are stored on the Delivery API (:2200). */
export function resolveDeliveryMediaUrl(url) {
  if (!url) return null;
  if (/^https?:\/\//i.test(url)) return url;
  const baseUrl = getDeliveryApiUrl();
  const path = url.startsWith('/') ? url : `/${url}`;
  return `${baseUrl}${path}`;
}

export function getToken() {
  if (typeof window === 'undefined') return null;
  migrateLegacyStorage();
  return localStorage.getItem('lane_cart_admin_token');
}

export function setToken(token) {
  localStorage.setItem('lane_cart_admin_token', token);
}

export function clearToken() {
  localStorage.removeItem('lane_cart_admin_token');
  localStorage.removeItem('lane_cart_admin_user');
  localStorage.removeItem('locolo_admin_token');
  localStorage.removeItem('locolo_admin_user');
}

export function setAdminUser(admin) {
  localStorage.setItem('lane_cart_admin_user', JSON.stringify(normalizeAdminUser(admin)));
}

export function getAdminUser() {
  if (typeof window === 'undefined') return null;
  migrateLegacyStorage();
  const raw = localStorage.getItem('lane_cart_admin_user');
  if (!raw) return null;
  try {
    return normalizeAdminUser(JSON.parse(raw));
  } catch {
    return null;
  }
}

export async function apiRequest(path, options = {}) {
  const headers = {
    ...(options.body instanceof FormData
      ? {}
      : { 'Content-Type': 'application/json' }),
    ...(options.headers || {}),
  };

  const token = getToken();
  if (token) {
    headers.Authorization = `Bearer ${token}`;
  }

  const baseUrl = getApiUrl();
  const response = await fetch(`${baseUrl}${path}`, {
    ...options,
    headers,
  });

  const data = await response.json().catch(() => ({}));

  if (!response.ok) {
    // Stale/invalid admin session — force re-login.
    if (
      typeof window !== 'undefined' &&
      (response.status === 401 ||
        data.message === 'Admin account is not active' ||
        data.message === 'Session expired. Please login again.') &&
      !path.includes('/api/admin/login')
    ) {
      clearToken();
      window.location.href = buildLoginUrl();
    }

    const error = new Error(data.message || 'Request failed');
    error.status = response.status;
    error.details = data.details;
    throw error;
  }

  return data;
}

export async function customersApiRequest(path, options = {}) {
  const headers = {
    ...(options.body instanceof FormData
      ? {}
      : { 'Content-Type': 'application/json' }),
    ...(options.headers || {}),
  };

  const token = getToken();
  if (token) {
    headers.Authorization = `Bearer ${token}`;
  }

  const baseUrl = getCustomersApiUrl();
  let response;
  try {
    response = await fetch(`${baseUrl}${path}`, {
      ...options,
      headers,
    });
  } catch {
    const error = new Error(
      `Customers API unreachable at ${baseUrl}`
    );
    error.status = 0;
    throw error;
  }

  const data = await response.json().catch(() => ({}));

  if (!response.ok) {
    // Do not wipe admin session — this is a secondary API.
    const error = new Error(data.message || 'Request failed');
    error.status = response.status;
    error.details = data.details;
    throw error;
  }

  return data;
}

export async function deliveryApiRequest(path, options = {}) {
  const headers = {
    ...(options.body instanceof FormData
      ? {}
      : { 'Content-Type': 'application/json' }),
    ...(options.headers || {}),
  };

  const token = getToken();
  if (token) {
    headers.Authorization = `Bearer ${token}`;
  }

  const baseUrl = getDeliveryApiUrl();
  let response;
  try {
    response = await fetch(`${baseUrl}${path}`, {
      ...options,
      headers,
    });
  } catch {
    const error = new Error(
      `Delivery API unreachable at ${baseUrl}`
    );
    error.status = 0;
    throw error;
  }

  const data = await response.json().catch(() => ({}));

  if (!response.ok) {
    const error = new Error(data.message || 'Request failed');
    error.status = response.status;
    error.details = data.details;
    throw error;
  }

  return data;
}

export async function apiMultipart(path, { method = 'PATCH', formData } = {}) {
  const headers = {};
  const token = getToken();
  if (token) {
    headers.Authorization = `Bearer ${token}`;
  }

  const baseUrl = getApiUrl();
  const response = await fetch(`${baseUrl}${path}`, {
    method,
    headers,
    body: formData,
  });

  const data = await response.json().catch(() => ({}));

  if (!response.ok) {
    if (
      typeof window !== 'undefined' &&
      (response.status === 401 ||
        data.message === 'Admin account is not active' ||
        data.message === 'Session expired. Please login again.') &&
      !path.includes('/api/admin/login')
    ) {
      clearToken();
      window.location.href = buildLoginUrl();
    }

    const error = new Error(data.message || 'Request failed');
    error.status = response.status;
    error.details = data.details;
    throw error;
  }

  return data;
}
