'use client';

import { Fragment, Suspense, useEffect, useMemo, useState } from 'react';
import { useRouter, useSearchParams } from 'next/navigation';
import AdminShell from '@/components/AdminShell';
import PremiumButton from '@/components/ui/PremiumButton';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import { apiRequest } from '@/lib/api';
import { useAdminRefreshTick } from '@/lib/adminAutoRefresh';

const STATUS_OPTIONS = [
  { value: 'all', label: 'All' },
  { value: 'active', label: 'Active' },
  { value: 'inactive', label: 'Inactive' },
];

const APP_OPTIONS = [
  {
    value: 'customer',
    label: 'Customer app',
    hint: 'Cart checkout discount',
  },
  {
    value: 'vendor',
    label: 'Vendor app',
    hint: 'Subscription payment discount',
  },
  {
    value: 'rider',
    label: 'Delivery / Rider app',
    hint: 'Promo credit (₹) on redeem',
  },
];

const emptyForm = {
  code: '',
  description: '',
  apps: ['customer'],
  maxRedemptions: '100',
  quantity: '1',
  discountType: 'fixed',
  discountValue: '',
  minOrderAmount: '0',
  expiresAt: '',
  isActive: true,
};

function formatDateTime(value) {
  if (!value) return '—';
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return '—';
  return date.toLocaleString('en-IN', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
}

function formatDiscount(row) {
  if (row.discountType === 'percent') {
    return `${row.discountValue}% off`;
  }
  return `₹${Number(row.discountValue || 0).toLocaleString('en-IN')} off`;
}

function appLabel(value) {
  return APP_OPTIONS.find((opt) => opt.value === value)?.label || value;
}

function CouponsContent() {
  const router = useRouter();
  const searchParams = useSearchParams();
  const [status, setStatus] = useState(searchParams.get('status') || 'all');
  const [search, setSearch] = useState(searchParams.get('q') || '');
  const [coupons, setCoupons] = useState([]);
  const [form, setForm] = useState(emptyForm);
  const [editingId, setEditingId] = useState('');
  const [openId, setOpenId] = useState('');
  const [error, setError] = useState('');
  const [message, setMessage] = useState('');
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [busyId, setBusyId] = useState('');
  const [showForm, setShowForm] = useState(false);
  const refreshTick = useAdminRefreshTick();

  function syncUrl(next) {
    const params = new URLSearchParams();
    if (next.status && next.status !== 'all') params.set('status', next.status);
    if (next.search.trim()) params.set('q', next.search.trim());
    const query = params.toString();
    router.replace(query ? `/coupons?${query}` : '/coupons', { scroll: false });
  }

  async function load() {
    setLoading(true);
    setError('');
    try {
      const params = new URLSearchParams();
      params.set('limit', '100');
      if (status !== 'all') params.set('status', status);
      if (search.trim()) params.set('q', search.trim());
      const result = await apiRequest(`/api/admin/coupons?${params.toString()}`);
      setCoupons(result.data?.coupons || []);
    } catch (err) {
      setError(err.message || 'Failed to load coupons');
      setCoupons([]);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    load();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [status, refreshTick]);

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    if (!q) return coupons;
    return coupons.filter(
      (row) =>
        row.code?.toLowerCase().includes(q) ||
        row.description?.toLowerCase().includes(q) ||
        (row.apps || []).some((app) => appLabel(app).toLowerCase().includes(q))
    );
  }, [coupons, search]);

  const showing = filtered.length;

  function resetForm() {
    setForm(emptyForm);
    setEditingId('');
  }

  function startCreate() {
    resetForm();
    setShowForm(true);
    setMessage('');
    setError('');
  }

  function startEdit(row) {
    setEditingId(row.id);
    setShowForm(true);
    setForm({
      code: row.code || '',
      description: row.description || '',
      apps: row.apps?.length ? [...row.apps] : ['customer'],
      maxRedemptions: String(row.maxRedemptions ?? 100),
      quantity: '1',
      discountType: row.discountType || 'fixed',
      discountValue: String(row.discountValue ?? ''),
      minOrderAmount: String(row.minOrderAmount ?? 0),
      expiresAt: row.expiresAt
        ? new Date(row.expiresAt).toISOString().slice(0, 10)
        : '',
      isActive: row.isActive !== false,
    });
    setMessage('');
    setError('');
  }

  function toggleApp(value) {
    setForm((prev) => {
      const has = prev.apps.includes(value);
      const apps = has
        ? prev.apps.filter((app) => app !== value)
        : [...prev.apps, value];
      return { ...prev, apps };
    });
  }

  async function saveCoupon(event) {
    event.preventDefault();
    if (!form.apps.length) {
      setError('Select at least one app where this coupon can be used.');
      return;
    }
    setSaving(true);
    setError('');
    setMessage('');
    try {
      const payload = {
        code: form.code.trim(),
        description: form.description.trim(),
        apps: form.apps,
        maxRedemptions: Number(form.maxRedemptions),
        discountType: form.discountType,
        discountValue: Number(form.discountValue),
        minOrderAmount: Number(form.minOrderAmount || 0),
        expiresAt: form.expiresAt || null,
        isActive: form.isActive,
      };

      if (editingId) {
        await apiRequest(`/api/admin/coupons/${editingId}`, {
          method: 'PATCH',
          body: JSON.stringify(payload),
        });
        setMessage('Coupon updated.');
      } else {
        const result = await apiRequest('/api/admin/coupons', {
          method: 'POST',
          body: JSON.stringify({
            ...payload,
            quantity: Number(form.quantity || 1),
          }),
        });
        const count = result.data?.coupons?.length || 1;
        setMessage(
          count > 1 ? `${count} coupons generated.` : 'Coupon generated.'
        );
      }

      resetForm();
      setShowForm(false);
      await load();
    } catch (err) {
      setError(err.message || 'Could not save coupon');
    } finally {
      setSaving(false);
    }
  }

  async function toggleActive(row) {
    setBusyId(row.id);
    setError('');
    try {
      await apiRequest(`/api/admin/coupons/${row.id}`, {
        method: 'PATCH',
        body: JSON.stringify({ isActive: !row.isActive }),
      });
      await load();
    } catch (err) {
      setError(err.message || 'Could not update coupon');
    } finally {
      setBusyId('');
    }
  }

  async function removeCoupon(row) {
    if (!window.confirm(`Delete coupon ${row.code}?`)) return;
    setBusyId(row.id);
    setError('');
    setMessage('');
    try {
      await apiRequest(`/api/admin/coupons/${row.id}`, { method: 'DELETE' });
      if (editingId === row.id) {
        resetForm();
        setShowForm(false);
      }
      setMessage('Coupon deleted.');
      await load();
    } catch (err) {
      setError(err.message || 'Could not delete coupon');
    } finally {
      setBusyId('');
    }
  }

  return (
    <div className="vendor-manage-page">
      {error ? <div className="alert-inline alert-error">{error}</div> : null}
      {message ? <div className="alert-inline alert-success">{message}</div> : null}

      <StaggeredEntrance index={0}>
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
              placeholder="Code, description, app…"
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
              : `${showing} coupon${showing === 1 ? '' : 's'}`}
          </div>
          <PremiumButton
            label={loading ? 'Refreshing…' : 'Refresh'}
            variant="ghost"
            showArrow={false}
            compact
            disabled={loading}
            onClick={load}
          />
          <PremiumButton
            label={showForm && !editingId ? 'Hide form' : 'Generate coupon'}
            compact
            showArrow={false}
            onClick={() => {
              if (showForm && !editingId) {
                setShowForm(false);
                resetForm();
              } else {
                startCreate();
              }
            }}
          />
        </div>
      </StaggeredEntrance>

      {showForm ? (
        <StaggeredEntrance index={1}>
          <form
            className="table-card"
            style={{ padding: 18, marginBottom: 16 }}
            onSubmit={saveCoupon}
          >
            <strong style={{ display: 'block', marginBottom: 12 }}>
              {editingId ? 'Edit coupon' : 'Generate coupon'}
            </strong>
            <div className="vendor-manage-detail">
              <label>
                <strong>Code</strong>
                <input
                  className="input"
                  required
                  placeholder="FIRST100"
                  value={form.code}
                  onChange={(e) =>
                    setForm((prev) => ({
                      ...prev,
                      code: e.target.value.toUpperCase(),
                    }))
                  }
                  style={{ marginTop: 6, width: '100%' }}
                />
              </label>
              <label>
                <strong>Total uses (unique users)</strong>
                <input
                  className="input"
                  required
                  type="number"
                  min={1}
                  placeholder="100"
                  value={form.maxRedemptions}
                  onChange={(e) =>
                    setForm((prev) => ({
                      ...prev,
                      maxRedemptions: e.target.value,
                    }))
                  }
                  style={{ marginTop: 6, width: '100%' }}
                />
                <span className="vendor-manage-sub">
                  e.g. 100 = 100 different logged-in users can apply once each
                </span>
              </label>
              {!editingId ? (
                <label>
                  <strong>How many codes to generate</strong>
                  <input
                    className="input"
                    type="number"
                    min={1}
                    max={200}
                    value={form.quantity}
                    onChange={(e) =>
                      setForm((prev) => ({
                        ...prev,
                        quantity: e.target.value,
                      }))
                    }
                    style={{ marginTop: 6, width: '100%' }}
                  />
                  <span className="vendor-manage-sub">
                    1 = single code. 5 = CODE, CODE-2 … CODE-5 (same rules)
                  </span>
                </label>
              ) : null}
              <label>
                <strong>Discount type</strong>
                <select
                  className="input"
                  value={form.discountType}
                  onChange={(e) =>
                    setForm((prev) => ({
                      ...prev,
                      discountType: e.target.value,
                    }))
                  }
                  style={{ marginTop: 6, width: '100%' }}
                >
                  <option value="fixed">Fixed ₹ off</option>
                  <option value="percent">Percent % off</option>
                </select>
              </label>
              <label>
                <strong>
                  {form.discountType === 'percent'
                    ? 'Percent value'
                    : 'Amount (₹)'}
                </strong>
                <input
                  className="input"
                  required
                  type="number"
                  min={0}
                  step="0.01"
                  value={form.discountValue}
                  onChange={(e) =>
                    setForm((prev) => ({
                      ...prev,
                      discountValue: e.target.value,
                    }))
                  }
                  style={{ marginTop: 6, width: '100%' }}
                />
              </label>
              <label>
                <strong>Min order (₹)</strong>
                <input
                  className="input"
                  type="number"
                  min={0}
                  value={form.minOrderAmount}
                  onChange={(e) =>
                    setForm((prev) => ({
                      ...prev,
                      minOrderAmount: e.target.value,
                    }))
                  }
                  style={{ marginTop: 6, width: '100%' }}
                />
              </label>
              <label>
                <strong>Expires on</strong>
                <input
                  className="input"
                  type="date"
                  value={form.expiresAt}
                  onChange={(e) =>
                    setForm((prev) => ({
                      ...prev,
                      expiresAt: e.target.value,
                    }))
                  }
                  style={{ marginTop: 6, width: '100%' }}
                />
              </label>

              <div className="vendor-manage-detail-wide">
                <strong>Where can this be used?</strong>
                <p className="muted" style={{ margin: '6px 0 0', fontSize: 12 }}>
                  One coupon collection on Main API. Pick apps carefully —
                  customer = checkout discount, vendor = subscription
                  discount, rider = promo credit.
                </p>
                <div
                  style={{
                    display: 'flex',
                    flexWrap: 'wrap',
                    gap: 12,
                    marginTop: 8,
                  }}
                >
                  {APP_OPTIONS.map((opt) => (
                    <label
                      key={opt.value}
                      style={{
                        display: 'inline-flex',
                        alignItems: 'flex-start',
                        gap: 8,
                        fontSize: 13,
                      }}
                    >
                      <input
                        type="checkbox"
                        checked={form.apps.includes(opt.value)}
                        onChange={() => toggleApp(opt.value)}
                        style={{ marginTop: 3 }}
                      />
                      <span>
                        <strong>{opt.label}</strong>
                        <span
                          className="vendor-manage-sub"
                          style={{ display: 'block' }}
                        >
                          {opt.hint}
                        </span>
                      </span>
                    </label>
                  ))}
                </div>
              </div>

              <div className="vendor-manage-detail-wide">
                <strong>Usage description</strong>
                <textarea
                  className="input"
                  rows={3}
                  placeholder="What this coupon is for / how ops should use it"
                  value={form.description}
                  onChange={(e) =>
                    setForm((prev) => ({
                      ...prev,
                      description: e.target.value,
                    }))
                  }
                  style={{ marginTop: 8, width: '100%', resize: 'vertical' }}
                />
              </div>

              <div className="vendor-manage-detail-wide">
                <label
                  style={{
                    display: 'inline-flex',
                    alignItems: 'center',
                    gap: 8,
                    fontSize: 13,
                  }}
                >
                  <input
                    type="checkbox"
                    checked={form.isActive}
                    onChange={(e) =>
                      setForm((prev) => ({
                        ...prev,
                        isActive: e.target.checked,
                      }))
                    }
                  />
                  Active (apps can apply this coupon)
                </label>
                <div className="delivery-order-actions" style={{ marginTop: 12 }}>
                  <PremiumButton
                    label={
                      saving
                        ? 'Saving…'
                        : editingId
                          ? 'Save changes'
                          : 'Generate'
                    }
                    compact
                    disabled={saving}
                    loading={saving}
                    type="submit"
                  />
                  <PremiumButton
                    label="Cancel"
                    variant="ghost"
                    showArrow={false}
                    compact
                    disabled={saving}
                    onClick={() => {
                      resetForm();
                      setShowForm(false);
                    }}
                  />
                </div>
              </div>
            </div>
          </form>
        </StaggeredEntrance>
      ) : null}

      <StaggeredEntrance index={2}>
        <div className="table-card vendor-manage-table-wrap">
          <table className="data-table vendor-manage-table">
            <thead>
              <tr>
                <th>Code</th>
                <th>Apps</th>
                <th>Discount</th>
                <th>Used / Total</th>
                <th>Left</th>
                <th>Status</th>
                <th />
              </tr>
            </thead>
            <tbody>
              {loading ? (
                <tr>
                  <td colSpan={7}>Loading coupons…</td>
                </tr>
              ) : filtered.length === 0 ? (
                <tr>
                  <td colSpan={7}>
                    No coupons yet. Tap Generate coupon — e.g. FIRST100 with
                    Total uses = 100.
                  </td>
                </tr>
              ) : (
                filtered.map((row) => {
                  const open = openId === row.id;
                  return (
                    <Fragment key={row.id}>
                      <tr>
                        <td>
                          <strong className="vendor-manage-name">
                            {row.code}
                          </strong>
                          <span className="vendor-manage-sub">
                            {(row.description || 'No description').slice(0, 64)}
                            {(row.description || '').length > 64 ? '…' : ''}
                          </span>
                        </td>
                        <td>
                          <span className="vendor-manage-sub">
                            {(row.apps || []).map(appLabel).join(', ') || '—'}
                          </span>
                        </td>
                        <td>{formatDiscount(row)}</td>
                        <td>
                          <strong className="vendor-manage-name">
                            {row.usedCount} / {row.maxRedemptions}
                          </strong>
                        </td>
                        <td>
                          <strong>{row.remaining}</strong>
                        </td>
                        <td>
                          <button
                            type="button"
                            className={`coupon-status-switch${
                              row.isActive ? ' is-on' : ''
                            }`}
                            role="switch"
                            aria-checked={row.isActive}
                            disabled={busyId === row.id}
                            title={
                              row.isActive
                                ? 'Click to deactivate'
                                : 'Click to activate'
                            }
                            onClick={() => toggleActive(row)}
                          >
                            <span className="coupon-status-switch-track">
                              <span className="coupon-status-switch-knob" />
                            </span>
                            <span className="coupon-status-switch-label">
                              {busyId === row.id
                                ? '…'
                                : row.isActive
                                  ? 'Active'
                                  : 'Inactive'}
                            </span>
                          </button>
                        </td>
                        <td className="vendor-manage-actions">
                          <button
                            type="button"
                            className="btn btn-ghost btn-compact"
                            onClick={() => setOpenId(open ? '' : row.id)}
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
                                <strong>Code</strong>
                                <p>{row.code}</p>
                              </div>
                              <div>
                                <strong>Generated slots</strong>
                                <p>{row.maxRedemptions}</p>
                              </div>
                              <div>
                                <strong>Used</strong>
                                <p>{row.usedCount}</p>
                              </div>
                              <div>
                                <strong>Remaining</strong>
                                <p>{row.remaining}</p>
                              </div>
                              <div>
                                <strong>Discount</strong>
                                <p>{formatDiscount(row)}</p>
                              </div>
                              <div>
                                <strong>Min order</strong>
                                <p>
                                  ₹
                                  {Number(
                                    row.minOrderAmount || 0
                                  ).toLocaleString('en-IN')}
                                </p>
                              </div>
                              <div>
                                <strong>Expires</strong>
                                <p>
                                  {row.expiresAt
                                    ? formatDateTime(row.expiresAt)
                                    : 'No expiry'}
                                </p>
                              </div>
                              <div>
                                <strong>Created</strong>
                                <p>{formatDateTime(row.createdAt)}</p>
                              </div>
                              <div className="vendor-manage-detail-wide">
                                <strong>Apps</strong>
                                <p>
                                  {(row.apps || []).map(appLabel).join(' · ') ||
                                    '—'}
                                </p>
                              </div>
                              <div className="vendor-manage-detail-wide">
                                <strong>Usage description</strong>
                                <p>{row.description || '—'}</p>
                              </div>
                              <div className="vendor-manage-detail-wide">
                                <strong>Actions</strong>
                                <div className="delivery-order-actions">
                                  <PremiumButton
                                    label="Edit"
                                    compact
                                    showArrow={false}
                                    disabled={busyId === row.id}
                                    onClick={() => startEdit(row)}
                                  />
                                  <PremiumButton
                                    label={
                                      row.isActive ? 'Deactivate' : 'Activate'
                                    }
                                    variant="ghost"
                                    compact
                                    showArrow={false}
                                    disabled={busyId === row.id}
                                    onClick={() => toggleActive(row)}
                                  />
                                  <PremiumButton
                                    label="Delete"
                                    variant="danger"
                                    compact
                                    showArrow={false}
                                    disabled={
                                      busyId === row.id || row.usedCount > 0
                                    }
                                    onClick={() => removeCoupon(row)}
                                  />
                                </div>
                                {row.usedCount > 0 ? (
                                  <p className="muted" style={{ marginTop: 8 }}>
                                    Used coupons cannot be deleted — deactivate
                                    instead.
                                  </p>
                                ) : null}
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

export default function CouponsPage() {
  return (
    <AdminShell>
      <Suspense fallback={null}>
        <CouponsContent />
      </Suspense>
    </AdminShell>
  );
}
