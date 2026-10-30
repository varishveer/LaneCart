'use client';

import { useEffect, useMemo, useState } from 'react';
import Link from 'next/link';
import AdminShell from '@/components/AdminShell';
import FilterChips from '@/components/ui/FilterChips';
import StatCard from '@/components/ui/StatCard';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import {
  customersApiRequest,
  getCustomersApiUrl,
  resolveCustomerMediaUrl,
  resolveMediaUrl,
} from '@/lib/api';
import DeliveryProofViewer from '@/components/DeliveryProofViewer';
import DeliveryAttemptsPanel, {
  deliveryFailureReasonLabel,
} from '@/components/DeliveryAttemptsPanel';
import ClickableAddress from '@/components/ClickableAddress';

const STATUS_OPTIONS = [
  'placed',
  'confirming',
  'out_for_delivery',
  'delivered',
  'cancelled',
];

const PAYMENT_OPTIONS = ['pending', 'paid', 'failed', 'cod'];

const STATUS_FILTER_OPTIONS = [
  { value: 'all', label: 'All' },
  { value: 'needs_action', label: 'Needs action' },
  { value: 'placed', label: 'Placed' },
  { value: 'confirming', label: 'Confirming' },
  { value: 'out_for_delivery', label: 'Out for delivery' },
  { value: 'delivered', label: 'Delivered' },
  { value: 'cancelled', label: 'Cancelled' },
];

const PAYMENT_FILTER_OPTIONS = [
  { value: 'all', label: 'All payments' },
  { value: 'cod', label: 'COD' },
  { value: 'upi', label: 'UPI' },
  { value: 'upi_pending', label: 'UPI pending' },
];

const SORT_OPTIONS = [
  { value: 'newest', label: 'Newest first' },
  { value: 'oldest', label: 'Oldest first' },
  { value: 'amount_high', label: 'Amount: high → low' },
  { value: 'amount_low', label: 'Amount: low → high' },
];

function statusLabel(status) {
  return String(status || 'placed').replaceAll('_', ' ');
}

function orderNeedsAction(order) {
  if (order.status === 'cancelled' || order.status === 'delivered') return false;
  if (order.paymentMethod === 'upi' && order.paymentStatus === 'pending') return true;
  return order.status === 'placed';
}

function orderAmount(order) {
  return Number(order.totalAmount ?? order.subtotal ?? 0);
}

function orderTime(order) {
  return new Date(order.createdAt || 0).getTime();
}

function digitsOnly(value) {
  return String(value || '').replace(/\D/g, '');
}

function whatsappUrl(mobile, text) {
  const digits = digitsOnly(mobile);
  if (digits.length < 10) return null;
  const phone = digits.length === 10 ? `91${digits}` : digits;
  return `https://wa.me/${phone}?text=${encodeURIComponent(text)}`;
}

function telUrl(mobile) {
  const digits = digitsOnly(mobile);
  if (digits.length < 10) return null;
  const phone = digits.length === 10 ? `+91${digits}` : `+${digits}`;
  return `tel:${phone}`;
}

function uniqueShops(order) {
  const names = [];
  const seen = new Set();
  for (const item of order.items || []) {
    const name = String(item.shopName || '').trim() || 'Shop';
    const key = name.toLowerCase();
    if (seen.has(key)) continue;
    seen.add(key);
    names.push(name);
  }
  return names;
}

function groupOrderVendors(order) {
  const map = new Map();
  for (const item of order.items || []) {
    const vendorId = String(item.vendorId || '').trim();
    if (!vendorId) continue;
    if (!map.has(vendorId)) {
      map.set(vendorId, {
        vendorId,
        shopId: String(item.shopId || '').trim(),
        shopName: String(item.shopName || 'Shop').trim() || 'Shop',
        items: [],
        subtotalInr: 0,
      });
    }
    const row = map.get(vendorId);
    row.items.push(item);
    row.subtotalInr += Number(item.lineTotal) || 0;
  }

  const dispatchMap = Object.fromEntries(
    (order.vendorDispatches || []).map((row) => [row.vendorId, row])
  );

  return [...map.values()].map((row) => {
    const dispatch = dispatchMap[row.vendorId];
    return {
      ...row,
      subtotalInr: Math.round(row.subtotalInr),
      dispatchStatus: dispatch?.status || 'pending',
      sentAt: dispatch?.sentAt || null,
    };
  });
}

function canSendOrderToVendor(order) {
  if (order.status === 'cancelled' || order.status === 'delivered') {
    return false;
  }
  if (order.paymentMethod === 'upi' && order.paymentStatus === 'pending') {
    return false;
  }
  return groupOrderVendors(order).some(
    (vendor) => vendor.dispatchStatus !== 'sent' && vendor.dispatchStatus !== 'acknowledged'
  );
}

function nextStepForOrder(order) {
  const status = order.status || 'placed';
  const pay = order.paymentStatus || '';
  const method = order.paymentMethod || '';

  if (status === 'cancelled') {
    return {
      tone: 'muted',
      text: 'Cancelled — no further action. Stock restored for tracked items.',
    };
  }
  if (status === 'delivered') {
    return {
      tone: 'ok',
      text: order.deliveryProof?.imageUrl
        ? 'Delivered with proof photo + location.'
        : 'Delivered — done.',
    };
  }
  if (method === 'upi' && pay === 'pending') {
    if (status !== 'placed') {
      return {
        tone: 'warn',
        text: 'Payment still unverified — do not advance fulfillment until Paid / Failed. Verify in UPI payments or Pay status here.',
      };
    }
    return {
      tone: 'warn',
      text: 'Next: verify UPI in bank / UPI payments tab → mark Paid (or Failed to cancel), then inform shop(s).',
    };
  }
  if (method === 'upi' && pay === 'paid' && status === 'placed') {
    return {
      tone: 'info',
      text: 'UPI verified. Next: Send to vendor → vendor packs (confirming) → out_for_delivery opens rider pool.',
    };
  }
  if (status === 'placed') {
    return {
      tone: 'warn',
      text:
        method === 'cod'
          ? 'COD order. Next: Send to vendor → vendor packs → out_for_delivery for riders.'
          : 'Next: Send to vendor → confirming → out_for_delivery for Delivery app.',
    };
  }
  if (status === 'confirming') {
    if (order.assignedRiderName || order.assignedRiderId) {
      return {
        tone: 'info',
        text: order.riderPickedAt
          ? `Rider ${order.assignedRiderName || ''} picked — heading to drop.`
          : `Assigned to rider ${order.assignedRiderName || ''} — waiting for pickup mark.`,
      };
    }
    return {
      tone: 'info',
      text: 'Packing in progress. When ready, set out_for_delivery to open the rider offer pool.',
    };
  }
  if (status === 'out_for_delivery') {
    return {
      tone: 'info',
      text: order.riderPickedAt
        ? method === 'cod'
          ? 'Rider picked. Next: drop + proof photo. Collect COD on delivery.'
          : 'Rider picked. Next: drop + delivery proof photo.'
        : method === 'cod'
          ? 'Out for delivery. Collect COD cash on delivery.'
          : 'Out for delivery — waiting for rider drop + proof.',
    };
  }
  return {
    tone: 'info',
    text: 'Follow ops playbook if unsure.',
  };
}

export default function CartOrdersPage() {
  const [orders, setOrders] = useState([]);
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(true);
  const [updatingId, setUpdatingId] = useState('');
  const [statusFilter, setStatusFilter] = useState('all');
  const [paymentFilter, setPaymentFilter] = useState('all');
  const [sortBy, setSortBy] = useState('newest');
  const [openOrderId, setOpenOrderId] = useState('');

  async function loadOrders({ silent = false } = {}) {
    if (!silent) setLoading(true);
    try {
      const result = await customersApiRequest('/api/admin/cart-orders');
      setOrders(result.data?.orders || []);
      setError('');
    } catch (err) {
      setError(
        `${err.message}. Start Customers Backend at ${getCustomersApiUrl()}.`
      );
      setOrders([]);
    } finally {
      if (!silent) setLoading(false);
    }
  }

  useEffect(() => {
    loadOrders();
    const timer = setInterval(() => {
      loadOrders({ silent: true });
    }, 5000);
    return () => clearInterval(timer);
  }, []);

  async function updateStatus(orderId, status) {
    let cancelReason;
    if (status === 'cancelled') {
      const note = window.prompt(
        'Cancel reason shown to customer:',
        'Order cancelled by Lane Cart.'
      );
      if (note === null) return;
      cancelReason = note.trim();
    }
    setUpdatingId(orderId);
    try {
      await customersApiRequest(`/api/admin/cart-orders/${orderId}/status`, {
        method: 'PATCH',
        body: JSON.stringify({
          status,
          ...(cancelReason ? { cancelReason } : {}),
        }),
      });
      await loadOrders();
    } catch (err) {
      setError(err.message || 'Failed to update status');
    } finally {
      setUpdatingId('');
    }
  }

  async function sendToVendor(orderId, vendorId, order) {
    const vendor = groupOrderVendors(order).find((row) => row.vendorId === vendorId);
    if (!vendor) return;

    if (
      order.paymentMethod === 'upi' &&
      order.paymentStatus === 'pending'
    ) {
      setError('Verify UPI payment before sending to vendor.');
      return;
    }

    const ok = window.confirm(
      `Send order ${order.orderNumber} to ${vendor.shopName}? Vendor will see it in their app immediately.`
    );
    if (!ok) return;

    setUpdatingId(`send-${orderId}-${vendorId}`);
    try {
      await customersApiRequest(
        `/api/admin/cart-orders/${orderId}/send-to-vendor`,
        {
          method: 'POST',
          body: JSON.stringify({ vendorIds: [vendorId], channel: 'in_app' }),
        }
      );
      await loadOrders();
      setError('');
    } catch (err) {
      setError(err.message || 'Failed to send order to vendor');
    } finally {
      setUpdatingId('');
    }
  }

  async function sendToAllVendors(order) {
    const pending = groupOrderVendors(order).filter(
      (vendor) =>
        vendor.dispatchStatus !== 'sent' &&
        vendor.dispatchStatus !== 'acknowledged'
    );
    if (!pending.length) return;

    if (
      order.paymentMethod === 'upi' &&
      order.paymentStatus === 'pending'
    ) {
      setError('Verify UPI payment before sending to vendor.');
      return;
    }

    const ok = window.confirm(
      `Send order ${order.orderNumber} to ${pending.length} shop(s)?`
    );
    if (!ok) return;

    setUpdatingId(`send-all-${order.id}`);
    try {
      await customersApiRequest(
        `/api/admin/cart-orders/${order.id}/send-to-vendor`,
        {
          method: 'POST',
          body: JSON.stringify({
            vendorIds: pending.map((vendor) => vendor.vendorId),
            channel: 'in_app',
          }),
        }
      );
      await loadOrders();
      setError('');
    } catch (err) {
      setError(err.message || 'Failed to send order to vendors');
    } finally {
      setUpdatingId('');
    }
  }

  async function updatePayment(orderId, paymentStatus) {
    let cancelReason;
    if (paymentStatus === 'failed') {
      const note = window.prompt(
        'Payment failed — order will auto-cancel. Optional note for customer:',
        'Payment could not be verified. Order has been cancelled by Lane Cart.'
      );
      if (note === null) return;
      cancelReason = note.trim();
    }
    setUpdatingId(`pay-${orderId}`);
    try {
      await customersApiRequest(`/api/admin/cart-orders/${orderId}/payment`, {
        method: 'PATCH',
        body: JSON.stringify({
          paymentStatus,
          ...(cancelReason ? { cancelReason } : {}),
        }),
      });
      await loadOrders();
    } catch (err) {
      setError(err.message || 'Failed to update payment');
    } finally {
      setUpdatingId('');
    }
  }

  const placed = orders.filter((o) => o.status === 'placed').length;
  const confirming = orders.filter((o) => o.status === 'confirming').length;
  const delivered = orders.filter((o) => o.status === 'delivered').length;
  const needsAction = orders.filter((o) => orderNeedsAction(o)).length;

  const visibleOrders = useMemo(() => {
    let rows = [...orders];

    if (statusFilter === 'needs_action') {
      rows = rows.filter((order) => orderNeedsAction(order));
    } else if (statusFilter !== 'all') {
      rows = rows.filter((order) => order.status === statusFilter);
    }

    if (paymentFilter === 'cod') {
      rows = rows.filter((order) => order.paymentMethod === 'cod');
    } else if (paymentFilter === 'upi') {
      rows = rows.filter((order) => order.paymentMethod === 'upi');
    } else if (paymentFilter === 'upi_pending') {
      rows = rows.filter(
        (order) =>
          order.paymentMethod === 'upi' && order.paymentStatus === 'pending'
      );
    }

    rows.sort((a, b) => {
      if (sortBy === 'oldest') return orderTime(a) - orderTime(b);
      if (sortBy === 'amount_high') return orderAmount(b) - orderAmount(a);
      if (sortBy === 'amount_low') return orderAmount(a) - orderAmount(b);
      return orderTime(b) - orderTime(a);
    });

    return rows;
  }, [orders, statusFilter, paymentFilter, sortBy]);

  return (
    <AdminShell>
      <div className="cart-orders-page">
        {error ? <div className="alert-inline alert-error">{error}</div> : null}

        <StaggeredEntrance index={0}>
          <div className="cart-orders-notice">
            <div className="cart-orders-notice-icon">!</div>
            <div>
              <strong>
                {needsAction
                  ? `${needsAction} order(s) need admin action`
                  : 'All orders are up to date'}
              </strong>
              <p>
                Verify payment, send orders to vendors and track delivery progress.
                See the <Link href="/ops-playbook">ops playbook</Link> for the full flow.
              </p>
            </div>
          </div>
        </StaggeredEntrance>

        <StaggeredEntrance index={1}>
          <div className="cart-orders-summary-grid">
          <StatCard
            label="Total orders"
            value={loading ? '…' : orders.length}
            icon="orders"
            accent="neon"
          />
          <StatCard
            label="Needs action"
            value={loading ? '…' : needsAction}
            icon="pending"
            accent="gold"
          />
          <StatCard
            label="New / placed"
            value={loading ? '…' : placed}
            icon="pending"
            accent="gold"
          />
          <StatCard
            label="Confirming"
            value={loading ? '…' : confirming}
            icon="active"
            accent="mint"
          />
          <StatCard
            label="Delivered"
            value={loading ? '…' : delivered}
            icon="products"
            accent="purple"
          />
          </div>
        </StaggeredEntrance>

        <StaggeredEntrance index={2}>
          <div className="cart-orders-toolbar">
          <div className="filter-bar" style={{ margin: 0, flex: 1 }}>
            <FilterChips
              options={STATUS_FILTER_OPTIONS}
              value={statusFilter}
              onChange={setStatusFilter}
            />
          </div>
          <div className="cart-orders-toolbar-controls">
            <label>
              <span>Payment</span>
              <select
                value={paymentFilter}
                onChange={(e) => setPaymentFilter(e.target.value)}
              >
                {PAYMENT_FILTER_OPTIONS.map((option) => (
                  <option key={option.value} value={option.value}>
                    {option.label}
                  </option>
                ))}
              </select>
            </label>
            <label>
              <span>Sort</span>
              <select
                value={sortBy}
                onChange={(e) => setSortBy(e.target.value)}
              >
                {SORT_OPTIONS.map((option) => (
                  <option key={option.value} value={option.value}>
                    {option.label}
                  </option>
                ))}
              </select>
            </label>
            <div className="cart-orders-toolbar-meta">
              {loading
                ? 'Loading…'
                : `${visibleOrders.length} shown${
                    visibleOrders.length !== orders.length
                      ? ` · ${orders.length} total`
                      : ''
                  }`}
            </div>
          </div>
          </div>
        </StaggeredEntrance>

        <StaggeredEntrance index={3}>
        {loading ? (
          <div className="cart-orders-empty">Loading cart orders…</div>
        ) : orders.length === 0 ? (
          <div className="cart-orders-empty">
            No cart orders yet. When customers tap Place order, they appear here.
          </div>
        ) : visibleOrders.length === 0 ? (
          <div className="cart-orders-empty">
            No orders match this filter. Try another status, payment, or sort.
          </div>
        ) : (
          <div className="cart-orders-list">
            {visibleOrders.map((order) => {
              const step = nextStepForOrder(order);
              const shops = uniqueShops(order);
              const vendors = groupOrderVendors(order);
              const pendingVendorCount = vendors.filter(
                (vendor) =>
                  vendor.dispatchStatus !== 'sent' &&
                  vendor.dispatchStatus !== 'acknowledged'
              ).length;
              const callHref = telUrl(order.customerMobile);
              const waHref = whatsappUrl(
                order.customerMobile,
                `Hi ${order.customerName || 'there'}, this is Lane Cart regarding order ${order.orderNumber}.`
              );
              const isOpen = openOrderId === order.id;

              return (
                <div
                  key={order.id}
                  className={`cart-order-card${isOpen ? ' is-open' : ''}`}
                >
                  <div
                    className={`cart-order-next-step is-${step.tone}`}
                  >
                    {step.text}
                  </div>

                  <div
                    className="cart-order-main"
                  >
                    <div className="cart-order-overview">
                      <div className="cart-order-title-line">
                        <div>
                          <span className="cart-order-eyebrow">Order</span>
                          <strong className="cart-order-number">{order.orderNumber}</strong>
                        </div>
                        <div style={{ display: 'flex', gap: 6, flexWrap: 'wrap', justifyContent: 'flex-end' }}>
                          {(order.deliveryAttempts?.length > 0 ||
                            order.lastDeliveryFailureReason) && (
                            <span className="badge badge-rejected" title="Rider marked unable to deliver">
                              Unable ·{' '}
                              {deliveryFailureReasonLabel(
                                order.lastDeliveryFailureReason ||
                                  order.deliveryAttempts?.[
                                    order.deliveryAttempts.length - 1
                                  ]?.reason
                              )}
                            </span>
                          )}
                          <span className={`badge badge-${order.status}`}>
                            {statusLabel(order.status)}
                          </span>
                        </div>
                      </div>

                      <div className="cart-order-facts">
                        <div>
                          <span>Customer</span>
                          <strong>{order.customerName || '—'}</strong>
                          <small>{order.customerMobile || 'No mobile'}</small>
                        </div>
                        <div>
                          <span>Order value</span>
                          <strong>₹{order.totalAmount ?? order.subtotal ?? 0}</strong>
                          <small>{order.itemCount || 0} items · {order.market || 'No market'}</small>
                        </div>
                        <div>
                          <span>Payment</span>
                          <strong>{String(order.paymentMethod || '—').toUpperCase()}</strong>
                          <small>{statusLabel(order.paymentStatus || 'pending')}</small>
                        </div>
                        <div>
                          <span>Shops</span>
                          <strong>{shops.length || 0}</strong>
                          <small>{shops.join(', ') || '—'}</small>
                        </div>
                      </div>

                      {order.deliveryAddress ? (
                        <div className="cart-order-address">
                          <span>Delivery</span>
                          <ClickableAddress address={order.deliveryAddress} />
                        </div>
                      ) : null}

                      {vendors.length ? (
                        <div
                          className="cart-order-vendors cart-order-detail-only"
                          style={{
                            marginTop: 12,
                            padding: '10px 12px',
                            borderRadius: 10,
                            background: 'rgba(59, 130, 246, 0.08)',
                            border: '1px solid rgba(59, 130, 246, 0.18)',
                          }}
                        >
                          <div
                            style={{
                              display: 'flex',
                              flexWrap: 'wrap',
                              gap: 8,
                              alignItems: 'center',
                              justifyContent: 'space-between',
                              marginBottom: 10,
                            }}
                          >
                            <div style={{ fontWeight: 700, fontSize: 13 }}>
                              Vendor dispatch
                            </div>
                            {pendingVendorCount > 1 ? (
                              <button
                                type="button"
                                className="btn btn-primary btn-compact"
                                disabled={
                                  updatingId === `send-all-${order.id}` ||
                                  !canSendOrderToVendor(order)
                                }
                                onClick={() => sendToAllVendors(order)}
                              >
                                {updatingId === `send-all-${order.id}`
                                  ? 'Sending…'
                                  : `Send to all (${pendingVendorCount})`}
                              </button>
                            ) : null}
                          </div>

                          <div style={{ display: 'grid', gap: 8 }}>
                            {vendors.map((vendor) => {
                              const sent =
                                vendor.dispatchStatus === 'sent' ||
                                vendor.dispatchStatus === 'acknowledged';
                              const busy =
                                updatingId === `send-${order.id}-${vendor.vendorId}`;
                              return (
                                <div
                                  key={vendor.vendorId}
                                  style={{
                                    display: 'flex',
                                    flexWrap: 'wrap',
                                    gap: 10,
                                    alignItems: 'center',
                                    justifyContent: 'space-between',
                                    padding: '8px 10px',
                                    borderRadius: 8,
                                    background: 'rgba(0,0,0,0.18)',
                                  }}
                                >
                                  <div style={{ minWidth: 0 }}>
                                    <div style={{ fontWeight: 650, fontSize: 13 }}>
                                      {vendor.shopName}
                                    </div>
                                    <div style={{ fontSize: 11, opacity: 0.72 }}>
                                      {vendor.items.length} product(s) · ₹
                                      {vendor.subtotalInr}
                                      {vendor.shopId ? ` · ${vendor.shopId}` : ''}
                                    </div>
                                    <div style={{ fontSize: 11, opacity: 0.55 }}>
                                      Vendor ID: {vendor.vendorId}
                                    </div>
                                  </div>
                                  <div
                                    style={{
                                      display: 'flex',
                                      flexWrap: 'wrap',
                                      gap: 8,
                                      alignItems: 'center',
                                    }}
                                  >
                                    <span
                                      style={{
                                        fontSize: 11,
                                        fontWeight: 700,
                                        padding: '4px 8px',
                                        borderRadius: 999,
                                        background: sent
                                          ? 'rgba(34, 197, 94, 0.15)'
                                          : 'rgba(245, 158, 11, 0.15)',
                                        color: sent ? '#86efac' : '#fcd34d',
                                      }}
                                    >
                                      {sent
                                        ? vendor.dispatchStatus === 'acknowledged'
                                          ? 'Acknowledged'
                                          : vendor.sentAt
                                            ? `Sent ${new Date(vendor.sentAt).toLocaleString()}`
                                            : 'Sent'
                                        : 'Pending send'}
                                    </span>
                                    {!sent ? (
                                      <button
                                        type="button"
                                        className="btn btn-primary btn-compact"
                                        disabled={
                                          busy || !canSendOrderToVendor(order)
                                        }
                                        onClick={() =>
                                          sendToVendor(
                                            order.id,
                                            vendor.vendorId,
                                            order
                                          )
                                        }
                                      >
                                        {busy ? 'Sending…' : 'Send to vendor'}
                                      </button>
                                    ) : null}
                                    <Link
                                      href={`/vendors/${vendor.vendorId}`}
                                      className="btn btn-ghost btn-compact"
                                    >
                                      Open shop
                                    </Link>
                                  </div>
                                </div>
                              );
                            })}
                          </div>
                        </div>
                      ) : null}

                      <div className="cart-order-timeline cart-order-detail-only">
                        {order.createdAt
                          ? new Date(order.createdAt).toLocaleString()
                          : ''}
                        {order.statusTimestamps?.packingAt
                          ? ` · packed ${new Date(order.statusTimestamps.packingAt).toLocaleString()}`
                          : ''}
                        {order.statusTimestamps?.outForDeliveryAt
                          ? ` · OFD ${new Date(order.statusTimestamps.outForDeliveryAt).toLocaleString()}`
                          : ''}
                        {order.statusTimestamps?.deliveredAt
                          ? ` · delivered ${new Date(order.statusTimestamps.deliveredAt).toLocaleString()}`
                          : ''}
                        {order.statusUpdatedBy?.role
                          ? ` · by ${order.statusUpdatedBy.role}${order.statusUpdatedBy.name ? ` (${order.statusUpdatedBy.name})` : ''}`
                          : ''}
                      </div>
                      {(order.assignedRiderName ||
                        order.assignedRiderId ||
                        order.riderPickedAt ||
                        order.deliveryProof?.imageUrl) && (
                        <div
                          className="cart-order-rider cart-order-detail-only"
                          style={{
                            marginTop: 10,
                            padding: '10px 12px',
                            borderRadius: 10,
                            background: 'rgba(0, 194, 255, 0.08)',
                            border: '1px solid rgba(0, 194, 255, 0.22)',
                            fontSize: 12,
                            lineHeight: 1.45,
                          }}
                        >
                          <div style={{ fontWeight: 700, marginBottom: 4 }}>
                            Rider delivery
                          </div>
                          {order.assignedRiderName || order.assignedRiderId ? (
                            <div>
                              Assigned:{' '}
                              <strong>
                                {order.assignedRiderName || order.assignedRiderId}
                              </strong>
                              {order.riderAcceptedAt
                                ? ` · accepted ${new Date(order.riderAcceptedAt).toLocaleString()}`
                                : ''}
                            </div>
                          ) : null}
                          {order.riderPickedAt ? (
                            <div style={{ marginTop: 4 }}>
                              Picked:{' '}
                              <strong>
                                {new Date(order.riderPickedAt).toLocaleString()}
                              </strong>
                            </div>
                          ) : order.assignedRiderId ? (
                            <div style={{ marginTop: 4, opacity: 0.75 }}>
                              Waiting for rider to mark order picked
                            </div>
                          ) : null}
                          {order.doorPayment?.collectedAt ? (
                            <div style={{ marginTop: 4 }}>
                              Door payment:{' '}
                              <strong>
                                {order.doorPayment.method === 'cash'
                                  ? 'Cash collected'
                                  : order.doorPayment.method === 'online'
                                    ? 'Online paid'
                                    : 'Collected'}
                              </strong>
                              {` · ${new Date(order.doorPayment.collectedAt).toLocaleString()}`}
                            </div>
                          ) : order.status === 'delivered' ? (
                            <div style={{ marginTop: 4, opacity: 0.75 }}>
                              Waiting for rider door payment (cash / online)
                            </div>
                          ) : null}
                          {(order.deliveryAttempts?.length > 0 ||
                            order.lastDeliveryFailureReason) && (
                            <div style={{ marginTop: 10 }}>
                              <DeliveryAttemptsPanel order={order} compact />
                            </div>
                          )}
                          {(order.deliveryProof?.imageUrl ||
                            order.doorPayment?.proofImageUrl) ? (
                            <div style={{ marginTop: 10 }}>
                              <DeliveryProofViewer order={order} compact />
                            </div>
                          ) : null}
                        </div>
                      )}
                      <div
                        className="cart-order-contact-actions cart-order-detail-only"
                        style={{
                          display: 'flex',
                          flexWrap: 'wrap',
                          gap: 8,
                          marginTop: 10,
                        }}
                      >
                        {callHref ? (
                          <a href={callHref} className="btn btn-ghost btn-compact">
                            Call customer
                          </a>
                        ) : null}
                        {waHref ? (
                          <a
                            href={waHref}
                            target="_blank"
                            rel="noreferrer"
                            className="btn btn-ghost btn-compact"
                          >
                            WhatsApp customer
                          </a>
                        ) : null}
                      </div>
                    </div>
                    <div
                      className="cart-order-controls"
                    >
                      {order.paymentMethod === 'upi' ? (
                        <select
                          value={order.paymentStatus || 'pending'}
                          disabled={updatingId === `pay-${order.id}`}
                          onChange={(e) =>
                            updatePayment(order.id, e.target.value)
                          }
                          title="UPI payment status"
                          className="cart-order-select"
                        >
                          {PAYMENT_OPTIONS.filter((p) => p !== 'cod').map(
                            (status) => (
                              <option key={status} value={status}>
                                Pay: {status}
                              </option>
                            )
                          )}
                        </select>
                      ) : (
                        <span className="cart-order-cod">
                          Pay: COD
                        </span>
                      )}
                      <select
                        value={order.status}
                        disabled={updatingId === order.id}
                        onChange={(e) => updateStatus(order.id, e.target.value)}
                        className="cart-order-select"
                      >
                        {STATUS_OPTIONS.map((status) => (
                          <option key={status} value={status}>
                            {statusLabel(status)}
                          </option>
                        ))}
                      </select>
                      <button
                        type="button"
                        className={`btn btn-compact ${isOpen ? 'btn-ghost' : 'btn-primary'}`}
                        onClick={() => setOpenOrderId(isOpen ? '' : order.id)}
                      >
                        {isOpen ? 'Close details' : 'Manage'}
                      </button>
                    </div>
                  </div>

                  <div
                    className="cart-order-items cart-order-detail-only"
                  >
                    {(order.items || []).map((item, index) => {
                      const img =
                        resolveCustomerMediaUrl(item.imageUrl) ||
                        resolveMediaUrl(item.imageUrl);
                      return (
                        <div
                          key={`${order.id}-${item.productId || index}`}
                          className="cart-order-item"
                        >
                          <div
                            style={{
                              width: 44,
                              height: 44,
                              borderRadius: 8,
                              flexShrink: 0,
                              background: '#222',
                              backgroundImage: img ? `url(${img})` : undefined,
                              backgroundSize: 'cover',
                              backgroundPosition: 'center',
                            }}
                          />
                          <div style={{ minWidth: 0 }}>
                            <div
                              style={{
                                fontSize: 13,
                                fontWeight: 600,
                                whiteSpace: 'nowrap',
                                overflow: 'hidden',
                                textOverflow: 'ellipsis',
                              }}
                            >
                              {item.name}
                            </div>
                            <div style={{ fontSize: 12, opacity: 0.7 }}>
                              {item.shopName} · ×{item.quantity} · ₹
                              {item.lineTotal}
                            </div>
                            {item.vendorId ? (
                              <div style={{ fontSize: 11, opacity: 0.55 }}>
                                Product {item.productId || '—'} · Vendor{' '}
                                {item.vendorId}
                              </div>
                            ) : null}
                          </div>
                        </div>
                      );
                    })}
                  </div>
                </div>
              );
            })}
          </div>
        )}
        </StaggeredEntrance>
      </div>
    </AdminShell>
  );
}
