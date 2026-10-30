'use client';

export default function SectionCard({
  title,
  subtitle,
  children,
  actions,
  className = '',
  noPadding = false,
}) {
  return (
    <section className={`lc-section ${className}`.trim()}>
      {(title || actions) && (
        <div className="lc-section-head">
          <div>
            {title ? <h3 className="lc-section-title">{title}</h3> : null}
            {subtitle ? <p className="lc-section-sub">{subtitle}</p> : null}
          </div>
          {actions ? <div className="lc-section-actions">{actions}</div> : null}
        </div>
      )}
      <div className={noPadding ? '' : 'lc-section-body'}>{children}</div>
    </section>
  );
}
