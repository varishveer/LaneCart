'use client';

import { usePathname } from 'next/navigation';
import BackNav, { getBackConfig } from './BackNav';

export default function PageHeader({
  title,
  subtitle,
  eyebrow,
  backHref,
  backLabel,
  onBack,
  showBack = false,
  actions,
}) {
  const pathname = usePathname();
  const autoBack = getBackConfig(pathname);
  const shouldShowBack = showBack && Boolean(backHref || autoBack);
  const resolvedHref = backHref || autoBack?.href;
  const resolvedLabel = backLabel || autoBack?.label || 'Go back';

  return (
    <header className="page-header-v2">
      {shouldShowBack && resolvedHref ? (
        <BackNav href={resolvedHref} label={resolvedLabel} onClick={onBack} />
      ) : null}

      <div className="page-header-main">
        <div className="page-header-left">
          {eyebrow ? <span className="page-eyebrow">{eyebrow}</span> : null}
          <h1 className="heading-serif heading-serif-xl heading-accent">{title}</h1>
          {subtitle ? <p className="page-subtitle">{subtitle}</p> : null}
        </div>
        {actions ? <div className="page-header-actions">{actions}</div> : null}
      </div>
    </header>
  );
}
