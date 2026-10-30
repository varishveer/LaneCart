'use client';

import { useSearchParams } from 'next/navigation';
import { Fragment, Suspense, useEffect, useMemo, useState } from 'react';
import AdminShell from '@/components/AdminShell';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import {
  customersApiRequest,
  getCustomersApiUrl,
} from '@/lib/api';
import { useAdminRefreshTick } from '@/lib/adminAutoRefresh';
import ClickableAddress from '@/components/ClickableAddress';

const STATUS_OPTIONS = [
  '',
  'placed',
  'confirming',
  'out_for_delivery',
  'delivered',
  'cancelled',
];

const PAYMENT_METHOD_OPTIONS = ['', 'cod', 'upi'];

function currentYear(date = new Date()) {
  return String(date.getFullYear());
}

function currentMonthNum(date = new Date()) {
  return String(date.getMonth() + 1).padStart(2, '0');
}

function buildYearOptions(count = 6) {
  const years = [];
  const now = new Date().getFullYear();
  for (let offset = 0; offset < count; offset += 1) {
    years.push(String(now - offset));
  }
  return years;
}

function buildMonthOptionsForYear(year) {
  const y = Number(year) || new Date().getFullYear();
  const months = [{ key: '', label: 'All months' }];
  for (let monthNum = 1; monthNum <= 12; monthNum += 1) {
    const start = new Date(y, monthNum - 1, 1);
    months.push({
      key: String(monthNum).padStart(2, '0'),
      label: start.toLocaleString('en-IN', { month: 'long' }),
    });
  }
  return months;
}

function formatInr(value) {
  const num = Number(value) || 0;
  return `₹${num.toLocaleString('en-IN')}`;
}

function statusLabel(status) {
  return String(status || 'placed').replaceAll('_', ' ');
}

function shopNames(order) {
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

function orderDate(order) {
  return (
    order.statusTimestamps?.placedAt ||
    order.createdAt ||
    null
  );
}

function digitsOnly(value) {
  return String(value || '').replace(/\D/g, '');
}

function telHref(mobile) {
  const digits = digitsOnly(mobile);
  if (digits.length < 10) return null;
  const phone = digits.length === 10 ? `+91${digits}` : `+${digits}`;
  return `tel:${phone}`;
}

function partyContactsOf(order) {
  if (order.partyContacts) return order.partyContacts;
  return {
    customer: {
      name: order.customerName || 'Customer',
      mobile: order.customerMobile || '',
      address: order.deliveryAddress || '',
    },
    vendors: order.vendorPhone || order.vendorAddress
      ? [
          {
            shopName: shopNames(order)[0] || 'Vendor',
            mobile: order.vendorPhone || '',
            address: order.vendorAddress || order.market || '',
            ownerName: '',
          },
        ]
      : [],
    rider: {
      name: order.assignedRiderName || '',
      mobile: order.assignedRiderPhone || '',
    },
    pickupLocation: order.vendorAddress || order.market || order.pickupArea || '',
    deliveryLocation: order.deliveryAddress || order.dropArea || '',
  };
}

function ContactLine({ mobile, inline = false }) {
  const Tag = inline ? 'span' : 'p';
  if (!mobile) return <Tag className="muted">Phone: —</Tag>;
  const href = telHref(mobile);
  return (
    <Tag>
      Phone:{' '}
      {href ? (
        <a href={href} className="lc-panel-link">
          {mobile}
        </a>
      ) : (
        mobile
      )}
    </Tag>
  );
}

export default function MonthlyTransactionsPage() {
  return (
    <Suspense fallback={null}>
      <MonthlyTransactionsContent />
    </Suspense>
  );
}

function MonthlyTransactionsContent() {
  const searchParams = useSearchParams();
  const yearOptions = useMemo(() => buildYearOptions(6), []);
  const initialFromQuery = String(searchParams.get('month') || '').trim();
  const initialYear = /^\d{4}-\d{2}$/.test(initialFromQuery)
    ? initialFromQuery.slice(0, 4)
    : /^\d{4}$/.test(String(searchParams.get('year') || '').trim())
      ? String(searchParams.get('year')).trim()
      : currentYear();
  const initialMonthNum = /^\d{4}-\d{2}$/.test(initialFromQuery)
    ? initialFromQuery.slice(5, 7)
    : currentMonthNum();

  const [year, setYear] = useState(initialYear);
  const [monthNum, setMonthNum] = useState(initialMonthNum);
  const [status, setStatus] = useState('');
  const [paymentMethod, setPaymentMethod] = useState('');
  const [market, setMarket] = useState('');
  const [orders, setOrders] = useState([]);
  const [total, setTotal] = useState(0);
  const [expandedId, setExpandedId] = useState('');
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(true);
  const refreshTick = useAdminRefreshTick();

  const monthOptions = useMemo(
    () => buildMonthOptionsForYear(year),
    [year]
  );

  const marketOptions = useMemo(() => {
    const set = new Set();
    for (const order of orders) {
      const name = String(order.market || '').trim();
      if (name) set.add(name);
    }
    return [...set].sort((a, b) => a.localeCompare(b, 'en-IN'));
  }, [orders]);

  const displayOrders = useMemo(() => {
    const rows = market
      ? orders.filter(
          (order) =>
            String(order.market || '').trim().toLowerCase() ===
            market.toLowerCase()
        )
      : orders.slice();

    rows.sort((a, b) => {
      const marketA = String(a.market || '').trim().toLowerCase();
      const marketB = String(b.market || '').trim().toLowerCase();
      if (marketA !== marketB) {
        return marketA.localeCompare(marketB, 'en-IN');
      }
      const dateA = new Date(orderDate(a) || 0).getTime();
      const dateB = new Date(orderDate(b) || 0).getTime();
      return dateB - dateA;
    });

    return rows;
  }, [orders, market]);

  async function load() {
    setLoading(true);
    try {
      const params = new URLSearchParams({
        limit: '5000',
      });
      if (monthNum) {
        params.set('month', `${year}-${monthNum}`);
      } else {
        params.set('year', year);
      }
      if (status) params.set('status', status);
      if (paymentMethod) params.set('paymentMethod', paymentMethod);

      const result = await customersApiRequest(
        `/api/admin/cart-orders?${params.toString()}`
      );
      setOrders(result.data?.orders || []);
      setTotal(result.data?.total || 0);
      setError('');
    } catch (err) {
      setError(
        `${err.message}. Start Customers Backend at ${getCustomersApiUrl()}.`
      );
      setOrders([]);
      setTotal(0);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    load();
  }, [year, monthNum, status, paymentMethod, refreshTick]);

  useEffect(() => {
    if (
      market &&
      !marketOptions.some(
        (name) => name.toLowerCase() === market.toLowerCase()
      )
    ) {
      setMarket('');
    }
  }, [market, marketOptions]);

  const summary = useMemo(() => {
    let orderValue = 0;
    let orderItems = 0;
    let codValue = 0;
    let codItems = 0;
    let upiValue = 0;
    let upiItems = 0;
    let paidToVendors = 0;

    for (const order of displayOrders) {
      const totalAmount = Number(order.totalAmount) || 0;
      const items = Number(order.itemCount) || 0;
      const subtotal = Number(order.subtotal) || 0;
      orderValue += totalAmount;
      orderItems += items;
      paidToVendors += subtotal;
      if (order.paymentMethod === 'cod') {
        codValue += totalAmount;
        codItems += items;
      } else if (order.paymentMethod === 'upi') {
        upiValue += totalAmount;
        upiItems += items;
      }
    }

    return {
      orderValue,
      orderItems,
      codValue,
      codItems,
      upiValue,
      upiItems,
      paidToVendors,
      orderCount: displayOrders.length,
    };
  }, [displayOrders]);

  const filtersBar = (
    <div className="lc-txn-filters">
      <label>
        <span>Year</span>
        <select
          value={year}
          onChange={(e) => {
            const nextYear = e.target.value;
            setYear(nextYear);
            if (nextYear === currentYear() && !monthNum) {
              setMonthNum(currentMonthNum());
            }
          }}
        >
          {yearOptions.map((value) => (
            <option key={value} value={value}>
              {value}
            </option>
          ))}
        </select>
      </label>
      <label>
        <span>Month</span>
        <select
          value={monthNum}
          onChange={(e) => setMonthNum(e.target.value)}
        >
          {monthOptions.map((row) => (
            <option key={row.key || 'all'} value={row.key}>
              {row.label}
            </option>
          ))}
        </select>
      </label>
      <label>
        <span>Market</span>
        <select
          value={market}
          onChange={(e) => setMarket(e.target.value)}
        >
          <option value="">All markets</option>
          {marketOptions.map((name) => (
            <option key={name} value={name}>
              {name}
            </option>
          ))}
        </select>
      </label>
      <label>
        <span>Payment</span>
        <select
          value={paymentMethod}
          onChange={(e) => setPaymentMethod(e.target.value)}
        >
          {PAYMENT_METHOD_OPTIONS.map((value) => (
            <option key={value || 'all'} value={value}>
              {value ? value.toUpperCase() : 'All methods'}
            </option>
          ))}
        </select>
      </label>
      <label>
        <span>Status</span>
        <select
          value={status}
          onChange={(e) => setStatus(e.target.value)}
        >
          {STATUS_OPTIONS.map((value) => (
            <option key={value || 'all'} value={value}>
              {value ? statusLabel(value) : 'All statuses'}
            </option>
          ))}
        </select>
      </label>
      <div className="lc-txn-filters-meta">
        {loading
          ? 'Loading…'
          : `${displayOrders.length} transaction${
              displayOrders.length === 1 ? '' : 's'
            }${
              market || displayOrders.length !== total
                ? ` · ${total} in period`
                : ''
            }`}
      </div>
    </div>
  );

  return (
    <AdminShell>
      {error ? <div className="alert-inline alert-error">{error}</div> : null}

      <StaggeredEntrance index={0}>
        <div className="lc-txn-premium-stats">
          <article className="lc-txn-premium-card is-featured">
            <p className="lc-txn-premium-label">Total orders value</p>
            <p className="lc-txn-premium-value">
              {loading ? '…' : formatInr(summary.orderValue)}
            </p>
            <p className="lc-txn-premium-meta">
              {loading
                ? 'Loading period'
                : `${summary.orderCount} order${summary.orderCount === 1 ? '' : 's'} in view`}
            </p>
          </article>

          <article className="lc-txn-premium-card tone-cod">
            <p className="lc-txn-premium-label">COD orders value</p>
            <p className="lc-txn-premium-value">
              {loading ? '…' : formatInr(summary.codValue)}
            </p>
            <p className="lc-txn-premium-meta">
              {loading ? '—' : `${summary.codItems} products`}
            </p>
          </article>

          <article className="lc-txn-premium-card tone-upi">
            <p className="lc-txn-premium-label">UPI orders value</p>
            <p className="lc-txn-premium-value">
              {loading ? '…' : formatInr(summary.upiValue)}
            </p>
            <p className="lc-txn-premium-meta">
              {loading ? '—' : `${summary.upiItems} products`}
            </p>
          </article>

          <article className="lc-txn-premium-card tone-vendor">
            <p className="lc-txn-premium-label">Paid to vendors</p>
            <p className="lc-txn-premium-value">
              {loading ? '…' : formatInr(summary.paidToVendors)}
            </p>
            <p className="lc-txn-premium-meta">Product subtotal</p>
          </article>

          <article className="lc-txn-premium-card tone-count">
            <p className="lc-txn-premium-label">Orders in period</p>
            <p className="lc-txn-premium-value">
              {loading ? '…' : summary.orderCount}
            </p>
            <p className="lc-txn-premium-meta">Filtered ledger count</p>
          </article>
        </div>
      </StaggeredEntrance>

      <StaggeredEntrance index={1}>
        {filtersBar}
      </StaggeredEntrance>

      <StaggeredEntrance index={2}>
        <div className="table-card">
          <table className="data-table">
            <thead>
              <tr>
                <th>Date</th>
                <th>Order</th>
                <th>Customer</th>
                <th>Shops / products</th>
                <th>Payment</th>
                <th>Amount</th>
                <th>Status</th>
                <th>Details</th>
              </tr>
            </thead>
            <tbody>
              {loading ? (
                <tr>
                  <td colSpan={8}>Loading monthly transactions…</td>
                </tr>
              ) : displayOrders.length === 0 ? (
                <tr>
                  <td colSpan={8}>No transactions for this filter.</td>
                </tr>
              ) : (
                displayOrders.map((order) => {
                  const shops = shopNames(order);
                  const date = orderDate(order);
                  const open = expandedId === order.id;
                  return (
                    <Fragment key={order.id}>
                      <tr>
                        <td>
                          {date
                            ? new Date(date).toLocaleString('en-IN', {
                                day: '2-digit',
                                month: 'short',
                                year: 'numeric',
                                hour: '2-digit',
                                minute: '2-digit',
                              })
                            : '—'}
                        </td>
                        <td>
                          <div style={{ fontWeight: 700 }}>
                            {order.orderNumber}
                          </div>
                          <div className="muted" style={{ fontSize: 11 }}>
                            {order.market || '—'}
                          </div>
                        </td>
                        <td>
                          <div style={{ fontWeight: 600 }}>
                            {order.customerName || 'Customer'}
                          </div>
                          <div className="muted" style={{ fontSize: 12 }}>
                            {order.customerMobile || '—'}
                          </div>
                        </td>
                        <td>
                          <div>{shops.join(', ') || '—'}</div>
                          <div className="muted" style={{ fontSize: 11 }}>
                            {order.itemCount || 0} product
                            {(order.itemCount || 0) === 1 ? '' : 's'}
                          </div>
                        </td>
                        <td>
                          <div style={{ fontWeight: 650, textTransform: 'uppercase' }}>
                            {order.paymentMethod || '—'}
                          </div>
                          <div className="muted" style={{ fontSize: 11 }}>
                            {statusLabel(order.paymentStatus)}
                          </div>
                          {order.paymentTransactionId ? (
                            <div className="muted" style={{ fontSize: 11 }}>
                              Txn: {order.paymentTransactionId}
                            </div>
                          ) : null}
                        </td>
                        <td>
                          <div style={{ fontWeight: 700 }}>
                            {formatInr(order.totalAmount)}
                          </div>
                          <div className="muted" style={{ fontSize: 11 }}>
                            Sub {formatInr(order.subtotal)}
                            {(Number(order.platformFee) || 0) +
                              (Number(order.otherCharges) || 0) >
                            0
                              ? ` + fees ${formatInr(
                                  (Number(order.platformFee) || 0) +
                                    (Number(order.otherCharges) || 0)
                                )}`
                              : ''}
                          </div>
                        </td>
                        <td>
                          <span className="badge">{statusLabel(order.status)}</span>
                          {order.assignedRiderName ? (
                            <div className="muted" style={{ fontSize: 11, marginTop: 4 }}>
                              Rider: {order.assignedRiderName}
                            </div>
                          ) : null}
                        </td>
                        <td>
                          <button
                            type="button"
                            className="btn btn-ghost btn-compact"
                            onClick={() =>
                              setExpandedId(open ? '' : order.id)
                            }
                          >
                            {open ? 'Hide' : 'View'}
                          </button>
                        </td>
                      </tr>
                      {open ? (
                        <tr className="lc-txn-detail-row">
                          <td colSpan={8}>
                            <div className="lc-txn-detail">
                              {(() => {
                                const parties = partyContactsOf(order);
                                return (
                                  <div className="lc-txn-contact-text">
                                      <div>
                                        <strong>Customer</strong>
                                        <p>
                                          {parties.customer?.name || 'Customer'} ·{' '}
                                          <ContactLine
                                            mobile={parties.customer?.mobile}
                                            inline
                                          />
                                        </p>
                                      </div>

                                      <div>
                                        <strong>
                                          Vendor
                                          {(parties.vendors || []).length > 1
                                            ? 's'
                                            : ''}
                                        </strong>
                                        {(parties.vendors || []).length === 0 ? (
                                          <p className="muted">No vendor details</p>
                                        ) : (
                                          (parties.vendors || []).map(
                                            (vendor, index) => (
                                              <p
                                                key={`${order.id}-vendor-${vendor.vendorId || index}`}
                                              >
                                                {vendor.shopName || 'Shop'}
                                                {vendor.ownerName
                                                  ? ` (${vendor.ownerName})`
                                                  : ''}{' '}
                                                ·{' '}
                                                <ContactLine
                                                  mobile={vendor.mobile}
                                                  inline
                                                />
                                              </p>
                                            )
                                          )
                                        )}
                                      </div>

                                      <div>
                                        <strong>Rider</strong>
                                        {parties.rider?.name ||
                                        parties.rider?.mobile ? (
                                          <p>
                                            {parties.rider?.name || 'Rider'} ·{' '}
                                            <ContactLine
                                              mobile={parties.rider?.mobile}
                                              inline
                                            />
                                          </p>
                                        ) : (
                                          <p className="muted">
                                            No rider assigned yet
                                          </p>
                                        )}
                                      </div>

                                      <div>
                                        <strong>Pickup</strong>
                                        <p>
                                          {parties.pickupLocation ||
                                            order.vendorAddress ||
                                            order.market ||
                                            '—'}
                                        </p>
                                      </div>

                                      <div>
                                        <strong>Delivery</strong>
                                        <p>
                                          <ClickableAddress
                                            address={parties.deliveryLocation || order.deliveryAddress}
                                          />
                                        </p>
                                      </div>
                                  </div>
                                );
                              })()}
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
    </AdminShell>
  );
}
