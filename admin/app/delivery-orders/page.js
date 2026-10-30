'use client';

import { Fragment, Suspense, useEffect, useMemo, useState } from 'react';
import { useRouter, useSearchParams } from 'next/navigation';
import AdminShell from '@/components/AdminShell';
import PremiumButton from '@/components/ui/PremiumButton';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import {
  deliveryApiRequest,
  getDeliveryApiUrl,
} from '@/lib/api';
import { useAdminRefreshTick } from '@/lib/adminAutoRefresh';
import DeliveryProofViewer from '@/components/DeliveryProofViewer';
import DeliveryAttemptsPanel, {
  deliveryFailureReasonLabel,
} from '@/components/DeliveryAttemptsPanel';
import ClickableAddress from '@/components/ClickableAddress';

const STATUS_OPTIONS = [
  { value: 'all', label: 'All active' },
  { value: 'open_offers', label: 'Open offers' },
  { value: 'out_for_delivery', label: 'Out for delivery' },
  { value: 'confirming', label: 'Packing' },
  { value: 'delivered', label: 'Delivered' },
];

function statusLabel(status) {
  return String(status || '—').replaceAll('_', ' ');
}

function orderBadgeClass(status) {
  if (status === 'delivered') return 'badge badge-approved';
  if (status === 'out_for_delivery') return 'badge badge-pending';
  if (status === 'cancelled') return 'badge badge-rejected';
  return 'badge badge-pending';
}

function formatMoney(value) {
  return `₹${Number(value || 0).toLocaleString('en-IN')}`;
}

function vendorInfoFromOrder(order) {
  const shops = [];
  const seen = new Set();
  for (const item of order.items || []) {
    const key = String(item.vendorId || item.shopId || item.shopName || '');
    if (!key || seen.has(key)) continue;
    seen.add(key);
    shops.push({
      shopName: item.shopName || 'Shop',
      shopId: item.shopId || '',
    });
  }
  const shopLabel =
    shops.map((shop) => shop.shopName).filter(Boolean).join(', ') ||
    order.market ||
    '—';
  const address =
    order.vendorAddress ||
    [order.market, shops[0]?.shopId ? `Shop ${shops[0].shopId}` : '']
      .filter(Boolean)
      .join(' · ') ||
    '—';
  return {
    shopLabel,
    phone: order.vendorPhone || '—',
    address,
  };
}

function DeliveryOrdersContent() {
  const router = useRouter();
  const searchParams = useSearchParams();
  const [status, setStatus] = useState(searchParams.get('status') || 'all');
  const [search, setSearch] = useState(searchParams.get('q') || '');
  const [orders, setOrders] = useState([]);
  const [overview, setOverview] = useState(null);
  const [activeRiders, setActiveRiders] = useState([]);
  const [assignRiderId, setAssignRiderId] = useState({});
  const [openId, setOpenId] = useState('');
  const [error, setError] = useState('');
  const [message, setMessage] = useState('');
  const [loading, setLoading] = useState(true);
  const [actionId, setActionId] = useState('');
  const refreshTick = useAdminRefreshTick();

  function syncUrl(next) {
    const params = new URLSearchParams();
    if (next.status && next.status !== 'all') params.set('status', next.status);
    if (next.search.trim()) params.set('q', next.search.trim());
    const query = params.toString();
    router.replace(
      query ? `/delivery-orders?${query}` : '/delivery-orders',
      { scroll: false }
    );
  }

  const riderOptions = useMemo(
    () =>
      activeRiders.map((rider) => ({
        id: rider.id,
        label: `${rider.fullName} (${rider.phone})${
          rider.isOnline ? ' · online' : ''
        }`,
      })),
    [activeRiders]
  );

  async function load({ silent = false } = {}) {
    if (!silent) setLoading(true);
    try {
      const query =
        status === 'all'
          ? '?status=all&limit=100'
          : `?status=${status}&limit=100`;
      const [ordersResult, overviewResult, ridersResult] = await Promise.all([
        deliveryApiRequest(`/api/admin/delivery-orders${query}`),
        deliveryApiRequest('/api/admin/overview').catch(() => null),
        deliveryApiRequest('/api/admin/riders?status=active').catch(() => null),
      ]);
      setOrders(ordersResult.data?.orders || []);
      setOverview(overviewResult?.data || null);
      setActiveRiders(ridersResult?.data?.riders || []);
      setError('');
    } catch (err) {
      setError(
        `${err.message}. Start Delivery Backend at ${getDeliveryApiUrl()}.`
      );
      setOrders([]);
    } finally {
      if (!silent) setLoading(false);
    }
  }

  useEffect(() => {
    load();
    const timer = setInterval(() => {
      load({ silent: true });
    }, 8000);
    return () => clearInterval(timer);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [status, refreshTick]);

  async function assign(orderId) {
    const riderId = assignRiderId[orderId];
    if (!riderId) {
      setError('Select a rider before assigning.');
      return;
    }
    setActionId(orderId);
    setError('');
    setMessage('');
    try {
      await deliveryApiRequest(`/api/admin/delivery-orders/${orderId}/assign`, {
        method: 'POST',
        body: JSON.stringify({ riderId }),
      });
      setMessage('Order assigned to rider.');
      await load();
    } catch (err) {
      setError(err.message);
    } finally {
      setActionId('');
    }
  }

  async function unassign(orderId) {
    setActionId(orderId);
    setError('');
    setMessage('');
    try {
      await deliveryApiRequest(
        `/api/admin/delivery-orders/${orderId}/unassign`,
        {
          method: 'POST',
          body: JSON.stringify({ reopenOffer: true }),
        }
      );
      setMessage('Rider unassigned — offer reopened.');
      await load();
    } catch (err) {
      setError(err.message);
    } finally {
      setActionId('');
    }
  }

  async function openOffer(orderId) {
    setActionId(orderId);
    setError('');
    setMessage('');
    try {
      await deliveryApiRequest(
        `/api/admin/delivery-orders/${orderId}/open-offer`,
        { method: 'POST' }
      );
      setMessage('Order opened for online riders.');
      await load();
    } catch (err) {
      setError(err.message);
    } finally {
      setActionId('');
    }
  }

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    if (!q) return orders;
    return orders.filter((order) => {
      return (
        order.orderNumber?.toLowerCase().includes(q) ||
        order.customerName?.toLowerCase().includes(q) ||
        order.customerMobile?.includes(q) ||
        order.deliveryAddress?.toLowerCase().includes(q) ||
        order.assignedRiderName?.toLowerCase().includes(q) ||
        order.market?.toLowerCase().includes(q)
      );
    });
  }, [orders, search]);

  const summary = useMemo(() => {
    return {
      total: filtered.length,
      openOffers: filtered.filter(
        (o) => o.deliveryOfferOpen && !o.assignedRiderId
      ).length,
      outForDelivery: filtered.filter((o) => o.status === 'out_for_delivery')
        .length,
      delivered: filtered.filter((o) => o.status === 'delivered').length,
    };
  }, [filtered]);

  return (
    <div className="vendor-manage-page">
      {error ? <div className="alert-inline alert-error">{error}</div> : null}
      {message ? <div className="alert-inline alert-success">{message}</div> : null}

      <StaggeredEntrance index={0}>
        <div className="vendor-manage-summary">
          <div className="vendor-manage-summary-card is-primary">
            <span>Showing</span>
            <strong>{loading ? '…' : summary.total}</strong>
          </div>
          <div className="vendor-manage-summary-card">
            <span>Open offers</span>
            <strong>
              {loading ? '…' : overview?.openOffers ?? summary.openOffers}
            </strong>
          </div>
          <div className="vendor-manage-summary-card">
            <span>Out for delivery</span>
            <strong>
              {loading
                ? '…'
                : overview?.outForDelivery ?? summary.outForDelivery}
            </strong>
          </div>
          <div className="vendor-manage-summary-card">
            <span>Online riders</span>
            <strong>{loading ? '…' : overview?.onlineRiders ?? '—'}</strong>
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
              placeholder="Order, customer, rider, address…"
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
              : `${summary.total} order${summary.total === 1 ? '' : 's'}`}
          </div>
          <PremiumButton
            label={loading ? 'Refreshing...' : 'Refresh'}
            variant="ghost"
            showArrow={false}
            compact
            disabled={loading}
            onClick={() => load()}
          />
        </div>
      </StaggeredEntrance>

      <StaggeredEntrance index={2}>
        <div className="table-card vendor-manage-table-wrap">
          <table className="data-table vendor-manage-table">
            <thead>
              <tr>
                <th>Order</th>
                <th>Customer</th>
                <th>Address</th>
                <th>Total</th>
                <th>Rider</th>
                <th>Status</th>
                <th />
              </tr>
            </thead>
            <tbody>
              {loading ? (
                <tr>
                  <td colSpan={7}>Loading delivery orders…</td>
                </tr>
              ) : filtered.length === 0 ? (
                <tr>
                  <td colSpan={7}>No orders match these filters.</td>
                </tr>
              ) : (
                filtered.map((order) => {
                  const id = order.id || order._id;
                  const open = openId === id;
                  const closed =
                    order.status === 'delivered' ||
                    order.status === 'cancelled';
                  const vendorInfo = vendorInfoFromOrder(order);
                  return (
                    <Fragment key={id}>
                      <tr>
                        <td>
                          <strong className="vendor-manage-name">
                            {order.orderNumber}
                          </strong>
                          <span className="vendor-manage-sub">
                            {order.market || '—'} · {order.itemCount || 0} items
                            {order.deliveryOfferOpen ? ' · offer open' : ''}
                          </span>
                        </td>
                        <td>
                          <span className="vendor-manage-name">
                            {order.customerName || '—'}
                          </span>
                          <span className="vendor-manage-sub">
                            {order.customerMobile || '—'}
                          </span>
                        </td>
                        <td>
                          <span className="vendor-manage-name delivery-order-address">
                            <ClickableAddress address={order.deliveryAddress} showIcon={false} />
                          </span>
                        </td>
                        <td>
                          <span className="vendor-manage-name">
                            {formatMoney(order.totalAmount ?? order.subtotal)}
                          </span>
                          {order.doorPayment?.method ? (
                            <span className="vendor-manage-sub">
                              {order.doorPayment.method === 'cash'
                                ? 'Cash collected'
                                : 'UPI collected'}
                            </span>
                          ) : null}
                        </td>
                        <td>
                          <span className="vendor-manage-name">
                            {order.assignedRiderName || 'Unassigned'}
                          </span>
                          {order.riderPickedAt ? (
                            <span className="vendor-manage-sub">Picked</span>
                          ) : null}
                          {(order.deliveryAttempts?.length > 0 ||
                            order.lastDeliveryFailureReason) && (
                            <span className="vendor-manage-sub delivery-attempt-flag">
                              Unable ·{' '}
                              {deliveryFailureReasonLabel(
                                order.lastDeliveryFailureReason ||
                                  order.deliveryAttempts?.[
                                    order.deliveryAttempts.length - 1
                                  ]?.reason
                              )}
                              {order.deliveryAttempts?.length > 1
                                ? ` (${order.deliveryAttempts.length})`
                                : ''}
                            </span>
                          )}
                        </td>
                        <td>
                          <span className={orderBadgeClass(order.status)}>
                            {statusLabel(order.status)}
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
                        </td>
                      </tr>
                      {open ? (
                        <tr className="vendor-manage-detail-row">
                          <td colSpan={7}>
                            <div className="vendor-manage-detail">
                              <div>
                                <strong>Order</strong>
                                <p>{order.orderNumber}</p>
                              </div>
                              <div>
                                <strong>Customer</strong>
                                <p>
                                  {order.customerName || '—'}
                                  {order.customerMobile
                                    ? ` · ${order.customerMobile}`
                                    : ''}
                                </p>
                              </div>
                              <div>
                                <strong>Customer address</strong>
                                <p>
                                  <ClickableAddress address={order.deliveryAddress} />
                                </p>
                              </div>
                              <div>
                                <strong>Items</strong>
                                <p>{order.itemCount || 0}</p>
                              </div>
                              <div>
                                <strong>Vendor</strong>
                                <p>{vendorInfo.shopLabel}</p>
                              </div>
                              <div>
                                <strong>Vendor contact</strong>
                                <p>{vendorInfo.phone}</p>
                              </div>
                              <div className="vendor-manage-detail-wide">
                                <strong>Vendor address</strong>
                                <p>{vendorInfo.address}</p>
                              </div>
                              <div>
                                <strong>Payment</strong>
                                <p>
                                  {order.paymentMethod || '—'} ·{' '}
                                  {order.paymentStatus || '—'}
                                </p>
                              </div>
                              <div>
                                <strong>Rider</strong>
                                <p>
                                  {order.assignedRiderName || 'Unassigned'}
                                  {order.assignedRiderPhone
                                    ? ` · ${order.assignedRiderPhone}`
                                    : ''}
                                </p>
                              </div>
                              <div>
                                <strong>Total</strong>
                                <p>
                                  {formatMoney(
                                    order.totalAmount ?? order.subtotal
                                  )}
                                </p>
                              </div>

                              {order.deliveryProof?.imageUrl ||
                              order.doorPayment?.proofImageUrl ||
                              order.status === 'delivered' ? (
                                <div className="vendor-manage-detail-wide">
                                  <strong>Delivery proofs</strong>
                                  <div style={{ marginTop: 8 }}>
                                    <DeliveryProofViewer order={order} />
                                  </div>
                                </div>
                              ) : null}

                              {(order.deliveryAttempts?.length > 0 ||
                                order.lastDeliveryFailureReason) && (
                                <div className="vendor-manage-detail-wide">
                                  <DeliveryAttemptsPanel order={order} />
                                </div>
                              )}

                              <div className="vendor-manage-detail-wide">
                                <strong>Actions</strong>
                                {closed ? (
                                  <p className="muted">
                                    Closed order — no assignment actions.
                                  </p>
                                ) : (
                                  <div className="delivery-order-actions">
                                    {!order.assignedRiderId ? (
                                      <>
                                        <select
                                          className="input"
                                          value={assignRiderId[id] || ''}
                                          onChange={(e) =>
                                            setAssignRiderId((prev) => ({
                                              ...prev,
                                              [id]: e.target.value,
                                            }))
                                          }
                                        >
                                          <option value="">
                                            Assign rider…
                                          </option>
                                          {riderOptions.map((rider) => (
                                            <option
                                              key={rider.id}
                                              value={rider.id}
                                            >
                                              {rider.label}
                                            </option>
                                          ))}
                                        </select>
                                        <PremiumButton
                                          label={
                                            actionId === id
                                              ? 'Working…'
                                              : 'Assign'
                                          }
                                          compact
                                          disabled={!!actionId}
                                          loading={actionId === id}
                                          onClick={() => assign(id)}
                                        />
                                        {!order.deliveryOfferOpen ? (
                                          <PremiumButton
                                            label="Open offer"
                                            compact
                                            showArrow={false}
                                            disabled={!!actionId}
                                            onClick={() => openOffer(id)}
                                          />
                                        ) : (
                                          <span className="badge badge-pending">
                                            Offer open
                                          </span>
                                        )}
                                      </>
                                    ) : (
                                      <PremiumButton
                                        label="Unassign rider"
                                        variant="danger"
                                        compact
                                        showArrow={false}
                                        disabled={!!actionId}
                                        loading={actionId === id}
                                        onClick={() => unassign(id)}
                                      />
                                    )}
                                  </div>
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

export default function DeliveryOrdersPage() {
  return (
    <AdminShell>
      <Suspense fallback={null}>
        <DeliveryOrdersContent />
      </Suspense>
    </AdminShell>
  );
}
