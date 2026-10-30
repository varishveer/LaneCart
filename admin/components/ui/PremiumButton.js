'use client';

export default function PremiumButton({
  label,
  type = 'button',
  onClick,
  disabled = false,
  loading = false,
  showArrow = true,
  variant = 'primary',
  compact = false,
  block = false,
  className = '',
  style,
  href,
  children,
  ...props
}) {
  const classes = [
    'btn',
    variant === 'danger' ? 'btn-danger' : variant === 'ghost' ? 'btn-ghost' : 'btn-primary',
    compact ? 'btn-compact' : '',
    block ? 'btn-block' : '',
    className,
  ]
    .filter(Boolean)
    .join(' ');

  const content = loading ? (
    <span className="btn-spinner" aria-hidden />
  ) : (
    <>
      {children || label}
      {showArrow && variant === 'primary' && !children ? (
        <span className="btn-arrow" aria-hidden>
          →
        </span>
      ) : null}
    </>
  );

  if (href) {
    return (
      <a href={href} className={classes} {...props}>
        {content}
      </a>
    );
  }

  return (
    <button
      type={type}
      className={classes}
      style={style}
      onClick={onClick}
      disabled={disabled || loading}
      {...props}
    >
      {content}
    </button>
  );
}
