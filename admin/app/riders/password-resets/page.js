'use client';

import { Fragment, Suspense, useEffect, useMemo, useState } from 'react';
import Link from 'next/link';
import { useRouter, useSearchParams } from 'next/navigation';
import AdminShell from '@/components/AdminShell';
import PremiumButton from '@/components/ui/PremiumButton';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import {
  deliveryApiRequest,
  getDeliveryApiUrl,
} from '@/lib/api';
import { useAdminRefreshTick } from '@/lib/adminAutoRefresh';

const STATUS_OPTIONS = [
  { value: 'pending', label: 'Pending' },
  { value: 'completed', label: 'Completed' },
  { value: 'rejected', label: 'Rejected' },
  { value: 'all', label: 'All' },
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

function resetBadgeClass(status) {
  if (status === 'completed') return 'badge badge-approved';
  if (status === 'rejected') return 'badge badge-rejected';
  return 'badge badge-pending';
}

function RiderPasswordResetsContent() {
  const router = useRouter();
  const searchParams = useSearchParams();
  const [status, setStatus] = useState(searchParams.get('status') || 'pending');
  const [search, setSearch] = useState(searchParams.get('q') || '');
  const [requests, setRequests] = useState([]);
  const [error, setError] = useState('');
  const [message, setMessage] = useState('');
  const [loading, setLoading] = useState(true);
  const [busyId, setBusyId] = useState('');
  const [openId, setOpenId] = useState('');
  const [newPasswords, setNewPasswords] = useState({});
  const [lastCredentials, setLastCredentials] = useState(null);
  const refreshTick = useAdminRefreshTick();

  function syncUrl(next) {
    const params = new URLSearchParams();
    if (next.status && next.status !== 'pending') {
      params.set('status', next.status);
    }
    if (next.search.trim()) params.set('q', next.search.trim());
    const query = params.toString();
    router.replace(
      query ? `/riders/password-resets?${query}` : '/riders/password-resets',
      { scroll: false }
    );
  }

  async function load() {
    setLoading(true);
    setError('');
    try {
      const query =
        status === 'all'
          ? '?limit=100'
          : `?status=${status}&limit=100`;
      const result = await deliveryApiRequest(
        `/api/admin/rider-password-resets${query}`
      );
      setRequests(result.data?.requests || []);
    } catch (err) {
      setError(
        `${err.message || 'Failed to load rider password resets'}. Start Delivery Backend at ${getDeliveryApiUrl()}.`
      );
      setRequests([]);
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
    if (!q) return requests;
    return requests.filter(
      (row) =>
        row.riderName?.toLowerCase().includes(q) ||
        row.phone?.includes(q)
    );
  }, [requests, search]);

  const summary = useMemo(
    () => ({
      showing: filtered.length,
      pending: filtered.filter((row) => row.status === 'pending').length,
      completed: filtered.filter((row) => row.status === 'completed').length,
      rejected: filtered.filter((row) => row.status === 'rejected').length,
    }),
    [filtered]
  );

  async function completeReset(id) {
    const password = (newPasswords[id] || '').trim();
    if (password.length < 6) {
      setError('Enter a new password with at least 6 characters.');
      return;
    }
    setBusyId(id);
    setError('');
    setMessage('');
    try {
      const result = await deliveryApiRequest(
        `/api/admin/rider-password-resets/${id}`,
        {
          method: 'PATCH',
          body: JSON.stringify({ newPassword: password }),
        }
      );
      if (result.data?.credentials) {
        setLastCredentials(result.data.credentials);
      } else {
        setLastCredentials({ phone: '—', password });
      }
      setMessage('Password reset completed — share credentials with the rider.');
      setNewPasswords((prev) => ({ ...prev, [id]: '' }));
      await load();
    } catch (err) {
      setError(err.message);
    } finally {
      setBusyId('');
    }
  }

  async function rejectReset(id) {
    setBusyId(id);
    setError('');
    setMessage('');
    try {
      await deliveryApiRequest(`/api/admin/rider-password-resets/${id}`, {
        method: 'PATCH',
        body: JSON.stringify({ reject: true, adminNote: 'Rejected by admin' }),
      });
      setMessage('Reset request rejected.');
      await load();
    } catch (err) {
      setError(err.message);
    } finally {
      setBusyId('');
    }
  }

  return (
    <div className="stack-lg">
      <div className="page-header-inline">
        <div>
          <p className="eyebrow">Delivery</p>
          <h1>Rider password resets</h1>
          <p className="muted">
            Requests from the Delivery app forgot-password flow (:2200).
          </p>
        </div>
        <Link href="/riders/manage" className="btn btn-ghost btn-compact">
          All riders
        </Link>
      </div>

      {error ? <div className="alert alert-error">{error}</div> : null}
      {message ? <div className="alert alert-success">{message}</div> : null}
      {lastCredentials ? (
        <div className="alert alert-success">
          <div
            style={{
              display: 'flex',
              justifyContent: 'space-between',
              gap: 12,
              flexWrap: 'wrap',
              alignItems: 'center',
            }}
          >
            <span>
              Phone <code>{lastCredentials.phone}</code> · New password{' '}
              <code>{lastCredentials.password}</code>
            </span>
            <PremiumButton
              label="Copy"
              compact
              showArrow={false}
              onClick={() => {
                const text = `Lane Cart Delivery login\nPhone: ${lastCredentials.phone}\nNew password: ${lastCredentials.password}`;
                navigator.clipboard?.writeText(text);
              }}
            />
          </div>
        </div>
      ) : null}

      <StaggeredEntrance index={0}>
        <div className="vendor-manage-summary">
          <div className="vendor-manage-summary-card is-primary">
            <span>Showing</span>
            <strong>{loading ? '…' : summary.showing}</strong>
          </div>
          <div className="vendor-manage-summary-card">
            <span>Pending</span>
            <strong>{loading ? '…' : summary.pending}</strong>
          </div>
          <div className="vendor-manage-summary-card">
            <span>Completed</span>
            <strong>{loading ? '…' : summary.completed}</strong>
          </div>
          <div className="vendor-manage-summary-card">
            <span>Rejected</span>
            <strong>{loading ? '…' : summary.rejected}</strong>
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
              placeholder="Name or phone…"
              value={search}
              onChange={(e) => {
                setSearch(e.target.value);
                syncUrl({ status, search: e.target.value });
              }}
            />
          </label>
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
                <th>Rider</th>
                <th>Phone</th>
                <th>Status</th>
                <th>Requested</th>
                <th />
              </tr>
            </thead>
            <tbody>
              {loading ? (
                <tr>
                  <td colSpan={5}>Loading rider password resets…</td>
                </tr>
              ) : filtered.length === 0 ? (
                <tr>
                  <td colSpan={5}>No password reset requests in this filter.</td>
                </tr>
              ) : (
                filtered.map((row) => {
                  const open = openId === row.id;
                  return (
                    <Fragment key={row.id}>
                      <tr>
                        <td>
                          <strong className="vendor-manage-name">
                            {row.riderName || 'Rider'}
                          </strong>
                          {row.riderId ? (
                            <div>
                              <Link
                                href={`/riders/${row.riderId}`}
                                className="muted"
                                style={{ fontSize: 12 }}
                              >
                                Open profile
                              </Link>
                            </div>
                          ) : null}
                        </td>
                        <td>{row.phone || '—'}</td>
                        <td>
                          <span className={resetBadgeClass(row.status)}>
                            {row.status}
                          </span>
                        </td>
                        <td>{formatDateTime(row.createdAt)}</td>
                        <td className="vendor-manage-actions">
                          <button
                            type="button"
                            className="btn btn-ghost btn-compact"
                            onClick={() => setOpenId(open ? '' : row.id)}
                          >
                            {open ? 'Hide' : 'Details'}
                          </button>
                        </td>
                      </tr>
                      {open ? (
                        <tr className="vendor-manage-detail-row">
                          <td colSpan={5}>
                            <div className="vendor-manage-detail">
                              <div>
                                <strong>Rider</strong>
                                <p>{row.riderName || '—'}</p>
                              </div>
                              <div>
                                <strong>Phone</strong>
                                <p>{row.phone || '—'}</p>
                              </div>
                              <div>
                                <strong>Requested</strong>
                                <p>{formatDateTime(row.createdAt)}</p>
                              </div>
                              <div>
                                <strong>Note</strong>
                                <p>{row.adminNote || '—'}</p>
                              </div>
                              <div className="vendor-manage-detail-wide">
                                <strong>Actions</strong>
                                {row.status === 'pending' ? (
                                  <div className="delivery-order-actions">
                                    <input
                                      className="input"
                                      type="text"
                                      placeholder="New password (min 6 chars)"
                                      value={newPasswords[row.id] || ''}
                                      onChange={(e) =>
                                        setNewPasswords((prev) => ({
                                          ...prev,
                                          [row.id]: e.target.value,
                                        }))
                                      }
                                    />
                                    <PremiumButton
                                      label={
                                        busyId === row.id
                                          ? 'Saving…'
                                          : 'Confirm reset'
                                      }
                                      compact
                                      disabled={busyId === row.id}
                                      loading={busyId === row.id}
                                      onClick={() => completeReset(row.id)}
                                    />
                                    <PremiumButton
                                      label="Reject"
                                      variant="danger"
                                      showArrow={false}
                                      compact
                                      disabled={busyId === row.id}
                                      onClick={() => rejectReset(row.id)}
                                    />
                                  </div>
                                ) : (
                                  <p className="muted">
                                    Already {row.status}
                                    {row.adminNote ? ` · ${row.adminNote}` : ''}
                                  </p>
                                )}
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

export default function RiderPasswordResetsPage() {
  return (
    <AdminShell>
      <Suspense fallback={null}>
        <RiderPasswordResetsContent />
      </Suspense>
    </AdminShell>
  );
}
