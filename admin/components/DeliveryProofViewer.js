'use client';

import { useEffect, useMemo, useState } from 'react';
import { resolveDeliveryMediaUrl } from '@/lib/api';

function formatDateTime(value) {
  if (!value) return '';
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return '';
  return date.toLocaleString('en-IN', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
}

function mapsUrl(lat, lng) {
  if (lat == null || lng == null) return '';
  return `https://www.google.com/maps?q=${Number(lat)},${Number(lng)}`;
}

/**
 * Read-only delivery / payment proof viewer (thumbnails + lightbox).
 * No reject / retake actions.
 */
export default function DeliveryProofViewer({ order, compact = false }) {
  const slides = useMemo(() => {
    const list = [];
    const deliveryUrl = resolveDeliveryMediaUrl(order?.deliveryProof?.imageUrl);
    if (deliveryUrl) {
      const lat = order.deliveryProof?.latitude;
      const lng = order.deliveryProof?.longitude;
      list.push({
        id: 'delivery',
        title: 'Delivery proof',
        url: deliveryUrl,
        meta: [
          formatDateTime(order.deliveryProof?.capturedAt),
          lat != null && lng != null
            ? `${Number(lat).toFixed(5)}, ${Number(lng).toFixed(5)}`
            : '',
        ]
          .filter(Boolean)
          .join(' · '),
        mapsHref: mapsUrl(lat, lng),
      });
    }

    const payUrl = resolveDeliveryMediaUrl(order?.doorPayment?.proofImageUrl);
    if (payUrl) {
      list.push({
        id: 'payment',
        title:
          order?.doorPayment?.method === 'online'
            ? 'Online payment proof'
            : 'Payment proof',
        url: payUrl,
        meta: [
          order?.doorPayment?.method
            ? String(order.doorPayment.method).toUpperCase()
            : '',
          formatDateTime(order?.doorPayment?.collectedAt),
        ]
          .filter(Boolean)
          .join(' · '),
        mapsHref: '',
      });
    }

    return list;
  }, [order]);

  const [openIndex, setOpenIndex] = useState(-1);
  const open = openIndex >= 0 && openIndex < slides.length;
  const current = open ? slides[openIndex] : null;

  useEffect(() => {
    if (!open) return undefined;
    function onKey(event) {
      if (event.key === 'Escape') setOpenIndex(-1);
      if (event.key === 'ArrowRight' && slides.length > 1) {
        setOpenIndex((prev) => (prev + 1) % slides.length);
      }
      if (event.key === 'ArrowLeft' && slides.length > 1) {
        setOpenIndex((prev) => (prev - 1 + slides.length) % slides.length);
      }
    }
    window.addEventListener('keydown', onKey);
    const prevOverflow = document.body.style.overflow;
    document.body.style.overflow = 'hidden';
    return () => {
      window.removeEventListener('keydown', onKey);
      document.body.style.overflow = prevOverflow;
    };
  }, [open, slides.length]);

  if (!slides.length) {
    return (
      <p className="muted" style={{ margin: 0, fontSize: 13 }}>
        No delivery or payment proof uploaded yet.
      </p>
    );
  }

  return (
    <div className={`delivery-proof-viewer${compact ? ' is-compact' : ''}`}>
      <div className="delivery-proof-grid">
        {slides.map((slide, index) => (
          <button
            key={slide.id}
            type="button"
            className="delivery-proof-card"
            onClick={() => setOpenIndex(index)}
          >
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src={slide.url} alt={slide.title} />
            <span className="delivery-proof-card-meta">
              <strong>{slide.title}</strong>
              {slide.meta ? <span>{slide.meta}</span> : null}
              <span className="delivery-proof-card-hint">Open full view</span>
            </span>
          </button>
        ))}
      </div>

      {open && current ? (
        <div
          className="delivery-proof-lightbox"
          role="dialog"
          aria-modal="true"
          aria-label={current.title}
          onClick={() => setOpenIndex(-1)}
        >
          <div
            className="delivery-proof-lightbox-panel"
            onClick={(event) => event.stopPropagation()}
          >
            <div className="delivery-proof-lightbox-head">
              <div>
                <strong>{current.title}</strong>
                {current.meta ? (
                  <span className="delivery-proof-lightbox-sub">
                    {current.meta}
                  </span>
                ) : null}
              </div>
              <div className="delivery-proof-lightbox-actions">
                {current.mapsHref ? (
                  <a
                    href={current.mapsHref}
                    target="_blank"
                    rel="noreferrer"
                    className="btn btn-ghost btn-compact"
                  >
                    Open map
                  </a>
                ) : null}
                <a
                  href={current.url}
                  target="_blank"
                  rel="noreferrer"
                  className="btn btn-ghost btn-compact"
                >
                  Open image
                </a>
                <button
                  type="button"
                  className="btn btn-ghost btn-compact"
                  onClick={() => setOpenIndex(-1)}
                >
                  Close
                </button>
              </div>
            </div>

            <div className="delivery-proof-lightbox-body">
              {slides.length > 1 ? (
                <button
                  type="button"
                  className="delivery-proof-nav is-prev"
                  aria-label="Previous proof"
                  onClick={() =>
                    setOpenIndex(
                      (prev) => (prev - 1 + slides.length) % slides.length
                    )
                  }
                >
                  ‹
                </button>
              ) : null}
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img src={current.url} alt={current.title} />
              {slides.length > 1 ? (
                <button
                  type="button"
                  className="delivery-proof-nav is-next"
                  aria-label="Next proof"
                  onClick={() =>
                    setOpenIndex((prev) => (prev + 1) % slides.length)
                  }
                >
                  ›
                </button>
              ) : null}
            </div>

            {slides.length > 1 ? (
              <div className="delivery-proof-lightbox-dots">
                {slides.map((slide, index) => (
                  <button
                    key={slide.id}
                    type="button"
                    className={`delivery-proof-dot${
                      index === openIndex ? ' is-active' : ''
                    }`}
                    aria-label={slide.title}
                    onClick={() => setOpenIndex(index)}
                  />
                ))}
              </div>
            ) : null}
          </div>
        </div>
      ) : null}
    </div>
  );
}
