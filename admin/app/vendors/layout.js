'use client';

import AdminShell from '@/components/AdminShell';
import VendorsSubNav from '@/components/VendorsSubNav';

export default function VendorsLayout({ children }) {
  return (
    <AdminShell>
      <VendorsSubNav />
      {children}
    </AdminShell>
  );
}
