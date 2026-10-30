'use client';

import { Fragment, useEffect, useState } from 'react';
import PremiumButton from '@/components/ui/PremiumButton';
import SectionCard from '@/components/ui/SectionCard';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import FilterChips from '@/components/ui/FilterChips';
import { statusBadgeClass } from '@/lib/vendorConstants';
import {
  deliveryApiRequest,
  getDeliveryApiUrl,
  resolveMediaUrl,
  resolveDeliveryMediaUrl,
} from '@/lib/api';
import { useAdminRefreshTick } from '@/lib/adminAutoRefresh';

const STATUS_OPTIONS = [
  { value: 'pending', label: 'Pending' },
  { value: 'rejected', label: 'Rejected' },
  { value: 'all', label: 'All' },
];

function MediaThumb({ url, label }) {
  const src = resolveDeliveryMediaUrl(url) || resolveMediaUrl(url);
  if (!src) {
    return (
      <div
        className="muted"
        style={{
          width: 56,
          height: 56,
          borderRadius: 10,
          background: 'var(--surface-muted, #f3f4f6)',
          display: 'grid',
          placeItems: 'center',
          fontSize: 10,
          textAlign: 'center',
          padding: 4,
        }}
      >
        No {label}
      </div>
    );
  }

  return (
    <a href={src} target="_blank" rel="noreferrer" title={`Open ${label}`}>
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img
        src={src}
        alt={label}
        style={{
          width: 56,
          height: 56,
          objectFit: 'cover',
          borderRadius: 10,
          border: '1px solid rgba(0,0,0,0.08)',
          display: 'block',
        }}
      />
    </a>
  );
}

export default function RiderRegistrationsPage() {
  const [status, setStatus] = useState('pending');
  const [riders, setRiders] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [actionId, setActionId] = useState('');
  const [rejectReasons, setRejectReasons] = useState({});
  const [expandedId, setExpandedId] = useState('');
  const [message, setMessage] = useState('');
  const refreshTick = useAdminRefreshTick();

  async function loadRiders(nextStatus = status) {
    setLoading(true);
    setError('');
    try {
      const query =
        nextStatus === 'all' ? '?status=all' : `?status=${nextStatus}`;
      const result = await deliveryApiRequest(`/api/admin/riders${query}`);
      let rows = result.data?.riders || [];
      if (nextStatus === 'pending' || nextStatus === 'rejected') {
        rows = rows.filter((rider) => rider.status === nextStatus);
      } else {
        rows = rows.filter(
          (rider) => rider.status === 'pending' || rider.status === 'rejected'
        );
      }
      setRiders(rows);
    } catch (err) {
      setError(
        `${err.message}. Start Delivery Backend at ${getDeliveryApiUrl()}.`
      );
      setRiders([]);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadRiders(status);
  }, [status, refreshTick]);

  async function approve(rider) {
    const id = rider.id || rider._id;
    const ok = window.confirm(
      `Approve "${rider.fullName}"?\n\nPhone: ${rider.phone || '—'}\nVehicle: ${rider.vehicleType || 'Bike'} ${rider.vehicleNumber || ''}`.trim()
    );
    if (!ok) return;

    setActionId(id);
    setError('');
    setMessage('');
    try {
      await deliveryApiRequest(`/api/admin/riders/${id}/approve`, {
        method: 'POST',
      });
      setMessage('Rider approved.');
      setExpandedId('');
      await loadRiders(status);
    } catch (err) {
      setError(err.message);
    } finally {
      setActionId('');
    }
  }

  async function reject(id, fullName) {
    const ok = window.confirm(
      `Reject "${fullName || 'this rider'}"?\n\nThey can register again after rejection.`
    );
    if (!ok) return;

    setActionId(id);
    setError('');
    setMessage('');
    try {
      await deliveryApiRequest(`/api/admin/riders/${id}/reject`, {
        method: 'POST',
        body: JSON.stringify({
          rejectionReason:
            rejectReasons[id] || 'Registration rejected by admin',
        }),
      });
      setMessage('Rider rejected.');
      setRejectReasons((prev) => ({ ...prev, [id]: '' }));
      setExpandedId('');
      await loadRiders(status);
    } catch (err) {
      setError(err.message);
    } finally {
      setActionId('');
    }
  }

  return (
    <div className="vendor-registration-page">
      <div className="vendor-registration-toolbar">
        <div className="vendor-registration-filter">
          <span className="vendor-registration-label">Application status</span>
          <FilterChips options={STATUS_OPTIONS} value={status} onChange={setStatus} />
        </div>
        <span className="vendor-registration-count">
          <strong>{loading ? '…' : riders.length}</strong>
          {riders.length === 1 ? ' registration' : ' registrations'}
        </span>
        <PremiumButton
          label={loading ? 'Refreshing...' : 'Refresh'}
          variant="ghost"
          showArrow={false}
          onClick={() => loadRiders(status)}
          disabled={loading}
          compact
        />
      </div>

      {message ? (
        <div className="banner banner-success">
          <div style={{ flex: 1 }}>
            <strong>{message}</strong>
          </div>
          <PremiumButton
            label="Dismiss"
            variant="ghost"
            showArrow={false}
            onClick={() => setMessage('')}
            compact
          />
        </div>
      ) : null}

      {error ? <div className="alert-inline alert-error">{error}</div> : null}

      <StaggeredEntrance index={0}>
        <SectionCard
          title="Registration queue"
          subtitle={`Showing ${status === 'all' ? 'all' : status} applications`}
          noPadding
        >
          <div className="table-wrap">
            {loading ? (
              <div className="loading-inline">
                <span className="btn-spinner" />
                Loading registrations...
              </div>
            ) : riders.length === 0 ? (
              <div className="empty-state">
                <p>No registrations in this queue.</p>
              </div>
            ) : (
              <table className="table vendor-registration-table">
                <thead>
                  <tr>
                    <th>Rider</th>
                    <th>Photos</th>
                    <th>Phone</th>
                    <th>City</th>
                    <th>Vehicle</th>
                    <th>Status</th>
                    <th>Actions</th>
                  </tr>
                </thead>
                <tbody>
                  {riders.map((rider) => {
                    const id = rider.id || rider._id;
                    return (
                      <Fragment key={id}>
                        <tr>
                          <td>
                            <div className="shop-cell">
                              <div className="shop-avatar">
                                {rider.fullName?.charAt(0)?.toUpperCase() || '?'}
                              </div>
                              <div>
                                <button
                                  type="button"
                                  onClick={() =>
                                    setExpandedId(expandedId === id ? '' : id)
                                  }
                                  style={{
                                    fontWeight: 700,
                                    background: 'none',
                                    border: 0,
                                    padding: 0,
                                    cursor: 'pointer',
                                    color: 'inherit',
                                    textAlign: 'left',
                                  }}
                                >
                                  {rider.fullName}
                                </button>
                                <div className="muted" style={{ fontSize: 12 }}>
                                  {rider.email || '—'}
                                </div>
                              </div>
                            </div>
                          </td>
                          <td>
                            <MediaThumb url={rider.upiQrImageUrl} label="QR" />
                          </td>
                          <td>{rider.phone}</td>
                          <td>{rider.city || '—'}</td>
                          <td>
                            <div style={{ fontWeight: 700, fontSize: 12 }}>
                              {rider.vehicleType || 'Bike'}
                            </div>
                            <div className="muted" style={{ fontSize: 12 }}>
                              {rider.vehicleNumber || '—'}
                            </div>
                          </td>
                          <td>
                            <span className={statusBadgeClass(rider.status)}>
                              {rider.status}
                            </span>
                          </td>
                          <td>
                            {rider.status === 'pending' ? (
                              <div className="vendor-registration-actions">
                                <PremiumButton
                                  label={
                                    actionId === id ? 'Working...' : 'Approve'
                                  }
                                  loading={actionId === id}
                                  disabled={actionId === id}
                                  onClick={() => approve(rider)}
                                  compact
                                  block
                                />
                                <input
                                  className="input"
                                  placeholder="Reject reason (optional)"
                                  value={rejectReasons[id] || ''}
                                  onChange={(e) =>
                                    setRejectReasons((prev) => ({
                                      ...prev,
                                      [id]: e.target.value,
                                    }))
                                  }
                                />
                                <PremiumButton
                                  label="Reject"
                                  variant="danger"
                                  showArrow={false}
                                  disabled={actionId === id}
                                  onClick={() => reject(id, rider.fullName)}
                                  compact
                                  block
                                />
                              </div>
                            ) : (
                              <div className="vendor-registration-actions">
                                <span className="muted" style={{ fontSize: 12 }}>
                                  {rider.rejectionReason || 'Reviewed'}
                                </span>
                              </div>
                            )}
                          </td>
                        </tr>
                        {expandedId === id ? (
                          <tr>
                            <td colSpan={7}>
                              <div
                                style={{
                                  display: 'grid',
                                  gap: 6,
                                  fontSize: 13,
                                  padding: '8px 4px 12px',
                                }}
                              >
                                <div>
                                  <strong>KYC:</strong> Aadhaar{' '}
                                  {rider.aadhaar || '—'} · PAN {rider.pan || '—'}
                                </div>
                                <div>
                                  <strong>Vehicle:</strong>{' '}
                                  {rider.vehicleModel || '—'} /{' '}
                                  {rider.vehicleColor || '—'} · Licence{' '}
                                  {rider.licence || '—'}
                                </div>
                                <div>
                                  <strong>Bank:</strong>{' '}
                                  {rider.accountHolder || '—'} ·{' '}
                                  {rider.bankName || '—'} · A/C{' '}
                                  {rider.accountNumber || '—'} · IFSC{' '}
                                  {rider.ifsc || '—'} · UPI {rider.upiId || '—'}{' '}
                                  · {rider.payoutMode || '—'}
                                </div>
                              </div>
                            </td>
                          </tr>
                        ) : null}
                      </Fragment>
                    );
                  })}
                </tbody>
              </table>
            )}
          </div>
        </SectionCard>
      </StaggeredEntrance>
    </div>
  );
}
