'use client';

import Link from 'next/link';
import { Fragment, Suspense, useEffect, useMemo, useState } from 'react';
import { useRouter, useSearchParams } from 'next/navigation';
import PremiumButton from '@/components/ui/PremiumButton';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import { statusBadgeClass } from '@/lib/vendorConstants';
import {
  deliveryApiRequest,
  getDeliveryApiUrl,
} from '@/lib/api';
import { useAdminRefreshTick } from '@/lib/adminAutoRefresh';

const STATUS_OPTIONS = [
  { value: 'all', label: 'All managed' },
  { value: 'active', label: 'Active' },
  { value: 'suspended', label: 'Suspended' },
  { value: 'pending', label: 'Pending' },
  { value: 'rejected', label: 'Rejected' },
];

function formatDate(value) {
  if (!value) return '—';
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return '—';
  return date.toLocaleDateString('en-IN', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
  });
}

function RiderManageContent() {
  const router = useRouter();
  const searchParams = useSearchParams();
  const [status, setStatus] = useState(searchParams.get('status') || 'all');
  const [search, setSearch] = useState(searchParams.get('q') || '');
  const [riders, setRiders] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [openId, setOpenId] = useState('');
  const refreshTick = useAdminRefreshTick();

  function syncUrl(next) {
    const params = new URLSearchParams();
    if (next.status && next.status !== 'all') params.set('status', next.status);
    if (next.search.trim()) params.set('q', next.search.trim());
    const query = params.toString();
    router.replace(query ? `/riders/manage?${query}` : '/riders/manage', {
      scroll: false,
    });
  }

  async function loadRiders() {
    setLoading(true);
    setError('');
    try {
      const query = status === 'all' ? '?status=all' : `?status=${status}`;
      const result = await deliveryApiRequest(`/api/admin/riders${query}`);
      setRiders(result.data?.riders || []);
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
    loadRiders();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [status, refreshTick]);

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    if (!q) return riders;
    return riders.filter((rider) => {
      return (
        rider.fullName?.toLowerCase().includes(q) ||
        rider.phone?.includes(q) ||
        rider.email?.toLowerCase().includes(q) ||
        rider.city?.toLowerCase().includes(q) ||
        rider.vehicleNumber?.toLowerCase().includes(q)
      );
    });
  }, [riders, search]);

  const summary = useMemo(() => {
    return {
      total: filtered.length,
      active: filtered.filter((r) => r.status === 'active').length,
      online: filtered.filter((r) => r.status === 'active' && r.isOnline).length,
      suspended: filtered.filter((r) => r.status === 'suspended').length,
    };
  }, [filtered]);

  return (
    <div className="vendor-manage-page">
      {error ? <div className="alert-inline alert-error">{error}</div> : null}

      <StaggeredEntrance index={0}>
        <div className="vendor-manage-summary">
          <div className="vendor-manage-summary-card is-primary">
            <span>Riders</span>
            <strong>{loading ? '…' : summary.total}</strong>
          </div>
          <div className="vendor-manage-summary-card">
            <span>Active</span>
            <strong>{loading ? '…' : summary.active}</strong>
          </div>
          <div className="vendor-manage-summary-card">
            <span>Online</span>
            <strong>{loading ? '…' : summary.online}</strong>
          </div>
          <div className="vendor-manage-summary-card">
            <span>Suspended</span>
            <strong>{loading ? '…' : summary.suspended}</strong>
          </div>
        </div>
      </StaggeredEntrance>

      <StaggeredEntrance index={1}>
        <div className="vendor-manage-toolbar">
          <label>
            <span>Status</span>
            <select
              value={status}
              onChange={(e) => {
                const next = e.target.value;
                setStatus(next);
                syncUrl({ status: next, search });
              }}
            >
              {STATUS_OPTIONS.map((opt) => (
                <option key={opt.value} value={opt.value}>
                  {opt.label}
                </option>
              ))}
            </select>
          </label>
          <label className="vendor-manage-search">
            <span>Search</span>
            <input
              type="search"
              placeholder="Name, phone, city, vehicle…"
              value={search}
              onChange={(e) => {
                setSearch(e.target.value);
                syncUrl({ status, search: e.target.value });
              }}
            />
          </label>
          <div className="vendor-manage-count">
            {loading
              ? 'Loading…'
              : `${summary.total} rider${summary.total === 1 ? '' : 's'}`}
          </div>
          <PremiumButton
            label={loading ? 'Refreshing...' : 'Refresh'}
            variant="ghost"
            showArrow={false}
            compact
            disabled={loading}
            onClick={loadRiders}
          />
        </div>
      </StaggeredEntrance>

      <StaggeredEntrance index={2}>
        <div className="table-card vendor-manage-table-wrap">
          <table className="data-table vendor-manage-table">
            <thead>
              <tr>
                <th>Rider</th>
                <th>Phone</th>
                <th>City</th>
                <th>Vehicle</th>
                <th>Online</th>
                <th>Status</th>
                <th />
              </tr>
            </thead>
            <tbody>
              {loading ? (
                <tr>
                  <td colSpan={7}>Loading riders…</td>
                </tr>
              ) : filtered.length === 0 ? (
                <tr>
                  <td colSpan={7}>No riders match these filters.</td>
                </tr>
              ) : (
                filtered.map((rider) => {
                  const id = rider.id || rider._id;
                  const open = openId === id;
                  return (
                    <Fragment key={id}>
                      <tr>
                        <td>
                          <strong className="vendor-manage-name">
                            {rider.fullName}
                          </strong>
                          <span className="vendor-manage-sub">
                            {rider.email || '—'}
                          </span>
                        </td>
                        <td>
                          <span className="vendor-manage-name">
                            {rider.phone || '—'}
                          </span>
                        </td>
                        <td>{rider.city || '—'}</td>
                        <td>
                          <span className="vendor-manage-name">
                            {rider.vehicleType || 'Bike'}
                          </span>
                          <span className="vendor-manage-sub">
                            {rider.vehicleNumber || '—'}
                          </span>
                        </td>
                        <td>
                          {rider.status === 'active' ? (
                            <span
                              className={statusBadgeClass(
                                rider.isOnline ? 'active' : 'pending'
                              )}
                            >
                              {rider.isOnline ? 'Online' : 'Offline'}
                            </span>
                          ) : (
                            <span className="muted">—</span>
                          )}
                        </td>
                        <td>
                          <span className={statusBadgeClass(rider.status)}>
                            {rider.status}
                          </span>
                        </td>
                        <td className="vendor-manage-actions">
                          <button
                            type="button"
                            className="btn btn-ghost btn-compact"
                            onClick={() => setOpenId(open ? '' : id)}
                          >
                            {open ? 'Hide' : 'Details'}
                          </button>
                          <Link
                            href={`/riders/${id}`}
                            className="btn btn-primary btn-compact"
                          >
                            Open
                          </Link>
                        </td>
                      </tr>
                      {open ? (
                        <tr className="vendor-manage-detail-row">
                          <td colSpan={7}>
                            <div className="vendor-manage-detail">
                              <div>
                                <strong>Rider</strong>
                                <p>{rider.fullName || '—'}</p>
                              </div>
                              <div>
                                <strong>Phone / email</strong>
                                <p>
                                  {rider.phone || '—'}
                                  {rider.email ? ` · ${rider.email}` : ''}
                                </p>
                              </div>
                              <div>
                                <strong>City</strong>
                                <p>{rider.city || '—'}</p>
                              </div>
                              <div>
                                <strong>Joined</strong>
                                <p>{formatDate(rider.createdAt)}</p>
                              </div>
                              <div>
                                <strong>KYC</strong>
                                <p>
                                  Aadhaar {rider.aadhaar || '—'} · PAN{' '}
                                  {rider.pan || '—'}
                                </p>
                              </div>
                              <div>
                                <strong>Vehicle</strong>
                                <p>
                                  {rider.vehicleType || 'Bike'} ·{' '}
                                  {rider.vehicleNumber || '—'}
                                </p>
                              </div>
                              <div>
                                <strong>Last online</strong>
                                <p>
                                  {rider.lastOnlineAt
                                    ? formatDate(rider.lastOnlineAt)
                                    : '—'}
                                </p>
                              </div>
                              <div>
                                <strong>Note</strong>
                                <p>{rider.rejectionReason || '—'}</p>
                              </div>
                              <div className="vendor-manage-detail-wide">
                                <Link
                                  href={`/riders/${id}`}
                                  className="lc-panel-link"
                                >
                                  Open full rider page
                                </Link>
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
  );
}

export default function AllRidersPage() {
  return (
    <Suspense fallback={null}>
      <RiderManageContent />
    </Suspense>
  );
}
