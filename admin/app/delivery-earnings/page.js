'use client';

import { Fragment, useEffect, useMemo, useState } from 'react';
import { createPortal } from 'react-dom';
import AdminShell from '@/components/AdminShell';
import PremiumButton from '@/components/ui/PremiumButton';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import FilterChips from '@/components/ui/FilterChips';
import {
  deliveryApiRequest,
  getDeliveryApiUrl,
} from '@/lib/api';
import { useAdminRefreshTick } from '@/lib/adminAutoRefresh';

const PERIOD_OPTIONS = [
  { value: 'today', label: 'Today' },
  { value: 'week', label: 'This week' },
  { value: 'month', label: 'This month' },
  { value: 'all', label: 'All time' },
];

function inr(value) {
  return `₹${Number(value || 0).toLocaleString('en-IN')}`;
}

function buildUpiPayUrl({ upiId, payeeName }) {
  const pa = String(upiId || '').trim();
  if (!pa) return '';
  const pn = encodeURIComponent(String(payeeName || 'Rider').trim() || 'Rider');
  return `upi://pay?pa=${encodeURIComponent(pa)}&pn=${pn}&cu=INR`;
}

function qrImageUrl(upiPayload) {
  if (!upiPayload) return '';
  return `https://api.qrserver.com/v1/create-qr-code/?size=220x220&data=${encodeURIComponent(
    upiPayload
  )}`;
}

function BankDetailsModal({ rider, onClose }) {
  const upiPayload = useMemo(
    () =>
      buildUpiPayUrl({
        upiId: rider?.upiId,
        payeeName: rider?.accountHolder || rider?.name,
      }),
    [rider]
  );
  const qrSrc = qrImageUrl(upiPayload);

  useEffect(() => {
    if (!rider) return undefined;

    const previousOverflow = document.body.style.overflow;
    document.body.style.overflow = 'hidden';
    const closeOnEscape = (event) => {
      if (event.key === 'Escape') onClose();
    };
    window.addEventListener('keydown', closeOnEscape);

    return () => {
      document.body.style.overflow = previousOverflow;
      window.removeEventListener('keydown', closeOnEscape);
    };
  }, [rider, onClose]);

  if (!rider || typeof document === 'undefined') return null;

  const rows = [
    { label: 'Account holder', value: rider.accountHolder },
    { label: 'Bank name', value: rider.bankName },
    { label: 'Account number', value: rider.accountNumber },
    { label: 'IFSC', value: rider.ifsc },
    { label: 'UPI ID', value: rider.upiId },
    { label: 'Payout mode', value: rider.payoutMode },
  ];

  return createPortal(
    <div
      className="modal-backdrop"
      role="dialog"
      aria-modal="true"
      aria-label={`${rider.name} bank details`}
      onClick={onClose}
      style={{
        position: 'fixed',
        inset: 0,
        zIndex: 9999,
        background: 'rgba(5, 38, 89, 0.45)',
        display: 'grid',
        placeItems: 'center',
        padding: 16,
        width: '100vw',
        height: '100dvh',
        overflow: 'hidden',
      }}
    >
      <div
        className="modal-card"
        onClick={(e) => e.stopPropagation()}
        style={{
          width: 'min(440px, 100%)',
          background: 'var(--lc-white, #fff)',
          borderRadius: 18,
          border: '1px solid color-mix(in srgb, var(--lc-navy, #052659) 12%, white)',
          boxShadow: '0 24px 48px rgba(5, 38, 89, 0.2)',
          padding: 20,
          maxHeight: 'calc(100dvh - 32px)',
          overflow: 'auto',
        }}
      >
        <div
          style={{
            display: 'flex',
            justifyContent: 'space-between',
            alignItems: 'flex-start',
            gap: 12,
            marginBottom: 16,
          }}
        >
          <div>
            <div className="label-caps" style={{ marginBottom: 4 }}>
              Bank & UPI
            </div>
            <h3 style={{ margin: 0, fontSize: 18 }}>{rider.name}</h3>
            <div className="muted" style={{ marginTop: 4 }}>
              {rider.phone}
            </div>
          </div>
          <button
            type="button"
            className="btn btn-ghost btn-compact"
            onClick={onClose}
            aria-label="Close"
          >
            Close
          </button>
        </div>

        <div style={{ display: 'grid', gap: 10, marginBottom: 18 }}>
          {rows.map((row) => (
            <div
              key={row.label}
              style={{
                display: 'grid',
                gridTemplateColumns: '140px 1fr',
                gap: 8,
                fontSize: 13,
              }}
            >
              <span className="muted">{row.label}</span>
              <strong style={{ wordBreak: 'break-all' }}>
                {row.value?.trim() ? row.value : '—'}
              </strong>
            </div>
          ))}
        </div>

        <div
          style={{
            textAlign: 'center',
            padding: 16,
            borderRadius: 14,
            background: 'color-mix(in srgb, var(--lc-cyan, #00c2ff) 8%, white)',
            border: '1px solid color-mix(in srgb, var(--lc-cyan, #00c2ff) 22%, white)',
          }}
        >
          <div className="label-caps" style={{ marginBottom: 10 }}>
            Rider UPI QR
          </div>
          {qrSrc ? (
            <>
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img
                src={qrSrc}
                alt={`UPI QR for ${rider.upiId}`}
                width={220}
                height={220}
                style={{
                  display: 'block',
                  margin: '0 auto 10px',
                  borderRadius: 12,
                  background: '#fff',
                }}
              />
              <div style={{ fontWeight: 700, fontSize: 14 }}>{rider.upiId}</div>
              <div className="muted" style={{ fontSize: 12, marginTop: 4 }}>
                Scan to pay this rider
              </div>
            </>
          ) : (
            <p className="muted" style={{ margin: 0 }}>
              UPI ID not added for this rider yet.
            </p>
          )}
        </div>
      </div>
    </div>,
    document.body
  );
}

export default function DeliveryEarningsPage() {
  const [period, setPeriod] = useState('today');
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [message, setMessage] = useState('');
  const [busyId, setBusyId] = useState('');
  const [forms, setForms] = useState({});
  const [bankRider, setBankRider] = useState(null);
  const [openRiderId, setOpenRiderId] = useState('');
  const refreshTick = useAdminRefreshTick();

  async function load(nextPeriod = period) {
    setLoading(true);
    try {
      const result = await deliveryApiRequest(
        `/api/admin/earnings?period=${encodeURIComponent(nextPeriod)}`
      );
      setData(result.data || null);
      setError('');
    } catch (err) {
      setError(
        `${err.message}. Start Delivery Backend at ${getDeliveryApiUrl()}.`
      );
      setData(null);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    load(period);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [period, refreshTick]);

  function updateForm(riderId, patch) {
    setForms((prev) => ({
      ...prev,
      [riderId]: { ...(prev[riderId] || {}), ...patch },
    }));
  }

  async function recordSettlement(rider, type) {
    const form = forms[rider.riderId] || {};
    const amount = Number(form[type] || 0);
    if (!amount || amount <= 0) {
      setError(`Enter a valid ${type} amount for ${rider.name}`);
      return;
    }
    setBusyId(`${rider.riderId}-${type}`);
    setError('');
    setMessage('');
    try {
      await deliveryApiRequest(`/api/admin/riders/${rider.riderId}/settlements`, {
        method: 'POST',
        body: JSON.stringify({
          type,
          amount,
          note: form.note || '',
        }),
      });
      setMessage(
        type === 'remittance'
          ? `Recorded ₹${amount} remitted by ${rider.name} to Lane Cart`
          : `Recorded ₹${amount} paid by Lane Cart to ${rider.name}`
      );
      updateForm(rider.riderId, { [type]: '', note: '' });
      await load(period);
    } catch (err) {
      setError(err.message);
    } finally {
      setBusyId('');
    }
  }

  const totals = data?.totals || {};
  const riders = data?.riders || [];

  return (
    <AdminShell>
      <div className="rider-collections-page">
        {error ? <div className="alert-inline alert-error">{error}</div> : null}
        {message ? (
          <div className="alert-inline alert-success">{message}</div>
        ) : null}

        <StaggeredEntrance index={0}>
          <div className="rider-collections-toolbar">
            <FilterChips
              options={PERIOD_OPTIONS}
              value={period}
              onChange={setPeriod}
            />
            <span className="rider-collections-count">
              {loading
                ? 'Loading…'
                : `${riders.length} rider${riders.length === 1 ? '' : 's'}`}
            </span>
          </div>
        </StaggeredEntrance>

        <StaggeredEntrance index={1}>
          <div className="rider-summary-grid">
            {[
              ['Orders', loading ? '…' : totals.ordersCount ?? 0],
              ['Cash collected', loading ? '…' : inr(totals.cashCollected)],
              ['UPI collected', loading ? '…' : inr(totals.upiCollected)],
              ['Pending cash', loading ? '…' : inr(totals.pendingDue)],
              ['Paid to riders', loading ? '…' : inr(totals.moneyPaid)],
            ].map(([label, value], index) => (
              <div
                key={label}
                className={`rider-summary-card${index === 0 ? ' is-primary' : ''}`}
              >
                <span>{label}</span>
                <strong>{value}</strong>
              </div>
            ))}
          </div>
        </StaggeredEntrance>

        <StaggeredEntrance index={2}>
          <div className="table-card rider-collections-table-wrap">
            <table className="data-table rider-collections-table">
              <thead>
                <tr>
                  <th>Rider</th>
                  <th>Orders</th>
                  <th>Collection</th>
                  <th>Total</th>
                  <th>Remitted</th>
                  <th>Pending cash</th>
                  <th>Paid rider</th>
                  <th />
                </tr>
              </thead>
              <tbody>
                {loading ? (
                  <tr>
                    <td colSpan={8}>Loading rider collections…</td>
                  </tr>
                ) : !riders.length ? (
                  <tr>
                    <td colSpan={8}>No riders found.</td>
                  </tr>
                ) : (
                  riders.map((rider) => {
                    const form = forms[rider.riderId] || {};
                    const open = openRiderId === rider.riderId;
                    return (
                      <Fragment key={rider.riderId}>
                        <tr>
                          <td>
                            <strong className="rider-name">{rider.name}</strong>
                            <span className="rider-phone">{rider.phone}</span>
                          </td>
                          <td>{rider.ordersCount}</td>
                          <td>
                            <span className="rider-money-line">
                              Cash {inr(rider.cashCollected)}
                            </span>
                            <span className="rider-money-line">
                              UPI {inr(rider.upiCollected)}
                            </span>
                          </td>
                          <td className="rider-money-strong">
                            {inr(rider.moneyCollected)}
                          </td>
                          <td>{inr(rider.moneyRemitted)}</td>
                          <td className="rider-money-strong">
                            {inr(rider.pendingDue)}
                          </td>
                          <td>{inr(rider.moneyPaid)}</td>
                          <td className="rider-manage-cell">
                            <button
                              type="button"
                              className="btn btn-ghost btn-compact"
                              onClick={() =>
                                setOpenRiderId(open ? '' : rider.riderId)
                              }
                            >
                              {open ? 'Close' : 'Manage'}
                            </button>
                          </td>
                        </tr>
                        {open ? (
                          <tr className="rider-action-row">
                            <td colSpan={8}>
                              <div className="rider-action-panel">
                                <PremiumButton
                                  label="Bank details"
                                  compact
                                  showArrow={false}
                                  variant="ghost"
                                  onClick={() => setBankRider(rider)}
                                />
                                <div className="rider-action-group">
                                  <input
                                    className="input"
                                    type="number"
                                    min="1"
                                    placeholder="Cash remitted ₹"
                                    value={form.remittance || ''}
                                    onChange={(e) =>
                                      updateForm(rider.riderId, {
                                        remittance: e.target.value,
                                      })
                                    }
                                  />
                                  <PremiumButton
                                    label={
                                      busyId ===
                                      `${rider.riderId}-remittance`
                                        ? 'Saving…'
                                        : 'Mark remitted'
                                    }
                                    compact
                                    showArrow={false}
                                    disabled={!!busyId}
                                    onClick={() =>
                                      recordSettlement(rider, 'remittance')
                                    }
                                  />
                                </div>
                                <div className="rider-action-group">
                                  <input
                                    className="input"
                                    type="number"
                                    min="1"
                                    placeholder="Rider payout ₹"
                                    value={form.payout || ''}
                                    onChange={(e) =>
                                      updateForm(rider.riderId, {
                                        payout: e.target.value,
                                      })
                                    }
                                  />
                                  <PremiumButton
                                    label={
                                      busyId === `${rider.riderId}-payout`
                                        ? 'Saving…'
                                        : 'Mark paid'
                                    }
                                    compact
                                    showArrow={false}
                                    variant="ghost"
                                    disabled={!!busyId}
                                    onClick={() =>
                                      recordSettlement(rider, 'payout')
                                    }
                                  />
                                </div>
                              </div>
                            </td>
                          </tr>
                        ) : null}
                      </Fragment>
                    );
                  })
                )}
              </tbody>
            </table>
          </div>
        </StaggeredEntrance>
      </div>

      {bankRider ? (
        <BankDetailsModal
          rider={bankRider}
          onClose={() => setBankRider(null)}
        />
      ) : null}
    </AdminShell>
  );
}
