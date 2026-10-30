'use client';

import { useEffect, useMemo, useState } from 'react';
import AdminShell from '@/components/AdminShell';
import FilterChips from '@/components/ui/FilterChips';
import StatCard from '@/components/ui/StatCard';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import { customersApiRequest, getCustomersApiUrl } from '@/lib/api';
import { useAdminRefreshTick } from '@/lib/adminAutoRefresh';

const STATUS_OPTIONS = [
  { value: 'placed', label: 'Pending approval' },
  { value: 'confirming', label: 'Confirming' },
  { value: 'out_for_delivery', label: 'Out for delivery' },
  { value: 'delivered', label: 'Delivered' },
  { value: 'cancelled', label: 'Cancelled' },
];

const FILTER_OPTIONS = [
  { value: 'all', label: 'All' },
  ...STATUS_OPTIONS,
];

function statusLabel(value) {
  return STATUS_OPTIONS.find((row) => row.value === value)?.label || value;
}

function formatDate(value) {
  if (!value) return 'Date unavailable';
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

export default function EnquiryOrdersPage() {
  const [orders, setOrders] = useState([]);
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(true);
  const [updatingId, setUpdatingId] = useState('');
  const [filter, setFilter] = useState('all');
  const [search, setSearch] = useState('');
  const refreshTick = useAdminRefreshTick();

  async function load() {
    setLoading(true);
    try {
      const result = await customersApiRequest('/api/admin/enquiry-orders');
      setOrders(result.data?.orders || []);
      setError('');
    } catch (err) {
      setError(
        `${err.message}. Start Customers Backend at ${getCustomersApiUrl()}.`
      );
      setOrders([]);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    load();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [refreshTick]);

  async function updateStatus(orderId, status) {
    setUpdatingId(orderId);
    setError('');
    try {
      await customersApiRequest(`/api/admin/enquiry-orders/${orderId}/status`, {
        method: 'PATCH',
        body: JSON.stringify({ status }),
      });
      await load();
    } catch (err) {
      setError(err.message || 'Failed to update status');
    } finally {
      setUpdatingId('');
    }
  }

  const counts = useMemo(
    () => ({
      pending: orders.filter((order) => order.status === 'placed').length,
      confirming: orders.filter((order) => order.status === 'confirming').length,
      outForDelivery: orders.filter(
        (order) => order.status === 'out_for_delivery'
      ).length,
      delivered: orders.filter((order) => order.status === 'delivered').length,
    }),
    [orders]
  );

  const visibleOrders = useMemo(() => {
    const query = search.trim().toLowerCase();
    return orders.filter((order) => {
      if (filter !== 'all' && order.status !== filter) return false;
      if (!query) return true;
      return [
        order.orderNumber,
        order.enquiryNumber,
        order.productName,
        order.customerName,
        order.customerMobile,
        order.market,
      ].some((value) => String(value || '').toLowerCase().includes(query));
    });
  }, [orders, filter, search]);

  return (
    <AdminShell>
      <div className="enquiry-orders-page">
        {error ? <div className="alert-inline alert-error">{error}</div> : null}

        <StaggeredEntrance index={0}>
          <div className="enquiry-orders-notice">
            <div className="enquiry-orders-notice-icon">?</div>
            <div>
              <strong>
                {counts.pending
                  ? `${counts.pending} order${counts.pending === 1 ? '' : 's'} awaiting approval`
                  : 'No enquiry orders need approval'}
              </strong>
              <p>
                Approve customer enquiry orders, then track them through confirming,
                dispatch and delivery.
              </p>
            </div>
          </div>
        </StaggeredEntrance>

        <StaggeredEntrance index={1}>
          <div className="enquiry-orders-summary">
            <StatCard
              label="Total orders"
              value={loading ? '…' : orders.length}
              icon="orders"
              accent="neon"
            />
            <StatCard
              label="Pending approval"
              value={loading ? '…' : counts.pending}
              icon="pending"
              accent="gold"
            />
            <StatCard
              label="Confirming"
              value={loading ? '…' : counts.confirming}
              icon="active"
              accent="mint"
            />
            <StatCard
              label="Out for delivery"
              value={loading ? '…' : counts.outForDelivery}
              icon="active"
              accent="neon"
            />
            <StatCard
              label="Delivered"
              value={loading ? '…' : counts.delivered}
              icon="products"
              accent="purple"
            />
          </div>
        </StaggeredEntrance>

        <StaggeredEntrance index={2}>
          <div className="enquiry-orders-toolbar">
            <FilterChips
              options={FILTER_OPTIONS}
              value={filter}
              onChange={setFilter}
            />
            <div className="enquiry-orders-search-wrap">
              <input
                className="input enquiry-orders-search"
                value={search}
                onChange={(event) => setSearch(event.target.value)}
                placeholder="Search order, product or customer"
              />
              <span>
                {loading
                  ? 'Loading…'
                  : `${visibleOrders.length} shown · ${orders.length} total`}
              </span>
            </div>
          </div>
        </StaggeredEntrance>

        <StaggeredEntrance index={3}>
          {loading ? (
            <div className="enquiry-orders-empty">Loading enquiry orders…</div>
          ) : orders.length === 0 ? (
            <div className="enquiry-orders-empty">No enquiry orders yet.</div>
          ) : visibleOrders.length === 0 ? (
            <div className="enquiry-orders-empty">
              No enquiry orders match this filter.
            </div>
          ) : (
            <div className="enquiry-orders-list">
              {visibleOrders.map((order) => {
                const busy = updatingId === order.id;
                return (
                  <article
                    className={`enquiry-order-card is-${order.status}`}
                    key={order.id}
                  >
                    <div className="enquiry-order-accent" />
                    <div className="enquiry-order-content">
                      <div className="enquiry-order-heading">
                        <div>
                          <span className="enquiry-order-kicker">
                            Enquiry order
                          </span>
                          <strong>{order.orderNumber}</strong>
                          <small>{formatDate(order.createdAt)}</small>
                        </div>
                        <span
                          className={`enquiry-order-status is-${order.status}`}
                        >
                          {statusLabel(order.status)}
                        </span>
                      </div>

                      <div className="enquiry-order-facts">
                        <div className="is-product">
                          <span>Product</span>
                          <strong>{order.productName || 'Unknown product'}</strong>
                          <small>
                            Enquiry {order.enquiryNumber || order.enquiryId || '—'}
                          </small>
                        </div>
                        <div>
                          <span>Customer</span>
                          <strong>{order.customerName || 'Customer'}</strong>
                          <small>{order.customerMobile || 'No mobile'}</small>
                        </div>
                        <div>
                          <span>Order value</span>
                          <strong>{formatMoney(order.lineTotal)}</strong>
                          <small>
                            {order.quantity || 0} × {formatMoney(order.price)}
                          </small>
                        </div>
                        <div>
                          <span>Market</span>
                          <strong>{order.market || '—'}</strong>
                          <small>{order.deliveryNote || 'No delivery note'}</small>
                        </div>
                      </div>
                    </div>

                    <div className="enquiry-order-actions">
                      {order.status === 'placed' ? (
                        <button
                          type="button"
                          className="btn btn-primary btn-compact"
                          disabled={busy}
                          onClick={() => updateStatus(order.id, 'confirming')}
                        >
                          {busy ? 'Approving…' : 'Approve order'}
                        </button>
                      ) : null}
                      <label>
                        <span>Update status</span>
                        <select
                          value={order.status}
                          disabled={busy}
                          onChange={(event) =>
                            updateStatus(order.id, event.target.value)
                          }
                        >
                          {STATUS_OPTIONS.map((status) => (
                            <option key={status.value} value={status.value}>
                              {status.label}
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
