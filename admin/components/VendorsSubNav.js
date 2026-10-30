'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';

const LINKS = [
  {
    href: '/vendors/registrations',
    label: 'New registrations',
    desc: 'Approve new shop sign-ups',
  },
  {
    href: '/vendors/manage',
    label: 'Vendor management',
    desc: 'Vendors and shop details',
  },
];

export default function VendorsSubNav() {
  const pathname = usePathname();

  // Keep each page focused — no subnav cards on dedicated pages.
  if (
    pathname.startsWith('/vendors/subscriptions') ||
    pathname.startsWith('/vendors/earnings') ||
    pathname.startsWith('/vendors/manage') ||
    pathname.match(/^\/vendors\/[^/]+$/)
  ) {
    return null;
  }

  return (
    <nav className="vendors-subnav" aria-label="Vendors sections">
      {LINKS.map((link) => {
        const active = pathname === link.href;
        return (
          <Link
            key={link.href}
            href={link.href}
            className={`vendors-subnav-card${active ? ' active' : ''}`}
          >
            <span className="vendors-subnav-label">{link.label}</span>
            <span className="vendors-subnav-desc">{link.desc}</span>
          </Link>
        );
      })}
    </nav>
  );
}
