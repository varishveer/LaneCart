'use client';

import Link from 'next/link';
import { Suspense, useCallback, useEffect, useMemo, useState } from 'react';
import { useRouter, useSearchParams } from 'next/navigation';
import AdminShell from '@/components/AdminShell';
import PremiumButton from '@/components/ui/PremiumButton';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import { MARKETS } from '@/lib/vendorConstants';
import {
  customersApiRequest,
  resolveMediaUrl,
  resolveCustomerMediaUrl,
} from '@/lib/api';
import { useAdminRefreshTick } from '@/lib/adminAutoRefresh';

const TABS = [
  { id: 'overview', label: 'Overview' },
  { id: 'shops', label: 'Visible shops' },
];

function formatMoney(value) {
  return `₹${Number(value || 0).toLocaleString('en-IN')}`;
}

function mediaUrl(url) {
  return resolveCustomerMediaUrl(url) || resolveMediaUrl(url);
}

function MarketplaceContent() {
  const router = useRouter();
  const searchParams = useSearchParams();
  const initialTab = searchParams.get('tab');
  const [activeTab, setActiveTab] = useState(
    initialTab === 'catalog' ||
      initialTab === 'orders' ||
      initialTab === 'enquiries'
      ? 'shops'
      : initialTab || 'overview'
  );
  const [market, setMarket] = useState(searchParams.get('market') || 'all');
  const [search, setSearch] = useState(searchParams.get('q') || '');
  const [overview, setOverview] = useState(null);
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(true);
  const refreshTick = useAdminRefreshTick();

  function syncUrl(next) {
    const params = new URLSearchParams();
    if (next.tab && next.tab !== 'overview') params.set('tab', next.tab);
    if (next.market && next.market !== 'all') params.set('market', next.market);
    if (next.search.trim()) params.set('q', next.search.trim());
    const query = params.toString();
    router.replace(query ? `/marketplace?${query}` : '/marketplace', {
      scroll: false,
    });
  }

  const loadMarketplace = useCallback(async () => {
    setLoading(true);
    setError('');
    try {
      const params = new URLSearchParams();
      if (market && market !== 'all') params.set('market', market);
      const query = params.toString();
      const result = await customersApiRequest(
        `/api/admin/marketplace${query ? `?${query}` : ''}`
      );
      setOverview(result.data);
    } catch (err) {
      setError(err.message || 'Failed to load marketplace');
      setOverview(null);
    } finally {
      setLoading(false);
    }
  }, [market]);

  useEffect(() => {
    loadMarketplace();
  }, [loadMarketplace, refreshTick]);

  const shops = overview?.shops || [];
  const topProducts = overview?.topProducts || [];

  const filteredShops = useMemo(() => {
    const q = search.trim().toLowerCase();
    if (!q || activeTab !== 'shops') return shops;
    return shops.filter(
      (shop) =>
        shop.shopName?.toLowerCase().includes(q) ||
        shop.category?.toLowerCase().includes(q) ||
        shop.market?.toLowerCase().includes(q)
    );
  }, [shops, search, activeTab]);

  const filteredTopProducts = useMemo(() => {
    const q = search.trim().toLowerCase();
    if (!q || activeTab !== 'overview') return topProducts;
    return topProducts.filter(
      (product) =>
        product.name?.toLowerCase().includes(q) ||
        product.shopName?.toLowerCase().includes(q) ||
        product.market?.toLowerCase().includes(q) ||
        product.categoryName?.toLowerCase().includes(q)
    );
  }, [topProducts, search, activeTab]);

  return (
    <div className="vendor-manage-page">
      {error ? <div className="alert-inline alert-error">{error}</div> : null}

      <StaggeredEntrance index={0}>
        <div className="vendor-manage-summary">
          <div className="vendor-manage-summary-card is-primary">
            <span>Visible shops</span>
            <strong>
              {loading && !overview ? '…' : overview?.visibleShops ?? 0}
            </strong>
          </div>
          <div className="vendor-manage-summary-card">
            <span>Visible products</span>
            <strong>
              {loading && !overview ? '…' : overview?.visibleProducts ?? 0}
            </strong>
          </div>
          <div className="vendor-manage-summary-card">
            <span>Top products</span>
            <strong>
              {loading && !overview ? '…' : topProducts.length}
            </strong>
          </div>
          <div className="vendor-manage-summary-card">
            <span>Active vendors</span>
            <strong>
              {loading && !overview ? '…' : overview?.activeVendors ?? 0}
            </strong>
          </div>
        </div>
      </StaggeredEntrance>

      <StaggeredEntrance index={1}>
        <div className="vendor-detail-tabs">
          {TABS.map((tab) => (
            <button
              key={tab.id}
              type="button"
              className={`vendor-detail-tab${
                activeTab === tab.id ? ' active' : ''
              }`}
              onClick={() => {
                setActiveTab(tab.id);
                syncUrl({ tab: tab.id, market, search });
              }}
            >
              {tab.label}
            </button>
          ))}
          <PremiumButton
            label={loading ? 'Refreshing…' : 'Refresh'}
            variant="ghost"
            showArrow={false}
            compact
            onClick={loadMarketplace}
            disabled={loading}
          />
        </div>
      </StaggeredEntrance>

      <StaggeredEntrance index={2}>
        <div className="vendor-manage-toolbar">
          {activeTab === 'shops' ? (
            <label>
              <span>Market</span>
              <select
                value={market}
                onChange={(e) => {
                  const next = e.target.value;
                  setMarket(next);
                  syncUrl({ tab: activeTab, market: next, search });
                }}
              >
                <option value="all">All markets</option>
                {MARKETS.map((item) => (
                  <option key={item} value={item}>
                    {item}
                  </option>
                ))}
              </select>
            </label>
          ) : null}
          <label className="vendor-manage-search">
            <span>Search</span>
            <input
              type="search"
              placeholder={
                activeTab === 'overview'
                  ? 'Product, shop, market…'
                  : 'Shop, category, market…'
              }
              value={search}
              onChange={(e) => {
                setSearch(e.target.value);
                syncUrl({
                  tab: activeTab,
                  market,
                  search: e.target.value,
                });
              }}
            />
          </label>
          <div className="vendor-manage-count">
            {loading
              ? 'Loading…'
              : activeTab === 'overview'
                ? `${filteredTopProducts.length} products`
                : `${filteredShops.length} shops`}
          </div>
        </div>
      </StaggeredEntrance>

      {activeTab === 'overview' ? (
        <StaggeredEntrance index={3}>
          <section className="shop-panel">
            <div className="shop-panel-head compact">
              <h3>Top 30 most purchased products</h3>
              <p>Highest selling products across the customer app</p>
            </div>
            {loading && !overview ? (
              <div className="loading-inline">
                <span className="btn-spinner" />
                Loading top products…
              </div>
            ) : filteredTopProducts.length === 0 ? (
              <div className="shop-empty">No purchased products yet.</div>
            ) : (
              <div className="table-card vendor-manage-table-wrap">
                <table className="data-table vendor-manage-table">
                  <thead>
                    <tr>
                      <th>#</th>
                      <th>Product</th>
                      <th>Shop</th>
                      <th>Market</th>
                      <th>Price</th>
                      <th>Units sold</th>
                      <th>Revenue</th>
                    </tr>
                  </thead>
                  <tbody>
                    {filteredTopProducts.map((product) => {
                      const img = mediaUrl(product.imageUrl);
                      return (
                        <tr key={product.id}>
                          <td>
                            <strong>{product.rank}</strong>
                          </td>
                          <td>
                            <div className="marketplace-top-product">
                              <div
                                className="marketplace-top-product-photo"
                                style={
                                  img
                                    ? { backgroundImage: `url(${img})` }
                                    : undefined
                                }
                              />
                              <div>
                                <strong className="vendor-manage-name">
                                  {product.name}
                                </strong>
                                <span className="vendor-manage-sub">
                                  {product.categoryName || '—'}
                                </span>
                              </div>
                            </div>
                          </td>
                          <td>
                            <span className="vendor-manage-name">
                              {product.shopName || '—'}
                            </span>
                            {product.vendorId ? (
                              <Link
                                href={`/vendors/${product.vendorId}`}
                                className="vendor-manage-sub lc-panel-link"
                              >
                                Open shop
                              </Link>
                            ) : null}
                          </td>
                          <td>{product.market || '—'}</td>
                          <td>{formatMoney(product.price)}</td>
                          <td>
                            <strong>
                              {Number(product.unitsSold || 0).toLocaleString(
                                'en-IN'
                              )}
                            </strong>
                          </td>
                          <td>{formatMoney(product.revenue)}</td>
                        </tr>
                      );
                    })}
                  </tbody>
                </table>
              </div>
            )}
          </section>
        </StaggeredEntrance>
      ) : null}

      {activeTab === 'shops' ? (
        <StaggeredEntrance index={3}>
          <section className="shop-panel">
            <div className="shop-panel-head compact">
              <h3>Visible shops</h3>
              <p>Customer-facing shops in the selected market</p>
            </div>
            {loading && !overview ? (
              <div className="loading-inline">
                <span className="btn-spinner" />
                Loading shops…
              </div>
            ) : filteredShops.length === 0 ? (
              <div className="shop-empty">No visible shops for this filter.</div>
            ) : (
              <div className="marketplace-shop-grid">
                {filteredShops.map((shop) => {
                  const photo = mediaUrl(shop.shopPhotoUrl);
                  return (
                    <div key={shop.id} className="marketplace-shop-card">
                      <div
                        className="marketplace-shop-photo"
                        style={
                          photo
                            ? { backgroundImage: `url(${photo})` }
                            : undefined
                        }
                      >
                        {!photo
                          ? (shop.shopName || '?').charAt(0).toUpperCase()
                          : null}
                      </div>
                      <div className="marketplace-shop-copy">
                        <strong>{shop.shopName}</strong>
                        <span>
                          {shop.category || '—'} · {shop.market || '—'}
                        </span>
                        <span>{shop.productCount ?? 0} products</span>
                        {shop.id ? (
                          <Link
                            href={`/vendors/${shop.id}`}
                            className="lc-panel-link"
                          >
                            Open shop
                          </Link>
                        ) : null}
                      </div>
                    </div>
                  );
                })}
              </div>
            )}
          </section>
        </StaggeredEntrance>
      ) : null}
    </div>
  );
}

export default function MarketplacePage() {
  return (
    <AdminShell>
      <Suspense fallback={null}>
        <MarketplaceContent />
      </Suspense>
    </AdminShell>
  );
}
