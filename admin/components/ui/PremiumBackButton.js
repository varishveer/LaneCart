'use client';

import { useState } from 'react';
import { useRouter } from 'next/navigation';

export default function PremiumBackButton({ onClick, href, className = '' }) {
  const router = useRouter();
  const [scale, setScale] = useState(1);

  async function handleClick() {
    setScale(0.9);
    await new Promise((r) => setTimeout(r, 90));
    setScale(1);

    if (onClick) {
      onClick();
    } else if (href) {
      router.push(href);
    } else {
      router.back();
    }
  }

  return (
    <button
      type="button"
      className={`back-btn ${className}`.trim()}
      onClick={handleClick}
      aria-label="Go back"
      style={{ transform: `scale(${scale})` }}
    >
      <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2.4" strokeLinecap="round" strokeLinejoin="round">
        <path d="M19 12H5M12 19l-7-7 7-7" />
      </svg>
    </button>
  );
}
