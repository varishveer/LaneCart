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
  { value: 'open', label: 'Open' },
  { value: 'resolved', label: 'Resolved' },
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

function ticketBadgeClass(status) {
  if (status === 'resolved') return 'badge badge-approved';
  return 'badge badge-pending';
}

function SupportContent() {
  const router = useRouter();
  const searchParams = useSearchParams();
  const [status, setStatus] = useState(searchParams.get('status') || 'open');
  const [search, setSearch] = useState(searchParams.get('q') || '');
  const [tickets, setTickets] = useState([]);
  const [stats, setStats] = useState(null);
  const [error, setError] = useState('');
  const [message, setMessage] = useState('');
  const [loading, setLoading] = useState(true);
  const [busyId, setBusyId] = useState('');
  const [openId, setOpenId] = useState('');
  const [notes, setNotes] = useState({});
  const refreshTick = useAdminRefreshTick();

  function syncUrl(next) {
    const params = new URLSearchParams();
    if (next.status && next.status !== 'open') {
      params.set('status', next.status);
    }
    if (next.search.trim()) params.set('q', next.search.trim());
    const query = params.toString();
    router.replace(query ? `/support?${query}` : '/support', {
      scroll: false,
    });
  }

  async function load() {
    setLoading(true);
    setError('');
    try {
      const query =
        status === 'all' ? '?limit=100' : `?status=${status}&limit=100`;
      const result = await customersApiRequest(`/api/admin/support-messages${query}`);
      const list = result.data?.tickets || [];
      setTickets(list);
      setStats(result.data?.stats || null);
      setNotes((prev) => {
        const next = { ...prev };
        for (const ticket of list) {
          if (next[ticket.id] === undefined) {
            next[ticket.id] = ticket.adminNote || '';
          }
        }
        return next;
      });
    } catch (err) {
      setError(
        `${err.message || 'Failed to load support messages'}. Start Customers Backend at ${getCustomersApiUrl()}.`
      );
      setTickets([]);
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
    if (!q) return tickets;
    return tickets.filter(
      (row) =>
        row.ticketNumber?.toLowerCase().includes(q) ||
        row.customerName?.toLowerCase().includes(q) ||
        row.customerMobile?.includes(q) ||
        row.email?.toLowerCase().includes(q) ||
        row.message?.toLowerCase().includes(q)
    );
  }, [tickets, search]);

  const summary = useMemo(
    () => ({
      showing: filtered.length,
      open: stats?.open ?? filtered.filter((row) => row.status === 'open').length,
      resolved:
        stats?.resolved ??
        filtered.filter((row) => row.status === 'resolved').length,
      total: stats?.total ?? tickets.length,
    }),
    [filtered, stats, tickets.length]
  );

  async function updateTicket(id, payload) {
    setBusyId(id);
    setError('');
    setMessage('');
    try {
      await customersApiRequest(`/api/admin/support-messages/${id}`, {
        method: 'PATCH',
        body: JSON.stringify(payload),
      });
      setMessage('Support ticket updated.');
      await load();
    } catch (err) {
      setError(err.message || 'Failed to update ticket');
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
            <span>Showing</span>
            <strong>{loading ? '…' : summary.showing}</strong>
          </div>
          <div className="vendor-manage-summary-card">
            <span>Open</span>
            <strong>{loading ? '…' : summary.open}</strong>
          </div>
          <div className="vendor-manage-summary-card">
            <span>Resolved</span>
            <strong>{loading ? '…' : summary.resolved}</strong>
          </div>
          <div className="vendor-manage-summary-card">
            <span>Total</span>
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
              placeholder="Ticket, name, mobile, message…"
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
              : `${summary.showing} ticket${summary.showing === 1 ? '' : 's'}`}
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
                <th>Ticket</th>
                <th>Customer</th>
                <th>Status</th>
                <th>Requested</th>
                <th />
              </tr>
            </thead>
            <tbody>
              {loading ? (
                <tr>
                  <td colSpan={5}>Loading support messages…</td>
                </tr>
              ) : filtered.length === 0 ? (
                <tr>
                  <td colSpan={5}>No support tickets in this filter.</td>
                </tr>
              ) : (
                filtered.map((row) => {
                  const open = openId === row.id;
                  return (
                    <Fragment key={row.id}>
                      <tr>
                        <td>
                          <strong className="vendor-manage-name">
                            {row.ticketNumber || '—'}
                          </strong>
                          <span className="vendor-manage-sub">
                            {(row.message || '—').slice(0, 72)}
                            {(row.message || '').length > 72 ? '…' : ''}
                          </span>
                        </td>
                        <td>
                          <strong className="vendor-manage-name">
                            {row.customerName || 'Customer'}
                          </strong>
                          <span className="vendor-manage-sub">
                            {[row.customerMobile, row.email]
                              .filter(Boolean)
                              .join(' · ') || '—'}
                          </span>
                        </td>
                        <td>
                          <span className={ticketBadgeClass(row.status)}>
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
                                <strong>Ticket</strong>
                                <p>{row.ticketNumber || '—'}</p>
                              </div>
                              <div>
                                <strong>Customer</strong>
                                <p>{row.customerName || '—'}</p>
                              </div>
                              <div>
                                <strong>Mobile</strong>
                                <p>{row.customerMobile || '—'}</p>
                              </div>
                              <div>
                                <strong>Email</strong>
                                <p>{row.email || '—'}</p>
                              </div>
                              <div>
                                <strong>Requested</strong>
                                <p>{formatDateTime(row.createdAt)}</p>
                              </div>
                              <div>
                                <strong>Status</strong>
                                <p>
                                  <span className={ticketBadgeClass(row.status)}>
                                    {row.status}
                                  </span>
                                </p>
                              </div>

                              <div className="vendor-manage-detail-wide">
                                <strong>Message</strong>
                                <p>{row.message || '—'}</p>
                              </div>

                              <div className="vendor-manage-detail-wide">
                                <strong>Admin reply / note</strong>
                                <textarea
                                  className="input"
                                  rows={3}
                                  style={{
                                    width: '100%',
                                    marginTop: 8,
                                    resize: 'vertical',
                                  }}
                                  value={notes[row.id] ?? ''}
                                  onChange={(e) =>
                                    setNotes((prev) => ({
                                      ...prev,
                                      [row.id]: e.target.value,
                                    }))
                                  }
                                  placeholder="Reply or internal note for this ticket"
                                />
                                <div className="delivery-order-actions">
                                  <PremiumButton
                                    label={
                                      busyId === row.id ? 'Saving…' : 'Save note'
                                    }
                                    compact
                                    disabled={busyId === row.id}
                                    loading={busyId === row.id}
                                    onClick={() =>
                                      updateTicket(row.id, {
                                        adminNote: notes[row.id] || '',
                                      })
                                    }
                                  />
                                  {row.status === 'open' ? (
                                    <PremiumButton
                                      label="Resolve"
                                      compact
                                      showArrow={false}
                                      disabled={busyId === row.id}
                                      onClick={() =>
                                        updateTicket(row.id, {
                                          status: 'resolved',
                                          adminNote:
                                            notes[row.id] ||
                                            row.adminNote ||
                                            '',
                                        })
                                      }
                                    />
                                  ) : (
                                    <PremiumButton
                                      label="Reopen"
                                      variant="ghost"
                                      compact
                                      showArrow={false}
                                      disabled={busyId === row.id}
                                      onClick={() =>
                                        updateTicket(row.id, {
                                          status: 'open',
                                        })
                                      }
                                    />
                                  )}
                                  <label
                                    style={{
                                      display: 'inline-flex',
                                      alignItems: 'center',
                                      gap: 8,
                                      fontSize: 13,
                                    }}
                                  >
                                    <span>Status</span>
                                    <select
                                      value={row.status}
                                      disabled={busyId === row.id}
                                      onChange={(e) =>
                                        updateTicket(row.id, {
                                          status: e.target.value,
                                        })
                                      }
                                    >
                                      <option value="open">open</option>
                                      <option value="resolved">resolved</option>
                                    </select>
                                  </label>
                                </div>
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

export default function SupportPage() {
  return (
    <AdminShell>
      <Suspense fallback={null}>
        <SupportContent />
      </Suspense>
    </AdminShell>
  );
}
