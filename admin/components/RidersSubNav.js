'use client';

import { usePathname } from 'next/navigation';

const RIDER_RESERVED = ['registrations', 'manage', 'password-resets'];

export default function RidersSubNav() {
  const pathname = usePathname();
  const detailMatch = pathname.match(/^\/riders\/([^/]+)$/);
  const isDetail =
    detailMatch && !RIDER_RESERVED.includes(detailMatch[1]);

  // Keep rider pages focused under AdminShell titles only.
  if (
    pathname === '/riders' ||
    pathname.startsWith('/riders/registrations') ||
    pathname.startsWith('/riders/manage') ||
    pathname.startsWith('/riders/password-resets') ||
    isDetail
  ) {
    return null;
  }

  return null;
}
