'use client';

import Link from 'next/link';
import { usePathname, useRouter } from 'next/navigation';
import { useEffect, useState } from 'react';
import PremiumBackButton from '@/components/ui/PremiumBackButton';
import LoadingScreen from '@/components/ui/LoadingScreen';
import {
  ADMIN_AUTO_REFRESH_MS,
  dispatchAdminAutoRefresh,
} from '@/lib/adminAutoRefresh';
import { getBackConfig } from '@/lib/backNavigation';
import {
  buildLoginUrl,
  saveLastAdminPath,
} from '@/lib/adminNavigation';
import { clearToken, getAdminUser, getToken } from '@/lib/api';

const icon = {
  dashboard: (
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
      <rect x="3" y="3" width="7" height="7" rx="1.5" />
      <rect x="14" y="3" width="7" height="7" rx="1.5" />
      <rect x="3" y="14" width="7" height="7" rx="1.5" />
      <rect x="14" y="14" width="7" height="7" rx="1.5" />
    </svg>
  ),
  book: (
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
      <path d="M4 19.5A2.5 2.5 0 0 1 6.5 17H20" />
      <path d="M6.5 2H20v20H6.5A2.5 2.5 0 0 1 4 19.5v-15A2.5 2.5 0 0 1 6.5 2z" />
      <line x1="8" y1="7" x2="16" y2="7" />
      <line x1="8" y1="11" x2="14" y2="11" />
    </svg>
  ),
  shop: (
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
      <path d="M3 9l9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z" />
      <polyline points="9 22 9 12 15 12 15 22" />
    </svg>
  ),
  clipboard: (
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
      <path d="M16 4h2a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2h2" />
      <rect x="8" y="2" width="8" height="4" rx="1" />
    </svg>
  ),
  card: (
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
      <rect x="2" y="5" width="20" height="14" rx="2" />
      <line x1="2" y1="10" x2="22" y2="10" />
    </svg>
  ),
  money: (
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
      <line x1="12" y1="1" x2="12" y2="23" />
      <path d="M17 5H9.5a3.5 3.5 0 0 0 0 7h5a3.5 3.5 0 0 1 0 7H6" />
    </svg>
  ),
  charges: (
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
      <rect x="2" y="5" width="20" height="14" rx="2" />
      <line x1="2" y1="10" x2="22" y2="10" />
      <line x1="6" y1="15" x2="10" y2="15" />
    </svg>
  ),
  rider: (
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
      <circle cx="5" cy="17" r="2.5" />
      <circle cx="19" cy="17" r="2.5" />
      <path d="M8 17h6" />
      <path d="M5 12l2-5h7l3 5" />
      <path d="M12 7V4" />
    </svg>
  ),
  bag: (
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
      <path d="M6 2L3 6v14a2 2 0 0 0 2 2h14a2 2 0 0 0 2-2V6l-3-4z" />
      <line x1="3" y1="6" x2="21" y2="6" />
      <path d="M16 10a4 4 0 0 1-8 0" />
    </svg>
  ),
  cart: (
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
      <circle cx="9" cy="21" r="1" />
      <circle cx="20" cy="21" r="1" />
      <path d="M1 1h4l2.68 13.39a2 2 0 0 0 2 1.61h9.72a2 2 0 0 0 2-1.61L23 6H6" />
    </svg>
  ),
  returns: (
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
      <polyline points="1 4 1 10 7 10" />
      <path d="M3.51 15a9 9 0 1 0 2.13-9.36L1 10" />
    </svg>
  ),
  search: (
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
      <circle cx="11" cy="11" r="8" />
      <line x1="21" y1="21" x2="16.65" y2="16.65" />
    </svg>
  ),
  file: (
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
      <path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z" />
      <polyline points="14 2 14 8 20 8" />
    </svg>
  ),
  heart: (
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
      <path d="M20.84 4.61a5.5 5.5 0 0 0-7.78 0L12 5.67l-1.06-1.06a5.5 5.5 0 0 0-7.78 7.78l1.06 1.06L12 21.23l7.78-7.78 1.06-1.06a5.5 5.5 0 0 0 0-7.78z" />
    </svg>
  ),
  pin: (
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
      <path d="M21 10c0 7-9 13-9 13s-9-6-9-13a9 9 0 0 1 18 0z" />
      <circle cx="12" cy="10" r="3" />
    </svg>
  ),
  lock: (
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
      <rect x="3" y="11" width="18" height="11" rx="2" />
      <path d="M7 11V7a5 5 0 0 1 10 0v4" />
    </svg>
  ),
  chat: (
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
      <path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z" />
    </svg>
  ),
  star: (
    <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
      <polygon points="12 2 15.09 8.26 22 9.27 17 14.14 18.18 21.02 12 17.77 5.82 21.02 7 14.14 2 9.27 8.91 8.26 12 2" />
    </svg>
  ),
};

const opsPlaybookLink = {
  href: '/ops-playbook',
  label: 'Ops playbook',
  match: (path) => path.startsWith('/ops-playbook'),
  icon: icon.book,
};

/** Named vendor routes that are pages of their own, not a shop detail id. */
const VENDOR_RESERVED_SEGMENTS = [
  'registrations',
  'manage',
  'subscriptions',
  'earnings',
];
const RIDER_RESERVED_SEGMENTS = [
  'registrations',
  'manage',
  'password-resets',
];

function isVendorDetailPath(path) {
  const match = path.match(/^\/vendors\/([^/]+)$/);
  if (!match) return false;
  return !VENDOR_RESERVED_SEGMENTS.includes(match[1]);
}

function isRiderDetailPath(path) {
  const match = path.match(/^\/riders\/([^/]+)$/);
  if (!match) return false;
  return !RIDER_RESERVED_SEGMENTS.includes(match[1]);
}

const navSections = [
  {
    id: 'overview',
    label: 'Overview',
    links: [
      {
        href: '/dashboard',
        label: 'Dashboard',
        match: (path) => path.startsWith('/dashboard'),
        icon: icon.dashboard,
      },
    ],
  },
  {
    id: 'transactions',
    label: 'Transactions',
    links: [
      {
        href: '/monthly-transactions',
        label: 'Monthly transactions',
        match: (path) => path.startsWith('/monthly-transactions'),
        icon: icon.file,
      },
      {
        href: '/checkout-charges',
        label: 'Checkout charges',
        match: (path) => path.startsWith('/checkout-charges'),
        icon: icon.charges,
      },
      {
        href: '/coupons',
        label: 'Coupons',
        match: (path) => path.startsWith('/coupons'),
        icon: icon.card,
      },
      {
        href: '/categories',
        label: 'Shop Categories',
        match: (path) => path.startsWith('/categories'),
        icon: icon.book,
      },
      {
        href: '/markets',
        label: 'Market Locations',
        match: (path) => path.startsWith('/markets'),
        icon: icon.pin,
      },
      {
        href: '/delivery-earnings',
        label: 'Rider collections',
        match: (path) => path.startsWith('/delivery-earnings'),
        icon: icon.money,
      },
      {
        href: '/vendors/earnings',
        label: 'Vendor earnings',
        match: (path) => path.startsWith('/vendors/earnings'),
        icon: icon.shop,
      },
      {
        href: '/vendors/subscriptions',
        label: 'Subscription requests',
        match: (path) => path.startsWith('/vendors/subscriptions'),
        icon: icon.card,
      },
    ],
  },
  {
    id: 'orders',
    label: 'Orders',
    links: [
      {
        href: '/cart-orders',
        label: 'Cart orders',
        match: (path) => path.startsWith('/cart-orders'),
        icon: icon.bag,
      },
      {
        href: '/enquiry-orders',
        label: 'Enquiry orders',
        match: (path) => path.startsWith('/enquiry-orders'),
        icon: icon.file,
      },
      {
        href: '/returns',
        label: 'Returns',
        match: (path) => path.startsWith('/returns'),
        icon: icon.returns,
      },
      {
        href: '/upi-payments',
        label: 'UPI payments',
        match: (path) => path.startsWith('/upi-payments'),
        icon: icon.money,
      },
      {
        href: '/enquiries',
        label: 'Enquiries',
        match: (path) =>
          path.startsWith('/enquiries') &&
          !path.startsWith('/enquiry-orders'),
        icon: icon.search,
      },
      {
        href: '/price-requests',
        label: 'Price requests',
        match: (path) => path.startsWith('/price-requests'),
        icon: icon.money,
      },
    ],
  },
  {
    id: 'vendors',
    label: 'Vendors',
    links: [
      {
        href: '/vendors/registrations',
        label: 'New registrations',
        match: (path) => path.startsWith('/vendors/registrations'),
        icon: icon.clipboard,
      },
      {
        href: '/vendors/manage',
        label: 'Vendor management',
        match: (path) =>
          path.startsWith('/vendors/manage') || isVendorDetailPath(path),
        icon: icon.shop,
      },
    ],
  },
  {
    id: 'riders',
    label: 'Riders',
    links: [
      {
        href: '/riders/registrations',
        label: 'New registrations',
        match: (path) =>
          path === '/riders' || path.startsWith('/riders/registrations'),
        icon: icon.clipboard,
      },
      {
        href: '/riders/manage',
        label: 'All riders',
        match: (path) =>
          path.startsWith('/riders/manage') || isRiderDetailPath(path),
        icon: icon.rider,
      },
      {
        href: '/riders/password-resets',
        label: 'Password resets',
        match: (path) => path.startsWith('/riders/password-resets'),
        icon: icon.lock,
      },
      {
        href: '/delivery-orders',
        label: 'Delivery orders',
        match: (path) => path.startsWith('/delivery-orders'),
        icon: icon.bag,
      },
    ],
  },
  {
    id: 'customers',
    label: 'Customers',
    links: [
      {
        href: '/marketplace',
        label: 'Marketplace',
        match: (path) => path.startsWith('/marketplace'),
        icon: icon.cart,
      },
      {
        href: '/reviews',
        label: 'Reviews',
        match: (path) => path.startsWith('/reviews'),
        icon: icon.star,
      },
      {
        href: '/password-resets',
        label: 'Password resets',
        match: (path) => path.startsWith('/password-resets'),
        icon: icon.lock,
      },
      {
        href: '/support',
        label: 'Support',
        match: (path) => path.startsWith('/support'),
        icon: icon.chat,
      },
    ],
  },
];

function pageTitle(pathname) {
  if (pathname.startsWith('/vendors/registrations')) return 'New registrations';
  if (pathname.startsWith('/vendors/manage')) return 'Vendor management';
  if (pathname.startsWith('/vendors/subscriptions')) return 'Subscription requests';
  if (pathname.startsWith('/vendors/earnings')) return 'Vendor earnings';
  if (isVendorDetailPath(pathname)) return 'Shop Details';
  if (pathname.startsWith('/vendors')) return 'Vendors';
  if (pathname.startsWith('/riders/registrations') || pathname === '/riders') {
    return 'New registrations';
  }
  if (pathname.startsWith('/riders/manage')) return 'All riders';
  if (pathname.startsWith('/riders/password-resets')) {
    return 'Rider password resets';
  }
  if (isRiderDetailPath(pathname)) return 'Rider Details';
  if (pathname.startsWith('/riders')) return 'Riders';
  if (pathname.startsWith('/delivery-orders')) return 'Delivery orders';
  if (pathname.startsWith('/delivery-earnings')) return 'Rider collections';
  if (pathname.startsWith('/marketplace')) return 'Marketplace';
  if (pathname.startsWith('/cart-orders')) return 'Cart orders';
  if (pathname.startsWith('/returns')) return 'Returns';
  if (pathname.startsWith('/upi-payments')) return 'UPI payments';
  if (pathname.startsWith('/checkout-charges')) return 'Checkout charges';
  if (pathname.startsWith('/coupons')) return 'Coupons';
  if (pathname.startsWith('/categories')) return 'Shop Categories';
  if (pathname.startsWith('/markets')) return 'Market Locations';
  if (pathname.startsWith('/monthly-transactions')) return 'Monthly transactions';
  if (pathname.startsWith('/enquiry-orders')) return 'Enquiry orders';
  if (pathname.startsWith('/price-requests')) return 'Price requests';
  if (pathname.startsWith('/password-resets')) return 'Password resets';
  if (pathname.startsWith('/reviews')) return 'Reviews';
  if (pathname.startsWith('/enquiries')) return 'Enquiries';
  if (pathname.startsWith('/support')) return 'Support';
  if (pathname.startsWith('/ops-playbook')) return 'Ops playbook';
  if (pathname.startsWith('/dashboard')) return 'Dashboard';
  return 'Admin';
}

function flattenLinks(items = []) {
  return items.flatMap((item) =>
    item.type === 'submenu' ? item.children || [] : [item]
  );
}

function sectionLinks(section) {
  return flattenLinks(section.links || []);
}

function sectionIdForPath(pathname) {
  if (pathname.startsWith('/ops-playbook')) return 'ops';
  // Subscription requests + rider collections + categories + markets live under Transactions.
  if (pathname.startsWith('/vendors/subscriptions')) return 'transactions';
  if (pathname.startsWith('/vendors/earnings')) return 'transactions';
  if (pathname.startsWith('/delivery-earnings')) return 'transactions';
  if (pathname.startsWith('/categories')) return 'transactions';
  if (pathname.startsWith('/markets')) return 'transactions';
  // Prefer domain sections over Transactions shortcuts for page eyebrow.
  const preferred = [
    'customers',
    'vendors',
    'riders',
    'orders',
    'transactions',
    'overview',
  ];
  for (const id of preferred) {
    const section = navSections.find((row) => row.id === id);
    if (section && sectionLinks(section).some((link) => link.match(pathname))) {
      return section.id;
    }
  }
  return 'overview';
}

function NavDropdownLinks({
  links,
  pathname,
  onNavigate,
  openSubmenuId,
  onToggleSubmenu,
}) {
  return (
    <div className="admin-topnav-dropdown-grid">
      {links.map((link) => {
        if (link.type === 'submenu') {
          const active = link.match?.(pathname);
          const open = openSubmenuId === link.id || Boolean(active);
          return (
            <div
              key={link.id}
              className={`admin-topnav-submenu${open ? ' is-open' : ''}${
                active ? ' has-active' : ''
              }`}
              onMouseEnter={() => onToggleSubmenu?.(link.id, true)}
            >
              <button
                type="button"
                className={`admin-topnav-dropdown-link admin-topnav-submenu-trigger${
                  active ? ' active' : ''
                }`}
                aria-expanded={open}
                onClick={(event) => {
                  event.preventDefault();
                  event.stopPropagation();
                  onToggleSubmenu?.(link.id, openSubmenuId === link.id ? false : true);
                }}
              >
                <span className="admin-topnav-dropdown-icon">{link.icon}</span>
                <span className="admin-topnav-dropdown-text">{link.label}</span>
                <span className="admin-topnav-submenu-chevron" aria-hidden>
                  <svg
                    viewBox="0 0 24 24"
                    fill="none"
                    stroke="currentColor"
                    strokeWidth="2.2"
                    strokeLinecap="round"
                    strokeLinejoin="round"
                  >
                    <polyline points="9 18 15 12 9 6" />
                  </svg>
                </span>
              </button>

              <div className="admin-topnav-submenu-panel">
                <div className="admin-topnav-submenu-head">Orders</div>
                {(link.children || []).map((child) => {
                  const childActive = child.match(pathname);
                  return (
                    <Link
                      key={child.href}
                      href={child.href}
                      className={`admin-topnav-dropdown-link${
                        childActive ? ' active' : ''
                      }`}
                      onClick={onNavigate}
                    >
                      <span className="admin-topnav-dropdown-icon">
                        {child.icon}
                      </span>
                      <span className="admin-topnav-dropdown-text">
                        {child.label}
                      </span>
                    </Link>
                  );
                })}
              </div>
            </div>
          );
        }

        const active = link.match(pathname);
        return (
          <Link
            key={link.href}
            href={link.href}
            className={`admin-topnav-dropdown-link${active ? ' active' : ''}`}
            onClick={onNavigate}
            onMouseEnter={() => onToggleSubmenu?.(null, false)}
          >
            <span className="admin-topnav-dropdown-icon">{link.icon}</span>
            <span className="admin-topnav-dropdown-text">{link.label}</span>
          </Link>
        );
      })}
    </div>
  );
}

function MobileNavLinks({ links, pathname, onNavigate, openSubmenuId, onToggleSubmenu }) {
  return (
    <div className="admin-topnav-dropdown-grid">
      {links.map((link) => {
        if (link.type === 'submenu') {
          const active = link.match?.(pathname);
          const open = openSubmenuId === link.id;
          return (
            <div key={link.id} className="admin-mobile-submenu">
              <button
                type="button"
                className={`admin-topnav-dropdown-link admin-mobile-submenu-trigger${
                  active ? ' active' : ''
                }`}
                aria-expanded={open}
                onClick={() => onToggleSubmenu(link.id, !open)}
              >
                <span className="admin-topnav-dropdown-icon">{link.icon}</span>
                <span className="admin-topnav-dropdown-text">{link.label}</span>
                <span
                  className={`admin-topnav-submenu-chevron${
                    open ? ' is-open' : ''
                  }`}
                  aria-hidden
                >
                  <svg
                    viewBox="0 0 24 24"
                    fill="none"
                    stroke="currentColor"
                    strokeWidth="2.2"
                    strokeLinecap="round"
                    strokeLinejoin="round"
                  >
                    <polyline points="6 9 12 15 18 9" />
                  </svg>
                </span>
              </button>
              {open ? (
                <div className="admin-mobile-submenu-panel">
                  {(link.children || []).map((child) => {
                    const childActive = child.match(pathname);
                    return (
                      <Link
                        key={child.href}
                        href={child.href}
                        className={`admin-topnav-dropdown-link${
                          childActive ? ' active' : ''
                        }`}
                        onClick={onNavigate}
                      >
                        <span className="admin-topnav-dropdown-icon">
                          {child.icon}
                        </span>
                        <span className="admin-topnav-dropdown-text">
                          {child.label}
                        </span>
                      </Link>
                    );
                  })}
                </div>
              ) : null}
            </div>
          );
        }

        const active = link.match(pathname);
        return (
          <Link
            key={link.href}
            href={link.href}
            className={`admin-topnav-dropdown-link${active ? ' active' : ''}`}
            onClick={onNavigate}
          >
            <span className="admin-topnav-dropdown-icon">{link.icon}</span>
            <span className="admin-topnav-dropdown-text">{link.label}</span>
          </Link>
        );
      })}
    </div>
  );
}

export default function AdminShell({ children }) {
  const pathname = usePathname();
  const router = useRouter();
  const [admin, setAdmin] = useState(null);
  const [ready, setReady] = useState(false);
  const [mobileOpen, setMobileOpen] = useState(false);
  const [openSubmenuId, setOpenSubmenuId] = useState(null);

  useEffect(() => {
    if (!getToken()) {
      router.replace(buildLoginUrl());
      return;
    }
    setAdmin(getAdminUser());
    setReady(true);
  }, [router, pathname]);

  useEffect(() => {
    if (!ready || !getToken() || typeof window === 'undefined') return;
    saveLastAdminPath(window.location.pathname, window.location.search);
  }, [ready, pathname]);

  useEffect(() => {
    if (!ready) return undefined;
    const id = setInterval(dispatchAdminAutoRefresh, ADMIN_AUTO_REFRESH_MS);
    return () => clearInterval(id);
  }, [ready]);

  useEffect(() => {
    setMobileOpen(false);
    setOpenSubmenuId(null);
  }, [pathname]);

  function logout() {
    clearToken();
    router.replace('/login');
  }

  function closeMenus() {
    setMobileOpen(false);
    setOpenSubmenuId(null);
  }

  function toggleSubmenu(id, nextOpen) {
    setOpenSubmenuId(nextOpen ? id : null);
  }

  const initial = admin?.name?.charAt(0)?.toUpperCase() || 'A';
  const back = getBackConfig(pathname);
  const activeSection = sectionIdForPath(pathname);

  if (!ready) {
    return <LoadingScreen message="Checking session..." />;
  }

  return (
    <div className="admin-shell-v2 admin-shell-topnav">
      <header className="admin-header">
        <div className="admin-header-inner">
          <Link href="/dashboard" className="admin-brand-v2 admin-brand-top">
            <img
              src="/lane_cart_logo.png"
              alt="Lane Cart"
              className="admin-brand-logo-img"
            />
            <div className="admin-brand-copy">
              <span className="admin-brand-text">Lane Cart</span>
              <span className="admin-brand-sub">Admin</span>
            </div>
          </Link>

          <nav className="admin-topnav" aria-label="Main navigation">
            {navSections.map((section) => {
              const links = sectionLinks(section);
              const hasActive = links.some((link) => link.match(pathname));
              const isOverview = section.id === 'overview';

              if (isOverview) {
                return (
                  <div key={section.id} className="admin-topnav-group">
                    {section.links.map((link) => {
                      const active = link.match(pathname);
                      return (
                        <Link
                          key={link.href}
                          href={link.href}
                          className={`admin-topnav-pill${
                            active ? ' active' : ''
                          }`}
                        >
                          <span className="admin-topnav-pill-icon">
                            {link.icon}
                          </span>
                          {link.label}
                        </Link>
                      );
                    })}
                  </div>
                );
              }

              return (
                <div
                  key={section.id}
                  className={`admin-topnav-item${
                    hasActive ? ' has-active' : ''
                  }`}
                >
                  <span className="admin-topnav-trigger" aria-haspopup="true">
                    {section.label}
                    <span className="admin-topnav-chevron" aria-hidden>
                      <svg
                        viewBox="0 0 24 24"
                        fill="none"
                        stroke="currentColor"
                        strokeWidth="2.2"
                        strokeLinecap="round"
                        strokeLinejoin="round"
                      >
                        <polyline points="6 9 12 15 18 9" />
                      </svg>
                    </span>
                  </span>

                  <div
                    className="admin-topnav-dropdown-wrap"
                    onMouseLeave={() => setOpenSubmenuId(null)}
                  >
                    <div className="admin-topnav-dropdown">
                      <div className="admin-topnav-dropdown-head">
                        {section.label}
                      </div>
                      <NavDropdownLinks
                        links={section.links}
                        pathname={pathname}
                        onNavigate={closeMenus}
                        openSubmenuId={openSubmenuId}
                        onToggleSubmenu={toggleSubmenu}
                      />
                    </div>
                  </div>
                </div>
              );
            })}
          </nav>

          <div className="admin-header-actions">
            <Link
              href={opsPlaybookLink.href}
              className={`admin-ops-edge-link${
                opsPlaybookLink.match(pathname) ? ' active' : ''
              }`}
              title="Ops playbook"
            >
              <span className="admin-ops-edge-icon">{opsPlaybookLink.icon}</span>
              <span className="admin-ops-edge-label">Ops</span>
            </Link>
            <div className="admin-user-pill" title={admin?.email || ''}>
              <span className="admin-user-avatar">{initial}</span>
              <span className="admin-user-pill-name">{admin?.name}</span>
            </div>
            <button
              type="button"
              className="admin-signout-btn"
              onClick={logout}
            >
              Sign out
            </button>
          </div>

          <button
            type="button"
            className="admin-mobile-menu-btn"
            aria-label="Open menu"
            aria-expanded={mobileOpen}
            onClick={(event) => {
              event.stopPropagation();
              setMobileOpen((open) => !open);
            }}
          >
            <span />
            <span />
            <span />
          </button>
        </div>

        {mobileOpen ? (
          <div className="admin-mobile-nav">
            {navSections.map((section) => (
              <div key={section.id} className="admin-mobile-section">
                <div className="admin-mobile-section-label">{section.label}</div>
                <MobileNavLinks
                  links={section.links}
                  pathname={pathname}
                  onNavigate={closeMenus}
                  openSubmenuId={openSubmenuId}
                  onToggleSubmenu={toggleSubmenu}
                />
              </div>
            ))}
            <div className="admin-mobile-section">
              <div className="admin-mobile-section-label">Help</div>
              <NavDropdownLinks
                links={[opsPlaybookLink]}
                pathname={pathname}
                onNavigate={closeMenus}
              />
            </div>
            <button
              type="button"
              className="admin-mobile-signout"
              onClick={logout}
            >
              Sign out
            </button>
          </div>
        ) : null}
      </header>

      <div className="admin-page-bar">
        <div className="admin-page-bar-left">
          {back ? (
            <PremiumBackButton href={back.href} className="admin-topbar-back" />
          ) : null}
          {pathname.startsWith('/monthly-transactions') ? (
            <h1 className="admin-page-title">Monthly transaction</h1>
          ) : (
            <div>
              <p className="admin-page-eyebrow">
                {pathname.startsWith('/ops-playbook')
                  ? 'Help'
                  : navSections.find((s) => s.id === activeSection)?.label ||
                    'Admin'}
              </p>
              <h1 className="admin-page-title">{pageTitle(pathname)}</h1>
            </div>
          )}
        </div>
      </div>

      <main className="admin-main-v2">
        <div className="content-wrap page-content">{children}</div>
      </main>
    </div>
  );
}
