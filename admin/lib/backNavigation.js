/**
 * Parent route for admin back navigation.
 * Dashboard is home — no back button there.
 */
export function getBackConfig(pathname = '') {
  const path = String(pathname || '');

  if (!path || path === '/dashboard' || path === '/') {
    return null;
  }

  // Nested: vendor shop detail (named vendor pages are top-level, not details)
  const vendorDetail = path.match(/^\/vendors\/([^/]+)$/);
  if (
    vendorDetail &&
    !['registrations', 'manage', 'subscriptions', 'earnings'].includes(
      vendorDetail[1]
    )
  ) {
    return { href: '/vendors/manage', label: 'Vendor management' };
  }

  // Nested: rider detail
  const riderDetail = path.match(/^\/riders\/([^/]+)$/);
  if (
    riderDetail &&
    !['registrations', 'manage', 'password-resets'].includes(riderDetail[1])
  ) {
    return { href: '/riders/manage', label: 'All riders' };
  }

  // Nested: price request user detail
  if (path.startsWith('/price-requests/user/')) {
    return { href: '/price-requests', label: 'Price requests' };
  }

  // Vendor / rider section hubs
  if (path.startsWith('/vendors/') || path.startsWith('/riders/')) {
    return { href: '/dashboard', label: 'Dashboard' };
  }

  // All other top-level admin pages → dashboard
  return { href: '/dashboard', label: 'Dashboard' };
}

export function shouldShowBack(pathname = '') {
  return Boolean(getBackConfig(pathname));
}
