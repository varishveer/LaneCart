'use client';

import AdminShell from '@/components/AdminShell';
import RidersSubNav from '@/components/RidersSubNav';

export default function RidersLayout({ children }) {
  return (
    <AdminShell>
      <RidersSubNav />
      {children}
    </AdminShell>
  );
}
