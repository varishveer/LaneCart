'use client';

export default function StaggeredEntrance({ children, index = 0, className = '' }) {
  const delay = index * 0.07;
  return (
    <div
      className={`stagger-item ${className}`.trim()}
      style={{ animationDelay: `${delay}s` }}
    >
      {children}
    </div>
  );
}
