'use client';

import { useCallback, useEffect, useMemo, useState } from 'react';
import AdminShell from '@/components/AdminShell';
import FilterChips from '@/components/ui/FilterChips';
import StatCard from '@/components/ui/StatCard';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import { customersApiRequest } from '@/lib/api';
import { useAdminRefreshTick } from '@/lib/adminAutoRefresh';

const STATUS_LABELS = {
  requested: 'Requested',
  approved: 'Approved',
  rejected: 'Rejected',
  return_pay_pending: 'Vendor paying UPI',
  return_pay_review: 'UTR under review',
  refunded: 'Refunded',
  exchange_awaiting_receive: 'Awaiting product',
  exchange_received: 'Product received',
  exchange_sent: 'Exchange sent',
  exchanged: 'Exchanged',
  cancelled: 'Cancelled',
};

const FILTER_OPTIONS = [
  { value: 'all', label: 'All' },
  { value: 'open', label: 'Open' },
  { value: 'requested', label: 'Requested' },
  { value: 'return_pay_review', label: 'UTR review' },
  { value: 'exchange_sent', label: 'Exchange sent' },
  { value: 'refunded', label: 'Refunded' },
  { value: 'exchanged', label: 'Exchanged' },
];

const OPEN_STATUSES = [
  'requested',
  'approved',
  'return_pay_pending',
  'return_pay_review',
  'exchange_awaiting_receive',
  'exchange_received',
  'exchange_sent',
];

function statusLabel(status) {
  return STATUS_LABELS[status] || status;
}

function formatDate(value) {
  if (!value) return '—';
  return new Date(value).toLocaleString('en-IN', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
}

function formatMoney(value) {
  return new Intl.NumberFormat('en-IN', {
    style: 'currency',
    currency: 'INR',
    maximumFractionDigits: 0,
  }).format(Number(value) || 0);
}

function timelineHint(row) {
  const s = row.status;
  if (s === 'approved') {
    return 'Vendor will choose Return (pay Lane Cart UPI) or Exchange.';
  }
  if (s === 'return_pay_pending') {
    return 'Waiting for vendor to pay Uzaif UPI and submit UTR.';
  }
  if (s === 'return_pay_review') {
    return 'Verify the UTR below, then confirm payment or send back for retry.';
  }
  if (s === 'exchange_awaiting_receive') {
    return 'Vendor is awaiting the returned product from the customer.';
  }
  if (s === 'exchange_received') {
    return 'Vendor received the product; waiting for them to mark exchange sent.';
  }
  if (s === 'exchange_sent') {
    return 'Vendor sent the exchange product — mark delivered when customer has it.';
  }
  if (s === 'requested') {
    return 'Customer requested within the 30-min post-delivery window (damaged only). Approve to send to vendor, or reject.';
  }
  return '';
}

function typeLabel(type) {
  if (type === 'exchange') return 'Exchange';
  if (type === 'refund') return 'Refund';
  return 'Pending choice';
}

export default function ReturnsPage() {
  const [requests, setRequests] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [filter, setFilter] = useState('all');
  const [search, setSearch] = useState('');
  const [busyId, setBusyId] = useState('');
  const refreshTick = useAdminRefreshTick();

  const load = useCallback(async () => {
    setLoading(true);
    setError('');
    try {
      const result = await customersApiRequest('/api/admin/returns');
      setRequests(result.data?.requests || []);
    } catch (err) {
      setError(err?.message || 'Failed to load returns');
      setRequests([]);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    load();
  }, [load, refreshTick]);

  async function patchReturn(id, body) {
    setBusyId(id);
    setError('');
    try {
      await customersApiRequest(`/api/admin/returns/${id}`, {
        method: 'PATCH',
        body: JSON.stringify(body),
      });
      await load();
    } catch (err) {
      setError(err?.message || 'Update failed');
    } finally {
      setBusyId('');
    }
  }

  async function updateStatus(id, status) {
    await patchReturn(id, { status });
  }

  async function verifyPayment(id, approve) {
    const body = { action: 'verify_payment', approve };
    if (!approve) {
      const note =
        window.prompt('Optional note for vendor (why payment rejected):') || '';
      body.failNote = note;
    }
    await patchReturn(id, body);
  }

  async function markExchangeDelivered(id) {
    await patchReturn(id, { action: 'mark_exchange_delivered' });
  }

  const counts = useMemo(
    () => ({
      open: requests.filter((r) => OPEN_STATUSES.includes(r.status)).length,
      exchange: requests.filter((r) => r.type === 'exchange').length,
      refund: requests.filter((r) => r.type === 'refund').length,
      review: requests.filter((r) => r.status === 'return_pay_review').length,
      requested: requests.filter((r) => r.status === 'requested').length,
    }),
    [requests]
  );

  const visibleRequests = useMemo(() => {
    const query = search.trim().toLowerCase();
    return requests.filter((row) => {
      if (filter === 'open' && !OPEN_STATUSES.includes(row.status)) return false;
      if (
        filter !== 'all' &&
        filter !== 'open' &&
        row.status !== filter
      ) {
        return false;
      }
      if (!query) return true;
      return [
        row.requestNumber,
        row.orderNumber,
        row.customerName,
        row.customerMobile,
        row.type,
        ...(row.items || []).map((item) => item.name),
        ...(row.items || []).map((item) => item.shopName),
        ...(row.vendors || []).map((vendor) => vendor.shopName),
        ...(row.vendors || []).map((vendor) => vendor.ownerName),
        ...(row.vendors || []).map((vendor) => vendor.mobile),
      ].some((value) => String(value || '').toLowerCase().includes(query));
    });
  }, [requests, filter, search]);

  return (
    <AdminShell>
      <div className="returns-page">
        {error ? <div className="alert-inline alert-error">{error}</div> : null}

        <StaggeredEntrance index={0}>
          <div className="returns-notice">
            <div className="returns-notice-icon">R</div>
            <div>
              <strong>
                {counts.requested || counts.review
                  ? `${counts.requested + counts.review} request${
                      counts.requested + counts.review === 1 ? '' : 's'
                    } need admin action`
                  : 'No returns need admin action'}
              </strong>
              <p>
                Delivery ke <strong>30 minutes</strong> ke andar · sirf{' '}
                <strong>damaged</strong> products. Approve → vendor chooses
                return (UPI) or exchange → admin closes.
              </p>
            </div>
          </div>
        </StaggeredEntrance>

        <StaggeredEntrance index={1}>
          <div className="returns-summary">
            <StatCard
              label="Total loaded"
              value={loading ? '…' : requests.length}
              icon="orders"
              accent="neon"
            />
            <StatCard
              label="Open"
              value={loading ? '…' : counts.open}
              icon="pending"
              accent="gold"
            />
            <StatCard
              label="Need action"
              value={loading ? '…' : counts.requested + counts.review}
              icon="pending"
              accent="gold"
            />
            <StatCard
              label="Exchange type"
              value={loading ? '…' : counts.exchange}
              icon="active"
              accent="mint"
            />
            <StatCard
              label="Refund type"
              value={loading ? '…' : counts.refund}
              icon="products"
              accent="purple"
            />
          </div>
        </StaggeredEntrance>

        <StaggeredEntrance index={2}>
          <div className="returns-toolbar">
            <FilterChips
              options={FILTER_OPTIONS}
              value={filter}
              onChange={setFilter}
            />
            <div className="returns-search-wrap">
              <input
                className="input returns-search"
                value={search}
                onChange={(event) => setSearch(event.target.value)}
                placeholder="Search request, order, customer or product"
              />
              <button
                type="button"
                className="btn btn-ghost btn-compact"
                onClick={load}
                disabled={loading}
              >
                Refresh
              </button>
              <span>
                {loading
                  ? 'Loading…'
                  : `${visibleRequests.length} shown · ${requests.length} total`}
              </span>
            </div>
          </div>
        </StaggeredEntrance>

        <StaggeredEntrance index={3}>
          {loading ? (
            <div className="returns-empty">Loading returns…</div>
          ) : requests.length === 0 ? (
            <div className="returns-empty">No return requests yet.</div>
          ) : visibleRequests.length === 0 ? (
            <div className="returns-empty">
              No returns match this filter or search.
            </div>
          ) : (
            <div className="returns-list">
              {visibleRequests.map((row) => {
                const hint = timelineHint(row);
                const busy = busyId === row.id;
                const items = row.items || [];
                const vendors = row.vendors || [];
                const primaryVendor = vendors[0] || null;
                const needsAction =
                  row.status === 'requested' ||
                  row.status === 'return_pay_review' ||
                  row.status === 'exchange_sent';

                return (
                  <article
                    className={`return-card is-${row.status}${
                      needsAction ? ' needs-action' : ''
                    }`}
                    key={row.id}
                  >
                    <div className="return-card-accent" />

                    <div className="return-card-main">
                      <div className="return-card-heading">
                        <div>
                          <span className="return-card-kicker">
                            Return request
                          </span>
                          <strong>{row.requestNumber}</strong>
                          <small>
                            Order {row.orderNumber || '—'} ·{' '}
                            {formatDate(row.createdAt)}
                          </small>
                        </div>
                        <div className="return-card-badges">
                          <span className={`return-type is-${row.type || 'pending'}`}>
                            {typeLabel(row.type)}
                          </span>
                          <span className={`return-status is-${row.status}`}>
                            {statusLabel(row.status)}
                          </span>
                        </div>
                      </div>

                      <div className="return-card-facts">
                        <div>
                          <span>Customer</span>
                          <strong>{row.customerName || 'Customer'}</strong>
                          <small>{row.customerMobile || 'No mobile'}</small>
                        </div>
                        <div>
                          <span>Vendor</span>
                          <strong>
                            {primaryVendor?.shopName ||
                              items[0]?.shopName ||
                              'Vendor'}
                          </strong>
                          <small>
                            {[
                              primaryVendor?.ownerName,
                              primaryVendor?.mobile,
                            ]
                              .filter(Boolean)
                              .join(' · ') || 'Contact unavailable'}
                          </small>
                        </div>
                        <div>
                          <span>Refund amount</span>
                          <strong>
                            {formatMoney(row.refundAmountInr || 0)}
                          </strong>
                          <small>
                            Suggested: {row.suggestedType || '—'}
                          </small>
                        </div>
                        <div>
                          <span>Reason</span>
                          <strong>{row.reason || 'damaged'}</strong>
                          <small>
                            {row.windowExpiresAt
                              ? `Window until ${formatDate(row.windowExpiresAt)}`
                              : 'No window set'}
                          </small>
                        </div>
                      </div>

                      {hint ? (
                        <div className="return-card-hint">{hint}</div>
                      ) : null}

                      {items.length ? (
                        <div className="return-card-items">
                          {items.map((item, idx) => {
                            const itemVendor =
                              vendors.find(
                                (vendor) =>
                                  vendor.vendorId &&
                                  vendor.vendorId === String(item.vendorId || '')
                              ) || null;
                            return (
                              <div
                                className="return-item"
                                key={`${row.id}-${idx}`}
                              >
                                <strong>{item.name || 'Item'}</strong>
                                <span>
                                  ×{item.quantity} · {formatMoney(item.lineTotal)}
                                </span>
                                <span>
                                  {[
                                    itemVendor?.shopName || item.shopName,
                                    itemVendor?.ownerName,
                                    itemVendor?.mobile,
                                  ]
                                    .filter(Boolean)
                                    .join(' · ') || 'Vendor unavailable'}
                                </span>
                              </div>
                            );
                          })}
                        </div>
                      ) : null}

                      {row.reasonNote ? (
                        <div className="return-card-note">
                          Note: {row.reasonNote}
                        </div>
                      ) : null}

                      {row.policyNote ? (
                        <div className="return-card-note is-muted">
                          {row.policyNote}
                        </div>
                      ) : null}

                      {row.type === 'exchange' &&
                      row.selectedExchangeProductId ? (
                        <div className="return-card-note">
                          Exchange product:{' '}
                          <code>{row.selectedExchangeProductId}</code>
                        </div>
                      ) : null}

                      {row.status === 'return_pay_review' &&
                      row.returnPayment?.utr ? (
                        <div className="return-utr-box">
                          <div>
                            <span>UTR</span>
                            <strong>{row.returnPayment.utr}</strong>
                          </div>
                          <div>
                            <span>Amount</span>
                            <strong>
                              {formatMoney(
                                row.returnPayment.amountInr ||
                                  row.refundAmountInr ||
                                  0
                              )}
                            </strong>
                          </div>
                          <div>
                            <span>Paid to</span>
                            <strong>
                              {row.returnPayment.merchantVpa || '—'}
                            </strong>
                          </div>
                          <div>
                            <span>Submitted</span>
                            <strong>
                              {formatDate(row.returnPayment.utrSubmittedAt)}
                            </strong>
                          </div>
                        </div>
                      ) : null}

                      {row.returnPayment?.failNote &&
                      row.status === 'return_pay_pending' ? (
                        <div className="return-card-note is-error">
                          Last rejection: {row.returnPayment.failNote}
                        </div>
                      ) : null}
                    </div>

                    <div className="return-card-actions">
                      {row.status === 'requested' ? (
                        <>
                          <button
                            type="button"
                            className="btn btn-primary btn-compact"
                            disabled={busy}
                            onClick={() => updateStatus(row.id, 'approved')}
                          >
                            {busy ? 'Working…' : 'Approve'}
                          </button>
                          <button
                            type="button"
                            className="btn btn-ghost btn-compact return-btn-danger"
                            disabled={busy}
                            onClick={() => updateStatus(row.id, 'rejected')}
                          >
                            Reject
                          </button>
                        </>
                      ) : null}

                      {row.status === 'return_pay_review' ? (
                        <>
                          <button
                            type="button"
                            className="btn btn-primary btn-compact"
                            disabled={busy}
                            onClick={() => verifyPayment(row.id, true)}
                          >
                            {busy ? 'Working…' : 'Verify payment'}
                          </button>
                          <button
                            type="button"
                            className="btn btn-ghost btn-compact return-btn-danger"
                            disabled={busy}
                            onClick={() => verifyPayment(row.id, false)}
                          >
                            Reject payment
                          </button>
                        </>
                      ) : null}

                      {row.status === 'exchange_sent' ? (
                        <button
                          type="button"
                          className="btn btn-primary btn-compact"
                          disabled={busy}
                          onClick={() => markExchangeDelivered(row.id)}
                        >
                          {busy ? 'Working…' : 'Mark delivered'}
                        </button>
                      ) : null}

                      {!needsAction ? (
                        <span className="return-action-idle">
                          No action needed
                        </span>
                      ) : null}
                    </div>
                  </article>
                );
              })}
            </div>
          )}
        </StaggeredEntrance>
      </div>
    </AdminShell>
  );
}
