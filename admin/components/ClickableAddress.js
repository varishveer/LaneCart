'use client';

import React from 'react';

function MapPinIcon({ size = 13, className = '' }) {
  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 24 24"
      fill="none"
      stroke="currentColor"
      strokeWidth="2"
      strokeLinecap="round"
      strokeLinejoin="round"
      className={className}
      aria-hidden="true"
    >
      <path d="M21 10c0 7-9 13-9 13s-9-6-9-13a9 9 0 0 1 18 0z" />
      <circle cx="12" cy="10" r="3" />
    </svg>
  );
}

/**
 * ClickableAddress
 *
 * Displays a delivery address as natural text that opens Google Maps on click.
 *
 * @param {Object} props
 * @param {string} props.address - Customer street delivery address.
 * @param {string} [props.className] - Extra class name for styling.
 * @param {boolean} [props.showIcon=true] - Whether to render map pin icon.
 */
export default function ClickableAddress({ address, className = '', showIcon = true }) {
  const text = (address || '').trim();
  if (!text || text === '—') {
    return <span className={className}>—</span>;
  }

  // Append Lucknow context if omitted so Maps disambiguates accurately
  const query = /lucknow/i.test(text) ? text : `${text}, Lucknow`;
  const mapsUrl = `https://www.google.com/maps/search/?api=1&query=${encodeURIComponent(query)}`;

  return (
    <a
      href={mapsUrl}
      target="_blank"
      rel="noopener noreferrer"
      className={`clickable-address-link ${className}`}
      title="Open location in Google Maps"
      onClick={(e) => {
        // Prevent parent table row or accordion toggle
        e.stopPropagation();
      }}
    >
      {showIcon && <MapPinIcon size={13} className="clickable-address-icon" />}
      <span className="clickable-address-text">{text}</span>
    </a>
  );
}
