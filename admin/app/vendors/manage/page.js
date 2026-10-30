'use client';

import Link from 'next/link';
import { Fragment, Suspense, useEffect, useMemo, useState } from 'react';
import { useRouter, useSearchParams } from 'next/navigation';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import {
  MARKETS,
  SHOP_CATEGORIES,
  planLabel,
  statusBadgeClass,
} from '@/lib/vendorConstants';
import { apiRequest } from '@/lib/api';
import { useAdminRefreshTick } from '@/lib/adminAutoRefresh';

const STATUS_OPTIONS = [
  { value: 'active', label: 'Active' },
  { value: 'suspended', label: 'Suspended' },
  { value: 'all', label: 'All managed' },
];

function formatDate(value) {
  if (!value) return '—';
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return '—';
  return date.toLocaleDateString('en-IN', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
  });
}

function VendorManageContent() {
  const router = useRouter();
  const searchParams = useSearchParams();
  const [status, setStatus] = useState(searchParams.get('status') || 'active');
  const [market, setMarket] = useState(searchParams.get('market') || 'all');
  const [category, setCategory] = useState(searchParams.get('category') || 'all');
  const [sortBy, setSortBy] = useState(searchParams.get('sortBy') || 'newest');
  const [search, setSearch] = useState(searchParams.get('q') || '');
  const [vendors, setVendors] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [openId, setOpenId] = useState('');
  const refreshTick = useAdminRefreshTick();

  function syncUrl(next) {
    const params = new URLSearchParams();
    if (next.status && next.status !== 'active') params.set('status', next.status);
    if (next.market !== 'all') params.set('market', next.market);
    if (next.category !== 'all') params.set('category', next.category);
    if (next.sortBy && next.sortBy !== 'newest') params.set('sortBy', next.sortBy);
    if (next.search.trim()) params.set('q', next.search.trim());
    const query = params.toString();
    router.replace(query ? `/vendors/manage?${query}` : '/vendors/manage', {
      scroll: false,
    });
  }

  async function loadVendors() {
    setLoading(true);
    setError('');
    try {
      const params = new URLSearchParams();
      params.set('status', status === 'all' ? 'all' : status);
      if (market !== 'all') params.set('market', market);
      if (category !== 'all') params.set('category', category);
      const result = await apiRequest(`/api/admin/vendors?${params.toString()}`);
      const rows = (result.data?.vendors || []).filter(
        (vendor) => vendor.status !== 'pending'
      );
      setVendors(rows);
    } catch (err) {
      setError(err.message);
      setVendors([]);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadVendors();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [status, market, category, refreshTick]);

  const [dbCategories, setDbCategories] = useState([]);

  async function loadDbCategories() {
    try {
      const names = new Set();

      try {
        const result = await apiRequest('/api/admin/categories');
        const rawAdmin =
          result?.data?.categories ||
          result?.categories ||
          result?.data?.categoryNames ||
          (Array.isArray(result?.data) ? result.data : []);
        if (Array.isArray(rawAdmin)) {
          rawAdmin.forEach((item) => {
            const name =
              typeof item === 'object' && item !== null
                ? item.name || item.title || item.label
                : item;
            if (name && typeof name === 'string' && name.trim()) {
              names.add(name.trim());
            }
          });
        }
      } catch (_) {}

      try {
        const pubResult = await apiRequest('/api/categories');
        const rawPub =
          pubResult?.data?.categoryNames ||
          pubResult?.data?.categories ||
          pubResult?.categories ||
          (Array.isArray(pubResult?.data) ? pubResult.data : []);
        if (Array.isArray(rawPub)) {
          rawPub.forEach((item) => {
            const name =
              typeof item === 'object' && item !== null
                ? item.name || item.title || item.label
                : item;
            if (name && typeof name === 'string' && name.trim()) {
              names.add(name.trim());
            }
          });
        }
      } catch (_) {}

      const list = Array.from(names);
      if (list.length) {
        setDbCategories(list);
      }
    } catch (_) {}
  }

  useEffect(() => {
    loadDbCategories();
  }, []);

  const allMarketOptions = useMemo(() => {
    const fromVendors = vendors.map((v) => v.market?.trim()).filter(Boolean);
    const combined = Array.from(new Set([...MARKETS, ...fromVendors]));
    return combined.sort((a, b) => a.localeCompare(b));
  }, [vendors]);

  const allCategoryOptions = useMemo(() => {
    const fromVendors = vendors.map((v) => v.category?.trim()).filter(Boolean);
    const combined = Array.from(
      new Set([...dbCategories, ...SHOP_CATEGORIES, ...fromVendors])
    );
    return combined.sort((a, b) => a.localeCompare(b));
  }, [vendors, dbCategories]);

  const filtered = useMemo(() => {
    let list = vendors;
    const q = search.trim().toLowerCase();
    if (q) {
      list = list.filter((vendor) => {
        return (
          vendor.shopName?.toLowerCase().includes(q) ||
          vendor.ownerName?.toLowerCase().includes(q) ||
          vendor.shopId?.toLowerCase().includes(q) ||
          vendor.mobile?.includes(q) ||
          vendor.location?.toLowerCase().includes(q) ||
          vendor.market?.toLowerCase().includes(q)
        );
      });
    }

    return [...list].sort((a, b) => {
      if (sortBy === 'market') {
        const mA = (a.market || '').toLowerCase();
        const mB = (b.market || '').toLowerCase();
        if (mA !== mB) return mA.localeCompare(mB);
        return (a.shopName || '').localeCompare(b.shopName || '');
      }
      if (sortBy === 'name') {
        return (a.shopName || '').localeCompare(b.shopName || '');
      }
      if (sortBy === 'products') {
        return (Number(b.productCount) || 0) - (Number(a.productCount) || 0);
      }
      if (sortBy === 'oldest') {
        return new Date(a.createdAt || 0) - new Date(b.createdAt || 0);
      }
      return new Date(b.createdAt || 0) - new Date(a.createdAt || 0);
    });
  }, [vendors, search, sortBy]);

  const summary = useMemo(() => {
    const active = filtered.filter((v) => v.status === 'active').length;
    const suspended = filtered.filter((v) => v.status === 'suspended').length;
    const products = filtered.reduce(
      (sum, v) => sum + (Number(v.productCount) || 0),
      0
    );
    return {
      total: filtered.length,
      active,
      suspended,
      products,
    };
  }, [filtered]);

  return (
    <div className="vendor-manage-page">
      {error ? <div className="alert-inline alert-error">{error}</div> : null}

      <StaggeredEntrance index={0}>
        <div className="vendor-manage-summary">
          <div className="vendor-manage-summary-card is-primary">
            <span>Vendors</span>
            <strong>{loading ? '…' : summary.total}</strong>
          </div>
          <div className="vendor-manage-summary-card">
            <span>Active</span>
            <strong>{loading ? '…' : summary.active}</strong>
          </div>
          <div className="vendor-manage-summary-card">
            <span>Suspended</span>
            <strong>{loading ? '…' : summary.suspended}</strong>
          </div>
          <div className="vendor-manage-summary-card">
            <span>Products</span>
            <strong>{loading ? '…' : summary.products}</strong>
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
                syncUrl({ status: next, market, category, search });
              }}
            >
              {STATUS_OPTIONS.map((opt) => (
                <option key={opt.value} value={opt.value}>
                  {opt.label}
                </option>
              ))}
            </select>
          </label>
          <label>
            <span>Market</span>
            <select
              value={market}
              onChange={(e) => {
                const next = e.target.value;
                setMarket(next);
                syncUrl({ status, market: next, category, sortBy, search });
              }}
            >
              <option value="all">All markets</option>
              {allMarketOptions.map((item) => (
                <option key={item} value={item}>
                  {item}
                </option>
              ))}
            </select>
          </label>
          <label>
            <span>Category</span>
            <select
              value={category}
              onChange={(e) => {
                const next = e.target.value;
                setCategory(next);
                syncUrl({ status, market, category: next, sortBy, search });
              }}
            >
              <option value="all">All categories</option>
              {allCategoryOptions.map((item) => (
                <option key={item} value={item}>
                  {item}
                </option>
              ))}
            </select>
          </label>
          <label>
            <span>Sort By</span>
            <select
              value={sortBy}
              onChange={(e) => {
                const next = e.target.value;
                setSortBy(next);
                syncUrl({ status, market, category, sortBy: next, search });
              }}
            >
              <option value="newest">Newest first</option>
              <option value="market">Market (A–Z)</option>
              <option value="name">Shop Name (A–Z)</option>
              <option value="products">Most Products</option>
              <option value="oldest">Oldest first</option>
            </select>
          </label>
          <label className="vendor-manage-search">
            <span>Search</span>
            <input
              type="search"
              placeholder="Shop, owner, mobile, shop ID…"
              value={search}
              onChange={(e) => {
                setSearch(e.target.value);
                syncUrl({
                  status,
                  market,
                  category,
                  search: e.target.value,
                });
              }}
            />
          </label>
          <div className="vendor-manage-count">
            {loading
              ? 'Loading…'
              : `${summary.total} vendor${summary.total === 1 ? '' : 's'}`}
          </div>
        </div>
      </StaggeredEntrance>

      <StaggeredEntrance index={2}>
        <div className="table-card vendor-manage-table-wrap">
          <table className="data-table vendor-manage-table">
            <thead>
              <tr>
                <th>Shop</th>
                <th>Owner / mobile</th>
                <th>Market</th>
                <th>Category</th>
                <th>Plan</th>
                <th>Catalog</th>
                <th>Status</th>
                <th />
              </tr>
            </thead>
            <tbody>
              {loading ? (
                <tr>
                  <td colSpan={8}>Loading vendors…</td>
                </tr>
              ) : filtered.length === 0 ? (
                <tr>
                  <td colSpan={8}>No vendors match these filters.</td>
                </tr>
              ) : (
                filtered.map((vendor) => {
                  const open = openId === vendor._id;
                  return (
                    <Fragment key={vendor._id}>
                      <tr>
                        <td>
                          <strong className="vendor-manage-name">
                            {vendor.shopName}
                          </strong>
                          <span className="vendor-manage-sub">
                            {vendor.shopId}
                          </span>
                        </td>
                        <td>
                          <span className="vendor-manage-name">
                            {vendor.ownerName || '—'}
                          </span>
                          <span className="vendor-manage-sub">
                            {vendor.mobile || '—'}
                          </span>
                        </td>
                        <td>
                          <span className="vendor-manage-name">
                            {vendor.market || '—'}
                          </span>
                          {vendor.location ? (
                            <span className="vendor-manage-sub">
                              {vendor.location}
                            </span>
                          ) : null}
                        </td>
                        <td>{vendor.category || '—'}</td>
                        <td>{planLabel(vendor.subscriptionPlan)}</td>
                        <td>
                          <span className="vendor-manage-name">
                            {vendor.productCount ?? 0} products
                          </span>
                          <span className="vendor-manage-sub">
                            {vendor.categoryCount ?? 0} categories
                          </span>
                        </td>
                        <td>
                          <span className={statusBadgeClass(vendor.status)}>
                            {vendor.status}
                          </span>
                        </td>
                        <td className="vendor-manage-actions">
                          <button
                            type="button"
                            className="btn btn-ghost btn-compact"
                            onClick={() =>
                              setOpenId(open ? '' : vendor._id)
                            }
                          >
                            {open ? 'Hide' : 'Details'}
                          </button>
                          <Link
                            href={`/vendors/${vendor._id}`}
                            className="btn btn-primary btn-compact"
                          >
                            Open
                          </Link>
                        </td>
                      </tr>
                      {open ? (
                        <tr className="vendor-manage-detail-row">
                          <td colSpan={8}>
                            <div className="vendor-manage-detail">
                              <div>
                                <strong>Shop</strong>
                                <p>
                                  {vendor.shopName} ({vendor.shopId})
                                </p>
                              </div>
                              <div>
                                <strong>Owner</strong>
                                <p>{vendor.ownerName || '—'}</p>
                              </div>
                              <div>
                                <strong>Mobile</strong>
                                <p>{vendor.mobile || '—'}</p>
                              </div>
                              <div>
                                <strong>Market / location</strong>
                                <p>
                                  {[vendor.market, vendor.location]
                                    .filter(Boolean)
                                    .join(' · ') || '—'}
                                </p>
                              </div>
                              <div>
                                <strong>Category</strong>
                                <p>{vendor.category || '—'}</p>
                              </div>
                              <div>
                                <strong>Subscription</strong>
                                <p>
                                  {planLabel(vendor.subscriptionPlan)}
                                  {vendor.subscriptionActive
                                    ? ' · Active'
                                    : ' · Inactive'}
                                  {vendor.subscriptionExpiresAt
                                    ? ` · Expires ${formatDate(
                                        vendor.subscriptionExpiresAt
                                      )}`
                                    : ''}
                                </p>
                              </div>
                              <div>
                                <strong>Sales</strong>
                                <p>
                                  Units {vendor.unitsSold ?? 0} · Orders{' '}
                                  {vendor.completedOrdersCount ?? 0}
                                </p>
                              </div>
                              <div>
                                <strong>Joined</strong>
                                <p>{formatDate(vendor.createdAt)}</p>
                              </div>
                              <div className="vendor-manage-detail-wide">
                                <strong>Description</strong>
                                <p>{vendor.description || '—'}</p>
                              </div>
                              <div className="vendor-manage-detail-wide">
                                <Link
                                  href={`/vendors/${vendor._id}`}
                                  className="lc-panel-link"
                                >
                                  Open full vendor page
                                </Link>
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

export default function VendorManagePage() {
  return (
    <Suspense fallback={null}>
      <VendorManageContent />
    </Suspense>
  );
}
