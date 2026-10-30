'use client';

import Link from 'next/link';
import PremiumBackButton from './PremiumBackButton';

export default function BackNav({ href, label, onClick }) {
  return (
    <div className="back-nav">
      <PremiumBackButton href={href} onClick={onClick} />
      {href ? (
        <Link href={href} className="back-nav-link">
          {label}
        </Link>
      ) : (
        <button type="button" className="back-nav-link" onClick={onClick}>
          {label}
        </button>
      )}
    </div>
  );
}

export { getBackConfig, shouldShowBack } from '@/lib/backNavigation';
