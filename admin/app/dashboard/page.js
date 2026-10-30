'use client';

import Link from 'next/link';
import { useEffect, useState } from 'react';
import AdminShell from '@/components/AdminShell';
import StatCard from '@/components/ui/StatCard';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import {
  apiRequest,
  customersApiRequest,
  deliveryApiRequest,
  getCustomersApiUrl,
  getDeliveryApiUrl,
} from '@/lib/api';
import { useAdminRefreshTick } from '@/lib/adminAutoRefresh';

function formatInr(value) {
  if (value === null || value === undefined || value === '—') return '—';
  const num = Number(value) || 0;
  return `₹${num.toLocaleString('en-IN')}`;
}

function buildMoneyCards({
  orderValue,
  codValue,
  codItems,
  upiValue,
  upiItems,
  paidToRiders,
  paidToVendors,
}) {
  const has = (v) => v !== null && v !== undefined;
  return [
    {
      label: 'Total orders value',
      value: has(orderValue) ? formatInr(orderValue) : '—',
      meta: 'All payment methods',
      href: '/cart-orders',
      tone: 'is-featured',
    },
    {
      label: 'COD orders value',
      value: has(codValue) ? formatInr(codValue) : '—',
      meta: has(codValue) ? `${Number(codItems) || 0} products` : '—',
      href: '/cart-orders',
      tone: 'tone-cod',
    },
    {
      label: 'UPI orders value',
      value: has(upiValue) ? formatInr(upiValue) : '—',
      meta: has(upiValue) ? `${Number(upiItems) || 0} products` : '—',
      href: '/upi-payments',
      tone: 'tone-upi',
    },
    {
      label: 'Paid to riders',
      value: has(paidToRiders) ? formatInr(paidToRiders) : '—',
      meta: 'Recorded payouts',
      href: '/delivery-earnings',
      tone: 'tone-count',
    },
    {
      label: 'Paid to vendors',
      value: has(paidToVendors) ? formatInr(paidToVendors) : '—',
      meta: 'Product subtotal',
      href: '/vendors/earnings',
      tone: 'tone-vendor',
    },
  ];
}

function MoneyCards({ cards }) {
  return (
    <div className="lc-txn-premium-stats lc-dashboard-money-cards">
      {cards.map((card) => (
        <Link
          key={card.label}
          href={card.href}
          className={`lc-txn-premium-card ${card.tone || ''}`.trim()}
        >
          <p className="lc-txn-premium-label">{card.label}</p>
          <p className="lc-txn-premium-value">{card.value}</p>
          <p className="lc-txn-premium-meta">{card.meta}</p>
        </Link>
      ))}
    </div>
  );
}

function AppSummary({ title, href, linkLabel, rows }) {
  return (
    <section className="lc-app-summary">
      <div className="lc-app-summary-head">
        <h3>{title}</h3>
        <Link href={href} className="lc-panel-link">
          {linkLabel}
        </Link>
      </div>
      <dl className="lc-app-summary-rows">
        {rows.map((row) => (
          <div key={row.label} className="lc-app-summary-row">
            <dt>{row.label}</dt>
            <dd>
              {row.href ? (
                <Link href={row.href}>{row.value}</Link>
              ) : (
                row.value
              )}
            </dd>
          </div>
        ))}
      </dl>
    </section>
  );
}

export default function DashboardPage() {
  const [stats, setStats] = useState(null);
  const [market, setMarket] = useState(null);
  const [delivery, setDelivery] = useState(null);
  const [error, setError] = useState('');
  const [customerError, setCustomerError] = useState('');
  const [deliveryError, setDeliveryError] = useState('');
  const refreshTick = useAdminRefreshTick();

  useEffect(() => {
    Promise.all([
      apiRequest('/api/admin/dashboard'),
      customersApiRequest('/api/admin/marketplace').catch((err) => {
        setCustomerError(
          `${err.message}. Start Customers Backend at ${getCustomersApiUrl()}.`
        );
        return null;
      }),
      deliveryApiRequest('/api/admin/overview').catch((err) => {
        setDeliveryError(
          `${err.message}. Start Delivery Backend at ${getDeliveryApiUrl()}.`
        );
        return null;
      }),
    ])
      .then(([dash, mp, del]) => {
        setStats(dash.data);
        setMarket(mp?.data || null);
        setDelivery(del?.data || null);
      })
      .catch((err) => setError(err.message));
  }, [refreshTick]);

  const tx = market?.transactionStats;
  const monthlyHistory = tx?.monthlyHistory || [];
  const hasMarket = Boolean(market);

  const pendingVendors = stats?.pendingVendors ?? 0;
  const pendingRiders = delivery?.pendingRiders ?? 0;
  const upiPending = tx?.upiPendingVerify ?? 0;
  const activeOrders = tx?.active ?? 0;

  const attentionItems = [
    upiPending > 0
      ? {
          href: '/upi-payments',
          label: `${upiPending} UPI payment${upiPending === 1 ? '' : 's'} to verify`,
        }
      : null,
    activeOrders > 0
      ? {
          href: '/cart-orders',
          label: `${activeOrders} order${activeOrders === 1 ? '' : 's'} in pipeline`,
        }
      : null,
    pendingVendors > 0
      ? {
          href: '/vendors/registrations',
          label: `${pendingVendors} vendor registration${pendingVendors === 1 ? '' : 's'} pending`,
        }
      : null,
    pendingRiders > 0
      ? {
          href: '/riders/registrations',
          label: `${pendingRiders} rider registration${pendingRiders === 1 ? '' : 's'} pending`,
        }
      : null,
  ].filter(Boolean);

  const flowCards = [
    {
      label: 'Orders in today',
      value: hasMarket ? tx?.todayIn ?? 0 : '—',
      href: '/cart-orders',
      icon: 'orders',
      accent: 'neon',
    },
    {
      label: 'Delivered today',
      value: hasMarket ? tx?.todayOut ?? 0 : '—',
      href: '/cart-orders',
      icon: 'active',
      accent: 'mint',
    },
    {
      label: 'Cancelled today',
      value: hasMarket ? tx?.todayCancelled ?? 0 : '—',
      href: '/cart-orders',
      icon: 'rejected',
      accent: 'purple',
    },
    {
      label: 'In pipeline',
      value: hasMarket ? activeOrders : '—',
      href: '/cart-orders',
      icon: 'pending',
      accent: 'gold',
    },
  ];

  const moneyCards = buildMoneyCards({
    orderValue: hasMarket ? tx?.todayOrderValue : null,
    codValue: hasMarket ? tx?.todayCodValue : null,
    codItems: hasMarket ? tx?.todayCodItems : null,
    upiValue: hasMarket ? tx?.todayUpiValue : null,
    upiItems: hasMarket ? tx?.todayUpiItems : null,
    paidToRiders:
      delivery?.paidToRidersToday !== undefined &&
      delivery?.paidToRidersToday !== null
        ? delivery.paidToRidersToday
        : null,
    paidToVendors: hasMarket ? tx?.todayPaidToVendors : null,
  });

  const riderPayoutByMonth = Object.fromEntries(
    (delivery?.monthlyPaidToRiders || []).map((row) => [
      row.key,
      row.paidToRiders ?? 0,
    ])
  );

  const monthlyMoneyRows = [...monthlyHistory].reverse().map((row) => ({
    ...row,
    cards: buildMoneyCards({
      orderValue: row.orderValue,
      codValue: row.codValue,
      codItems: row.codItems,
      upiValue: row.upiValue,
      upiItems: row.upiItems,
      paidToRiders: delivery
        ? riderPayoutByMonth[row.key] ?? 0
        : null,
      paidToVendors: row.paidToVendors,
    }),
  }));

  return (
    <AdminShell>
      <div className="lc-dash">
        {error ? <div className="alert-inline alert-error">{error}</div> : null}
        {customerError ? (
          <div className="alert-inline alert-error">{customerError}</div>
        ) : null}
        {deliveryError ? (
          <div className="alert-inline alert-error">{deliveryError}</div>
        ) : null}

        <div className="lc-app-summaries">
          <StaggeredEntrance index={0} className="lc-dashboard-card-entrance">
            <AppSummary
              title="Vendors"
              href="/vendors/manage"
              linkLabel="Open"
              rows={[
                {
                  label: 'Pending approval',
                  value: stats?.pendingVendors ?? '—',
                  href: '/vendors/registrations',
                },
                {
                  label: 'Active shops',
                  value: stats?.activeVendors ?? '—',
                  href: '/vendors/manage',
                },
                {
                  label: 'Subscriptions',
                  value: 'UTR & plans',
                  href: '/vendors/subscriptions',
                },
              ]}
            />
          </StaggeredEntrance>
          <StaggeredEntrance index={1} className="lc-dashboard-card-entrance">
            <AppSummary
              title="Customers"
              href="/cart-orders"
              linkLabel="Orders"
              rows={[
                {
                  label: 'Active orders',
                  value: hasMarket ? activeOrders : '—',
                  href: '/cart-orders',
                },
                {
                  label: 'UPI to verify',
                  value: hasMarket ? upiPending : '—',
                  href: '/upi-payments',
                },
                {
                  label: 'Open enquiries',
                  value: hasMarket
                    ? market?.enquiryStats?.searching ?? 0
                    : '—',
                  href: '/enquiries',
                },
              ]}
            />
          </StaggeredEntrance>
          <StaggeredEntrance index={2} className="lc-dashboard-card-entrance">
            <AppSummary
              title="Delivery"
              href="/delivery-orders"
              linkLabel="Open"
              rows={[
                {
                  label: 'Riders online',
                  value: delivery?.onlineRiders ?? '—',
                  href: '/delivery-orders',
                },
                {
                  label: 'Out for delivery',
                  value: delivery?.outForDelivery ?? '—',
                  href: '/delivery-orders',
                },
                {
                  label: 'Delivered today',
                  value: delivery?.deliveredToday ?? '—',
                  href: '/delivery-orders',
                },
              ]}
            />
          </StaggeredEntrance>
        </div>

        {attentionItems.length > 0 ? (
          <StaggeredEntrance index={3} className="lc-dashboard-card-entrance">
            <div className="lc-attention-bar">
              <span className="lc-attention-label">Needs action</span>
              <div className="lc-attention-links">
                {attentionItems.map((item) => (
                  <Link key={item.href + item.label} href={item.href}>
                    {item.label}
                  </Link>
                ))}
              </div>
            </div>
          </StaggeredEntrance>
        ) : null}

        <StaggeredEntrance index={4} className="lc-dashboard-card-entrance">
          <section className="lc-panel lc-txn-panel">
            <div className="lc-panel-head">
              <div>
                <h3>Today&apos;s order flow</h3>
                <p>How many orders came in, went out, or are still moving</p>
              </div>
              <Link href="/cart-orders" className="lc-panel-link">
                All orders
              </Link>
            </div>
            <div className="grid-stats lc-panel-stats lc-txn-stats">
              {flowCards.map((card, index) => (
                <StaggeredEntrance
                  key={card.label}
                  index={index + 5}
                  className="lc-dashboard-stat-entrance"
                >
                  <Link href={card.href} className="lc-stat-link">
                    <StatCard {...card} compact />
                  </Link>
                </StaggeredEntrance>
              ))}
            </div>
          </section>
        </StaggeredEntrance>

        <StaggeredEntrance index={5} className="lc-dashboard-card-entrance">
          <section className="lc-panel lc-txn-panel">
            <div className="lc-panel-head">
              <div>
                <h3>Today&apos;s money</h3>
                <p>
                  Order value by payment type, plus payouts to riders and vendors
                </p>
              </div>
              <Link href="/cart-orders" className="lc-panel-link">
                All orders
              </Link>
            </div>
            <MoneyCards cards={moneyCards} />
          </section>
        </StaggeredEntrance>

        <StaggeredEntrance index={6} className="lc-dashboard-card-entrance">
          <section className="lc-panel lc-txn-panel">
            <div className="lc-panel-head">
              <div>
                <h3>Monthly transaction history</h3>
                <p>
                  Last 12 months — same money totals as today, rolled up per
                  month
                </p>
              </div>
              <Link href="/monthly-transactions" className="lc-panel-link">
                Full ledger
              </Link>
            </div>

            {!hasMarket ? (
              <p className="muted" style={{ margin: 0 }}>
                Start Customers Backend to load monthly history.
              </p>
            ) : monthlyMoneyRows.length === 0 ? (
              <p className="muted" style={{ margin: 0 }}>
                No transaction history yet.
              </p>
            ) : (
              <div className="lc-txn-month-list">
                {monthlyMoneyRows.map((row) => (
                  <div
                    key={row.key}
                    className={`lc-txn-month-block${row.isCurrent ? ' is-current' : ''}`}
                  >
                    <div className="lc-txn-month-head">
                      <strong>{row.label}</strong>
                      {row.isCurrent ? (
                        <span className="lc-txn-history-badge">Current</span>
                      ) : null}
                      <Link
                        href={`/monthly-transactions?month=${row.key}`}
                        className="lc-panel-link"
                        style={{ marginLeft: 'auto' }}
                      >
                        View records
                      </Link>
                    </div>
                    <MoneyCards cards={row.cards} />
                  </div>
                ))}
              </div>
            )}
          </section>
        </StaggeredEntrance>
      </div>
    </AdminShell>
  );
}
