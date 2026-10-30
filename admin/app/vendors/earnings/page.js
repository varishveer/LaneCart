'use client';

import { Fragment, useEffect, useState } from 'react';
import Link from 'next/link';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import FilterChips from '@/components/ui/FilterChips';
import { statusBadgeClass } from '@/lib/vendorConstants';
import { apiRequest, getApiUrl } from '@/lib/api';
import { useAdminRefreshTick } from '@/lib/adminAutoRefresh';

const PERIOD_OPTIONS = [
  { value: 'today', label: 'Today' },
  { value: 'week', label: 'This week' },
  { value: 'month', label: 'This month' },
  { value: 'all', label: 'All time' },
];

const SCOPE_OPTIONS = [
  { value: 'sales', label: 'With sales' },
  { value: 'all', label: 'All shops' },
];

function inr(value) {
  return `₹${Number(value || 0).toLocaleString('en-IN')}`;
}

function formatWhen(value) {
  if (!value) return '—';
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return '—';
  return date.toLocaleString('en-IN', {
    day: '2-digit',
    month: 'short',
    hour: '2-digit',
    minute: '2-digit',
  });
}

export default function VendorEarningsPage() {
  const [period, setPeriod] = useState('today');
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [openVendorId, setOpenVendorId] = useState('');
  const [scope, setScope] = useState('sales');
  const refreshTick = useAdminRefreshTick();

  async function load(nextPeriod = period) {
    setLoading(true);
    try {
      const result = await apiRequest(
        `/api/admin/vendors/earnings?period=${encodeURIComponent(nextPeriod)}`
      );
      setData(result.data || null);
      setError('');
    } catch (err) {
      setError(`${err.message}. Start Main Backend at ${getApiUrl()}.`);
      setData(null);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    load(period);
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [period, refreshTick]);

  const totals = data?.totals || {};
  const vendors = (data?.vendors || []).filter((row) =>
    scope === 'sales' ? row.earnings > 0 : true
  );

  return (
    <div className="rider-collections-page">
      {error ? <div className="alert-inline alert-error">{error}</div> : null}

      <StaggeredEntrance index={0}>
        <div className="rider-collections-toolbar">
          <div className="vendor-earnings-filters">
            <FilterChips
              options={PERIOD_OPTIONS}
              value={period}
              onChange={setPeriod}
            />
            <FilterChips
              options={SCOPE_OPTIONS}
              value={scope}
              onChange={setScope}
            />
          </div>
          <span className="rider-collections-count">
            {loading
              ? 'Loading…'
              : `${vendors.length} shop${vendors.length === 1 ? '' : 's'}`}
          </span>
        </div>
      </StaggeredEntrance>

      <StaggeredEntrance index={1}>
        <div className="rider-summary-grid">
          {[
            ['Shops with sales', loading ? '…' : totals.vendorsWithSales ?? 0],
            ['Orders', loading ? '…' : totals.ordersCount ?? 0],
            ['Items sold', loading ? '…' : totals.itemsSold ?? 0],
            ['Total earnings', loading ? '…' : inr(totals.earnings)],
            ['Cart share', loading ? '…' : inr(totals.cartEarnings)],
          ].map(([label, value], index) => (
            <div
              key={label}
              className={`rider-summary-card${index === 0 ? ' is-primary' : ''}`}
            >
              <span>{label}</span>
              <strong>{value}</strong>
            </div>
          ))}
        </div>
      </StaggeredEntrance>

      <StaggeredEntrance index={2}>
        <div className="table-card rider-collections-table-wrap">
          <table className="data-table rider-collections-table">
            <thead>
              <tr>
                <th>Shop</th>
                <th>Orders</th>
                <th>Items</th>
                <th>Cart</th>
                <th>Vendor app</th>
                <th>Earnings</th>
                <th />
              </tr>
            </thead>
            <tbody>
              {loading ? (
                <tr>
                  <td colSpan={7}>Loading vendor earnings…</td>
                </tr>
              ) : !vendors.length ? (
                <tr>
                  <td colSpan={7}>
                    {scope === 'sales'
                      ? 'No delivered sales in this period.'
                      : 'No vendors found.'}
                  </td>
                </tr>
              ) : (
                vendors.map((vendor) => {
                  const open = openVendorId === vendor.vendorId;
                  return (
                    <Fragment key={vendor.vendorId}>
                      <tr>
                        <td>
                          <strong className="rider-name">
                            {vendor.shopName}
                          </strong>
                          <span className="rider-phone">
                            {vendor.shopId || '—'} · {vendor.market || '—'}
                          </span>
                          <div style={{ marginTop: 4 }}>
                            <span className={statusBadgeClass(vendor.status)}>
                              {vendor.status}
                            </span>
                          </div>
                        </td>
                        <td>{vendor.ordersCount}</td>
                        <td>{vendor.itemsSold}</td>
                        <td>{inr(vendor.cartEarnings)}</td>
                        <td>{inr(vendor.vendorAppEarnings)}</td>
                        <td className="rider-money-strong">
                          {inr(vendor.earnings)}
                        </td>
                        <td className="rider-manage-cell">
                          <button
                            type="button"
                            className="btn btn-ghost btn-compact"
                            onClick={() =>
                              setOpenVendorId(open ? '' : vendor.vendorId)
                            }
                          >
                            {open ? 'Close' : 'Details'}
                          </button>
                        </td>
                      </tr>
                      {open ? (
                        <tr className="rider-action-row">
                          <td colSpan={7}>
                            <div className="rider-action-panel">
                              <div style={{ flex: 1, minWidth: 220 }}>
                                <div className="label-caps" style={{ marginBottom: 8 }}>
                                  Recent delivered orders
                                </div>
                                {(vendor.recentOrders || []).length ? (
                                  <div style={{ display: 'grid', gap: 6 }}>
                                    {vendor.recentOrders.map((row) => (
                                      <div
                                        key={`${row.source}-${row.orderNumber}-${row.deliveredAt}`}
                                        style={{
                                          display: 'flex',
                                          justifyContent: 'space-between',
                                          gap: 12,
                                          fontSize: 13,
                                        }}
                                      >
                                        <span>
                                          <strong>{row.orderNumber}</strong>
                                          <span className="muted">
                                            {' '}
                                            · {row.source} · {row.itemsSold} item(s) ·{' '}
                                            {formatWhen(row.deliveredAt)}
                                          </span>
                                        </span>
                                        <strong>{inr(row.amount)}</strong>
                                      </div>
                                    ))}
                                  </div>
                                ) : (
                                  <p className="muted" style={{ margin: 0 }}>
                                    No recent delivered orders in this period.
                                  </p>
                                )}
                              </div>
                              <Link
                                href={`/vendors/${vendor.vendorId}`}
                                className="btn btn-ghost btn-compact"
                              >
                                Open shop
                              </Link>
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
