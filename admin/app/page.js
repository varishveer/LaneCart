'use client';

import { useEffect } from 'react';
import { useRouter } from 'next/navigation';
import LoadingScreen from '@/components/ui/LoadingScreen';
import { getLastAdminPath } from '@/lib/adminNavigation';
import { getToken } from '@/lib/api';

export default function HomePage() {
  const router = useRouter();

  useEffect(() => {
    if (getToken()) {
      router.replace(getLastAdminPath('/dashboard'));
    } else {
      router.replace('/login');
    }
  }, [router]);

  return <LoadingScreen />;
}
