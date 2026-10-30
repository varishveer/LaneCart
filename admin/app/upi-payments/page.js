'use client';

import { useEffect, useMemo, useState } from 'react';
import Link from 'next/link';
import AdminShell from '@/components/AdminShell';
import FilterChips from '@/components/ui/FilterChips';
import StatCard from '@/components/ui/StatCard';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import { customersApiRequest, getCustomersApiUrl } from '@/lib/api';
import { useAdminRefreshTick } from '@/lib/adminAutoRefresh';

const STATUS_OPTIONS = [
  'opened',
  'customer_confirmed',
  'paid',
  'failed',
  'expired',
];

const FILTER_OPTIONS = [
  { value: 'all', label: 'All' },
  { value: 'customer_confirmed', label: 'Needs verify' },
  { value: 'opened', label: 'Opened' },
  { value: 'paid', label: 'Paid' },
  { value: 'failed', label: 'Failed' },
  { value: 'expired', label: 'Expired' },
];

function statusLabel(status) {
  if (status === 'customer_confirmed') return 'Needs verify';
  return String(status || '').replaceAll('_', ' ');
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

function nextStepForUpi(row) {
  if (row.status === 'customer_confirmed') {
    return row.cartOrderId
      ? 'Match the bank credit, then mark Paid or Failed.'
      : 'Customer confirmed. Wait for the order link, then verify the bank credit.';
  }
  if (row.status === 'opened') return 'Waiting for customer confirmation.';
  if (row.status === 'paid') return 'Payment verified and linked order synced.';
  if (row.status === 'failed') return 'Payment failed; linked order was cancelled.';
  if (row.status === 'expired') return 'Unused or abandoned payment request.';
  return '';
}

export default function UpiPaymentsPage() {
  const [requests, setRequests] = useState([]);
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(true);
  const [updatingId, setUpdatingId] = useState('');
  const [filter, setFilter] = useState('all');
  const [search, setSearch] = useState('');
  const refreshTick = useAdminRefreshTick();

  async function load() {
    setLoading(true);
    try {
      const result = await customersApiRequest('/api/admin/upi-payments?limit=100');
      setRequests(result.data?.requests || []);
      setError('');
    } catch (err) {
      setError(
        `${err.message}. Start Customers Backend at ${getCustomersApiUrl()}.`
      );
      setRequests([]);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    load();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [refreshTick]);

  async function updateStatus(id, status) {
    let cancelReason;
    if (status === 'failed') {
      const note = window.prompt(
        'Payment failed — order will auto-cancel. Optional note for customer:',
        'Payment could not be verified. Order has been cancelled by Lane Cart.'
      );
      if (note === null) return;
      cancelReason = note.trim();
    }
    setUpdatingId(id);
    setError('');
    try {
      await customersApiRequest(`/api/admin/upi-payments/${id}`, {
        method: 'PATCH',
        body: JSON.stringify({
          status,
          ...(cancelReason ? { cancelReason } : {}),
        }),
      });
      await load();
    } catch (err) {
      setError(err.message || 'Failed to update UPI payment');
    } finally {
      setUpdatingId('');
    }
  }

  const counts = useMemo(
    () => ({
      opened: requests.filter((row) => row.status === 'opened').length,
      confirmed: requests.filter(
        (row) => row.status === 'customer_confirmed'
      ).length,
      paid: requests.filter((row) => row.status === 'paid').length,
      failed: requests.filter((row) => row.status === 'failed').length,
    }),
    [requests]
  );

  const visibleRequests = useMemo(() => {
    const query = search.trim().toLowerCase();
    return requests.filter((row) => {
      if (filter !== 'all' && row.status !== filter) return false;
      if (!query) return true;
      return [
        row.transactionId,
        row.customerMobile,
        row.customerVpa,
        row.merchantVpa,
        row.upiAppName,
        row.upiAppId,
        row.orderNumber,
        row.cartOrderId,
      ].some((value) => String(value || '').toLowerCase().includes(query));
    });
  }, [requests, filter, search]);

  return (
    <AdminShell>
      <div className="upi-payments-page">
        {error ? <div className="alert-inline alert-error">{error}</div> : null}

        <StaggeredEntrance index={0}>
          <div className="upi-payments-notice">
            <div className="upi-payments-notice-icon">₹</div>
            <div>
              <strong>
                {counts.confirmed
                  ? `${counts.confirmed} payment${
                      counts.confirmed === 1 ? '' : 's'
                    } need verification`
                  : 'No UPI payments need verification'}
              </strong>
              <p>
                Match bank credit before marking Paid. Marking Failed cancels the
                linked cart order automatically.
              </p>
            </div>
          </div>
        </StaggeredEntrance>

        <StaggeredEntrance index={1}>
          <div className="upi-payments-summary">
            <StatCard
              label="Total requests"
              value={loading ? '…' : requests.length}
              icon="orders"
              accent="neon"
            />
            <StatCard
              label="Needs verify"
              value={loading ? '…' : counts.confirmed}
              icon="pending"
              accent="gold"
            />
            <StatCard
              label="Opened"
              value={loading ? '…' : counts.opened}
              icon="pending"
              accent="gold"
            />
            <StatCard
              label="Paid"
              value={loading ? '…' : counts.paid}
              icon="active"
              accent="mint"
            />
            <StatCard
              label="Failed"
              value={loading ? '…' : counts.failed}
              icon="products"
              accent="purple"
            />
          </div>
        </StaggeredEntrance>

        <StaggeredEntrance index={2}>
          <div className="upi-payments-toolbar">
            <FilterChips
              options={FILTER_OPTIONS}
              value={filter}
              onChange={setFilter}
            />
            <div className="upi-payments-search-wrap">
              <input
                className="input upi-payments-search"
                value={search}
                onChange={(event) => setSearch(event.target.value)}
                placeholder="Search transaction, VPA, mobile or order"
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
            <div className="upi-payments-empty">Loading UPI payments…</div>
          ) : requests.length === 0 ? (
            <div className="upi-payments-empty">
              No UPI payment requests yet.
            </div>
          ) : visibleRequests.length === 0 ? (
            <div className="upi-payments-empty">
              No payments match this filter or search.
            </div>
          ) : (
            <div className="upi-payments-list">
              {visibleRequests.map((row) => {
                const busy = updatingId === row.id;
                const needsVerify = row.status === 'customer_confirmed';
                return (
                  <article
                    className={`upi-payment-card is-${row.status}${
                      needsVerify ? ' needs-action' : ''
                    }`}
                    key={row.id}
                  >
                    <div className="upi-payment-accent" />
                    <div className="upi-payment-main">
                      <div className="upi-payment-heading">
                        <div>
                          <span className="upi-payment-kicker">Transaction</span>
                          <strong>{row.transactionId}</strong>
                          <small>{formatDate(row.createdAt)}</small>
                        </div>
                        <span
                          className={`upi-payment-status is-${row.status}`}
                        >
                          {statusLabel(row.status)}
                        </span>
                      </div>

                      <div className="upi-payment-facts">
                        <div>
                          <span>Amount</span>
                          <strong>{formatMoney(row.amountInr)}</strong>
                          <small>{row.upiAppName || row.upiAppId || 'UPI'}</small>
                        </div>
                        <div>
                          <span>Customer</span>
                          <strong>{row.customerMobile || 'No mobile'}</strong>
                          <small>{row.customerVpa || 'No VPA'}</small>
                        </div>
                        <div>
                          <span>Paid to</span>
                          <strong>{row.merchantName || 'Lane Cart'}</strong>
                          <small>{row.merchantVpa || '—'}</small>
                        </div>
                        <div>
                          <span>Order</span>
                          {row.cartOrderId ? (
                            <>
                              <Link href="/cart-orders">
                                {row.orderNumber || 'Linked order'}
                              </Link>
                              <small>{String(row.cartOrderId).slice(-8)}</small>
                            </>
                          ) : (
                            <>
                              <strong>Not linked</strong>
                              <small>Waiting for cart order</small>
                            </>
                          )}
                        </div>
                      </div>

                      <div className="upi-payment-next-step">
                        {nextStepForUpi(row)}
                      </div>
                    </div>

                    <div className="upi-payment-actions">
                      {needsVerify ? (
                        <div className="upi-payment-quick-actions">
                          <button
                            type="button"
                            className="btn btn-primary btn-compact"
                            disabled={busy}
                            onClick={() => updateStatus(row.id, 'paid')}
                          >
                            {busy ? 'Working…' : 'Mark paid'}
                          </button>
                          <button
                            type="button"
                            className="btn btn-ghost btn-compact upi-btn-danger"
                            disabled={busy}
                            onClick={() => updateStatus(row.id, 'failed')}
                          >
                            Mark failed
                          </button>
                        </div>
                      ) : null}
                      <label>
                        <span>Update status</span>
                        <select
                          value={row.status}
                          disabled={busy}
                          onChange={(event) =>
                            updateStatus(row.id, event.target.value)
                          }
                        >
                          {STATUS_OPTIONS.map((status) => (
                            <option key={status} value={status}>
                              {statusLabel(status)}
                            </option>
                          ))}
                        </select>
                      </label>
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
