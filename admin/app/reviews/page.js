'use client';

import { Fragment, Suspense, useEffect, useMemo, useState } from 'react';
import { useRouter, useSearchParams } from 'next/navigation';
import AdminShell from '@/components/AdminShell';
import PremiumButton from '@/components/ui/PremiumButton';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import {
  customersApiRequest,
  getCustomersApiUrl,
} from '@/lib/api';
import { useAdminRefreshTick } from '@/lib/adminAutoRefresh';

const STATUS_OPTIONS = [
  { value: 'pending', label: 'Pending Approval' },
  { value: 'approved', label: 'Approved' },
  { value: 'rejected', label: 'Rejected' },
  { value: 'all', label: 'All Reviews' },
];

function formatDateTime(value) {
  if (!value) return '—';
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return '—';
  return date.toLocaleString('en-IN', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
}

function statusBadgeClass(status) {
  if (status === 'approved') return 'badge badge-approved';
  if (status === 'rejected') return 'badge badge-danger';
  return 'badge badge-pending';
}

function renderStars(rating) {
  const stars = [];
  const num = Math.round(Number(rating) || 0);
  for (let i = 1; i <= 5; i++) {
    stars.push(
      <span
        key={i}
        style={{
          color: i <= num ? '#F59E0B' : '#D1D5DB',
          fontSize: '15px',
          lineHeight: '1',
        }}
      >
        ★
      </span>
    );
  }
  return (
    <span style={{ display: 'inline-flex', alignItems: 'center', gap: '2px' }}>
      {stars}
      <span style={{ marginLeft: '4px', fontSize: '13px', fontWeight: '600', color: '#374151' }}>
        {Number(rating).toFixed(1)}
      </span>
    </span>
  );
}

function ReviewsContent() {
  const router = useRouter();
  const searchParams = useSearchParams();
  const [status, setStatus] = useState(searchParams.get('status') || 'pending');
  const [search, setSearch] = useState(searchParams.get('q') || '');
  const [reviews, setReviews] = useState([]);
  const [stats, setStats] = useState(null);
  const [error, setError] = useState('');
  const [message, setMessage] = useState('');
  const [loading, setLoading] = useState(true);
  const [busyId, setBusyId] = useState('');
  const [openId, setOpenId] = useState('');
  const refreshTick = useAdminRefreshTick();

  function syncUrl(next) {
    const params = new URLSearchParams();
    if (next.status && next.status !== 'pending') {
      params.set('status', next.status);
    }
    if (next.search.trim()) params.set('q', next.search.trim());
    const query = params.toString();
    router.replace(query ? `/reviews?${query}` : '/reviews', {
      scroll: false,
    });
  }

  async function load() {
    setLoading(true);
    setError('');
    try {
      const query = status === 'all' ? '?limit=100' : `?status=${status}&limit=100`;
      const result = await customersApiRequest(`/api/admin/reviews${query}`);
      const list = result.data?.reviews || [];
      setReviews(list);
      setStats(result.data?.stats || null);
    } catch (err) {
      setError(
        `${err.message || 'Failed to load reviews'}. Start Customers Backend at ${getCustomersApiUrl()}.`
      );
      setReviews([]);
      setStats(null);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    load();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [status, refreshTick]);

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    if (!q) return reviews;
    return reviews.filter(
      (row) =>
        row.productName?.toLowerCase().includes(q) ||
        row.customerName?.toLowerCase().includes(q) ||
        row.vendorName?.toLowerCase().includes(q) ||
        row.vendorMarket?.toLowerCase().includes(q) ||
        row.comment?.toLowerCase().includes(q)
    );
  }, [reviews, search]);

  const summary = useMemo(
    () => ({
      showing: filtered.length,
      pending: stats?.pending ?? reviews.filter((r) => r.status === 'pending').length,
      approved: stats?.approved ?? reviews.filter((r) => r.status === 'approved').length,
      rejected: stats?.rejected ?? reviews.filter((r) => r.status === 'rejected').length,
      total: stats?.total ?? reviews.length,
    }),
    [filtered, stats, reviews]
  );

  async function updateStatus(reviewId, newStatus) {
    setBusyId(reviewId);
    setError('');
    setMessage('');
    try {
      await customersApiRequest(`/api/admin/reviews/${reviewId}/status`, {
        method: 'PATCH',
        body: JSON.stringify({ status: newStatus }),
      });
      setMessage(`Review ${newStatus === 'approved' ? 'approved' : 'rejected'} successfully.`);
      await load();
    } catch (err) {
      setError(err.message || 'Failed to update review status');
    } finally {
      setBusyId('');
    }
  }

  return (
    <div className="vendor-manage-page">
      {error ? <div className="alert-inline alert-error">{error}</div> : null}
      {message ? <div className="alert-inline alert-success">{message}</div> : null}

      <StaggeredEntrance index={0}>
        <div className="vendor-manage-summary">
          <div className="vendor-manage-summary-card is-primary">
            <span>Pending Approval</span>
            <strong>{loading ? '…' : summary.pending}</strong>
          </div>
          <div className="vendor-manage-summary-card">
            <span>Approved</span>
            <strong>{loading ? '…' : summary.approved}</strong>
          </div>
          <div className="vendor-manage-summary-card">
            <span>Rejected</span>
            <strong>{loading ? '…' : summary.rejected}</strong>
          </div>
          <div className="vendor-manage-summary-card">
            <span>Total Reviews</span>
            <strong>{loading ? '…' : summary.total}</strong>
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
              placeholder="Product, customer, vendor, market, comment…"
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
              : `${summary.showing} review${summary.showing === 1 ? '' : 's'}`}
          </div>
          <PremiumButton
            label={loading ? 'Refreshing…' : 'Refresh'}
            variant="ghost"
            showArrow={false}
            compact
            disabled={loading}
            onClick={load}
          />
        </div>
      </StaggeredEntrance>

      <StaggeredEntrance index={2}>
        <div className="table-card vendor-manage-table-wrap">
          <table className="data-table vendor-manage-table">
            <thead>
              <tr>
                <th>Product</th>
                <th>Rating</th>
                <th>Review</th>
                <th>Customer</th>
                <th>Vendor & Market</th>
                <th>Status</th>
                <th>Date</th>
                <th>Actions</th>
              </tr>
            </thead>
            <tbody>
              {loading ? (
                <tr>
                  <td colSpan={8}>Loading customer reviews…</td>
                </tr>
              ) : filtered.length === 0 ? (
                <tr>
                  <td colSpan={8}>No product reviews found in this filter.</td>
                </tr>
              ) : (
                filtered.map((row) => {
                  const isBusy = busyId === row.id;
                  const open = openId === row.id;
                  return (
                    <Fragment key={row.id}>
                      <tr>
                        <td>
                          <strong className="vendor-manage-name">
                            {row.productName || '—'}
                          </strong>
                        </td>
                        <td>{renderStars(row.rating)}</td>
                        <td style={{ maxWidth: '240px' }}>
                          <span className="vendor-manage-sub" style={{ color: '#1F2937', fontWeight: '500' }}>
                            {row.comment ? `"${row.comment}"` : 'No comment provided'}
                          </span>
                        </td>
                        <td>
                          <strong className="vendor-manage-name">
                            {row.customerName || 'Customer'}
                          </strong>
                        </td>
                        <td>
                          <strong className="vendor-manage-name">
                            {row.vendorName || '—'}
                          </strong>
                          <span className="vendor-manage-sub">
                            📍 {row.vendorMarket || 'Market'}
                          </span>
                        </td>
                        <td>
                          <span className={statusBadgeClass(row.status)}>
                            {row.status === 'pending'
                              ? 'Pending Approval'
                              : row.status === 'approved'
                              ? 'Approved'
                              : 'Rejected'}
                          </span>
                        </td>
                        <td style={{ whiteSpace: 'nowrap', fontSize: '13px' }}>
                          {formatDateTime(row.createdAt)}
                        </td>
                        <td className="vendor-manage-actions">
                          {row.status !== 'approved' ? (
                            <button
                              type="button"
                              className="btn btn-primary btn-compact"
                              style={{ backgroundColor: '#10B981', borderColor: '#10B981', color: '#fff' }}
                              disabled={isBusy}
                              onClick={() => updateStatus(row.id, 'approved')}
                            >
                              Approve
                            </button>
                          ) : null}
                          {row.status !== 'rejected' ? (
                            <button
                              type="button"
                              className="btn btn-ghost btn-compact"
                              style={{ color: '#EF4444' }}
                              disabled={isBusy}
                              onClick={() => updateStatus(row.id, 'rejected')}
                            >
                              Reject
                            </button>
                          ) : null}
                        </td>
                      </tr>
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

export default function ReviewsPage() {
  return (
    <AdminShell>
      <Suspense fallback={null}>
        <ReviewsContent />
      </Suspense>
    </AdminShell>
  );
}
