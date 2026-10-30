'use client';

import { useEffect, useState } from 'react';

export const ADMIN_AUTO_REFRESH_EVENT = 'lane-cart-admin-auto-refresh';
export const ADMIN_AUTO_REFRESH_MS = 30000;

export function dispatchAdminAutoRefresh() {
  if (typeof window === 'undefined') return;
  window.dispatchEvent(new CustomEvent(ADMIN_AUTO_REFRESH_EVENT));
}

/** Re-run data loaders when AdminShell fires the global auto-refresh tick. */
export function useAdminRefreshTick() {
  const [tick, setTick] = useState(0);

  useEffect(() => {
    const handler = () => setTick((value) => value + 1);
    window.addEventListener(ADMIN_AUTO_REFRESH_EVENT, handler);
    return () => window.removeEventListener(ADMIN_AUTO_REFRESH_EVENT, handler);
  }, []);

  return tick;
}
