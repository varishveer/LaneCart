'use client';

import { useEffect, useState } from 'react';
import Link from 'next/link';
import PremiumButton from '@/components/ui/PremiumButton';
import StatCard from '@/components/ui/StatCard';
import { MARKETS as PRESET_MARKETS } from '@/lib/vendorConstants';
import { apiMultipart, apiRequest, resolveMediaUrl } from '@/lib/api';

const CATEGORIES = [
  'Chikan & Embroidery',
  'Artificial Jewelry & Accessories',
  'Decorative Items',
  'Toys & Gift Shop',
  "Women's Clothing",
];

const PLANS = [
  { value: 'basic', label: 'Basic (₹149/mo)' },
  { value: 'standard', label: 'Standard (₹249/mo)' },
  { value: 'gold', label: 'Gold (₹349/mo)' },
];

function statusBadgeClass(status) {
  if (status === 'active') return 'badge badge-approved';
  if (status === 'pending') return 'badge badge-pending';
  if (status === 'suspended') return 'badge badge-rejected';
  return 'badge badge-rejected';
}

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

export default function VendorProfilePanel({ vendorId, onUpdated, compact = false, hideStats = false }) {
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState('');
  const [message, setMessage] = useState('');
  const [profile, setProfile] = useState(null);
  const [stats, setStats] = useState(null);
  const [billing, setBilling] = useState(null);
  const [monthlySales, setMonthlySales] = useState([]);
  const [revealCode, setRevealCode] = useState('');
  const [passwordVisible, setPasswordVisible] = useState(false);

  const [dbCategories, setDbCategories] = useState([]);
  const [dbMarkets, setDbMarkets] = useState([]);
  const [isCustomCategory, setIsCustomCategory] = useState(false);
  const [isCustomMarket, setIsCustomMarket] = useState(false);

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

  async function loadDbMarkets() {
    try {
      const names = new Set();

      try {
        const result = await apiRequest('/api/admin/markets');
        const rawAdmin =
          result?.data?.markets ||
          result?.markets ||
          result?.data?.marketNames ||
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
        const pubResult = await apiRequest('/api/markets');
        const rawPub =
          pubResult?.data?.marketNames ||
          pubResult?.data?.markets ||
          pubResult?.markets ||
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
        setDbMarkets(list);
      }
    } catch (_) {}
  }

  function getCategoryOptions(current) {
    const combined = Array.from(
      new Set([
        ...dbCategories,
        ...CATEGORIES,
        ...(current ? [current] : []),
      ])
    ).filter(Boolean);
    return combined.sort((a, b) => a.localeCompare(b));
  }

  function getMarketOptions(current) {
    const combined = Array.from(
      new Set([
        ...dbMarkets,
        ...PRESET_MARKETS,
        ...(current ? [current] : []),
      ])
    ).filter(Boolean);
    return combined.sort((a, b) => a.localeCompare(b));
  }

  const [form, setForm] = useState({
    shopName: '',
    shopTagline: '',
    ownerName: '',
    mobile: '',
    category: '',
    market: PRESET_MARKETS[0],
    location: '',
    description: '',
    subscriptionPlan: 'standard',
  });
  const [paymentUtrId, setPaymentUtrId] = useState('');
  const [newPassword, setNewPassword] = useState('');
  const resolvedShopPhotoUrl = resolveMediaUrl(profile?.shopPhotoUrl);
  const resolvedPaymentQrUrl = resolveMediaUrl(profile?.paymentQrUrl);

  async function loadProfile() {
    if (!vendorId) return;
    setLoading(true);
    setError('');
    try {
      const result = await apiRequest(`/api/admin/vendors/${vendorId}/profile`);
      const data = result.data || {};
      const p = data.profile || {};
      setProfile(p);
      setStats(data.stats || null);
      setBilling(data.billing || p.billing || null);
      setMonthlySales(data.monthlySales || []);
      setPasswordVisible(false);
      setForm({
        shopName: p.shopName || '',
        shopTagline: p.shopTagline || '',
        ownerName: p.ownerName || '',
        mobile: p.mobile || '',
        category: p.category || '',
        market: p.market || PRESET_MARKETS[0],
        location: p.location || '',
        description: p.description || '',
        subscriptionPlan: p.subscriptionPlan || 'standard',
      });
      setPaymentUtrId(p.paymentUtrId || '');
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadDbCategories();
    loadDbMarkets();
    loadProfile();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [vendorId]);

  function updateField(key, value) {
    setForm((prev) => ({ ...prev, [key]: value }));
  }

  async function saveProfile(event) {
    event.preventDefault();
    setSaving(true);
    setError('');
    setMessage('');
    try {
      const result = await apiRequest(`/api/admin/vendors/${vendorId}/profile`, {
        method: 'PATCH',
        body: JSON.stringify(form),
      });
      applyResponse(result.data);
      setMessage('Vendor profile saved — changes sync to the vendor app');
      onUpdated?.();
    } catch (err) {
      setError(err.message);
    } finally {
      setSaving(false);
    }
  }

  async function saveBillingMode(nextMode) {
    setSaving(true);
    setError('');
    setMessage('');
    try {
      const result = await apiRequest(
        `/api/admin/vendors/${vendorId}/profile/billing-mode`,
        {
          method: 'PATCH',
          body: JSON.stringify({ billingMode: nextMode }),
        }
      );
      applyResponse(result.data);
      setMessage(result.message || 'Billing mode updated');
      onUpdated?.();
    } catch (err) {
      setError(err.message);
    } finally {
      setSaving(false);
    }
  }

  async function deactivateSubscription() {
    setSaving(true);
    setError('');
    setMessage('');
    try {
      const result = await apiRequest(
        `/api/admin/vendors/${vendorId}/profile/subscription`,
        {
          method: 'PATCH',
          body: JSON.stringify({
            subscriptionPlan: form.subscriptionPlan || profile?.subscriptionPlan || 'standard',
            activate: false,
          }),
        }
      );
      applyResponse(result.data);
      setMessage(result.message || 'Subscription deactivated — vendor is offline');
      onUpdated?.();
    } catch (err) {
      setError(err.message);
    } finally {
      setSaving(false);
    }
  }

  async function activateSubscriptionPlan() {
    const plan = form.subscriptionPlan || profile?.subscriptionPlan || 'standard';
    setSaving(true);
    setError('');
    setMessage('');
    try {
      const result = await apiRequest(
        `/api/admin/vendors/${vendorId}/profile/subscription`,
        {
          method: 'PATCH',
          body: JSON.stringify({
            subscriptionPlan: plan,
            activate: true,
          }),
        }
      );
      applyResponse(result.data);
      setMessage(
        result.message ||
          'Subscription plan activated for this vendor (10-unit unlock bypassed)'
      );
      onUpdated?.();
    } catch (err) {
      setError(err.message);
    } finally {
      setSaving(false);
    }
  }

  async function resetPassword(event) {
    event.preventDefault();
    if (newPassword.length < 6) {
      setError('Password must be at least 6 characters');
      return;
    }
    setSaving(true);
    setError('');
    setMessage('');
    try {
      const result = await apiRequest(
        `/api/admin/vendors/${vendorId}/profile/password`,
        {
          method: 'PATCH',
          body: JSON.stringify({ newPassword }),
        }
      );
      applyResponse(result.data);
      setNewPassword('');
      setPasswordVisible(false);
      setMessage('Vendor password reset. Use reveal code to view login password.');
      onUpdated?.();
    } catch (err) {
      setError(err.message);
    } finally {
      setSaving(false);
    }
  }

  async function toggleStatus(nextStatus) {
    setSaving(true);
    setError('');
    setMessage('');
    try {
      const result = await apiRequest(
        `/api/admin/vendors/${vendorId}/profile/status`,
        {
          method: 'PATCH',
          body: JSON.stringify({ status: nextStatus }),
        }
      );
      applyResponse(result.data);
      setMessage(
        nextStatus === 'suspended'
          ? 'Vendor suspended — they cannot login'
          : 'Vendor reactivated'
      );
      onUpdated?.();
    } catch (err) {
      setError(err.message);
    } finally {
      setSaving(false);
    }
  }

  async function uploadPhoto(event) {
    const file = event.target.files?.[0];
    if (!file) return;
    setSaving(true);
    setError('');
    setMessage('');
    try {
      const body = new FormData();
      body.append('shopPhoto', file);
      const result = await apiMultipart(
        `/api/admin/vendors/${vendorId}/profile/photo`,
        { method: 'PATCH', formData: body }
      );
      applyResponse(result.data);
      setMessage('Profile photo updated');
      onUpdated?.();
    } catch (err) {
      setError(err.message);
    } finally {
      setSaving(false);
      event.target.value = '';
    }
  }

  async function removePhoto() {
    setSaving(true);
    setError('');
    setMessage('');
    try {
      const result = await apiRequest(
        `/api/admin/vendors/${vendorId}/profile/photo`,
        { method: 'DELETE' }
      );
      applyResponse(result.data);
      setMessage('Profile photo removed');
      onUpdated?.();
    } catch (err) {
      setError(err.message);
    } finally {
      setSaving(false);
    }
  }

  async function uploadPaymentQr(event) {
    const file = event.target.files?.[0];
    if (!file) return;
    setSaving(true);
    setError('');
    setMessage('');
    try {
      const body = new FormData();
      body.append('paymentQr', file);
      const result = await apiMultipart(
        `/api/admin/vendors/${vendorId}/profile/payment-qr`,
        { method: 'PATCH', formData: body }
      );
      applyResponse(result.data);
      setMessage('Payment QR uploaded — can be replaced anytime');
      onUpdated?.();
    } catch (err) {
      setError(err.message);
    } finally {
      setSaving(false);
      event.target.value = '';
    }
  }

  async function removePaymentQr() {
    setSaving(true);
    setError('');
    setMessage('');
    try {
      const result = await apiRequest(
        `/api/admin/vendors/${vendorId}/profile/payment-qr`,
        { method: 'DELETE' }
      );
      applyResponse(result.data);
      setMessage('Payment QR removed');
      onUpdated?.();
    } catch (err) {
      setError(err.message);
    } finally {
      setSaving(false);
    }
  }

  async function savePaymentUtrId(event) {
    event?.preventDefault?.();
    setSaving(true);
    setError('');
    setMessage('');
    try {
      const result = await apiRequest(`/api/admin/vendors/${vendorId}/profile`, {
        method: 'PATCH',
        body: JSON.stringify({ paymentUtrId: paymentUtrId.trim() }),
      });
      applyResponse(result.data);
      setMessage(
        paymentUtrId.trim()
          ? 'UTR ID saved — can be replaced anytime'
          : 'UTR ID cleared'
      );
      onUpdated?.();
    } catch (err) {
      setError(err.message);
    } finally {
      setSaving(false);
    }
  }

  async function clearPaymentUtrId() {
    setPaymentUtrId('');
    setSaving(true);
    setError('');
    setMessage('');
    try {
      const result = await apiRequest(`/api/admin/vendors/${vendorId}/profile`, {
        method: 'PATCH',
        body: JSON.stringify({ paymentUtrId: '' }),
      });
      applyResponse(result.data);
      setMessage('UTR ID cleared');
      onUpdated?.();
    } catch (err) {
      setError(err.message);
    } finally {
      setSaving(false);
    }
  }

  async function revealPassword() {
    setSaving(true);
    setError('');
    setMessage('');
    try {
      const result = await apiRequest(
        `/api/admin/vendors/${vendorId}/profile/reveal-password`,
        {
          method: 'POST',
          body: JSON.stringify({ code: revealCode }),
        }
      );
      applyResponse(result.data);
      setPasswordVisible(true);
      setMessage('Password revealed for this session.');
    } catch (err) {
      setError(err.message);
      setPasswordVisible(false);
    } finally {
      setSaving(false);
    }
  }

  function applyResponse(data) {
    if (!data) return;
    const p = data.profile || data;
    setProfile(p);
    if (!p.loginPassword) setPasswordVisible(false);
    if (data.stats) setStats(data.stats);
    if (data.billing) setBilling(data.billing);
    if (data.monthlySales) setMonthlySales(data.monthlySales);
    setForm((prev) => ({
      ...prev,
      shopName: p.shopName || prev.shopName,
      shopTagline: p.shopTagline || prev.shopTagline,
      ownerName: p.ownerName || prev.ownerName,
      mobile: p.mobile || prev.mobile,
      category: p.category || prev.category,
      market: p.market || prev.market,
      location: p.location || prev.location,
      description: p.description || prev.description,
      subscriptionPlan: p.subscriptionPlan || prev.subscriptionPlan,
    }));
    if (p.paymentUtrId !== undefined) {
      setPaymentUtrId(p.paymentUtrId || '');
    }
  }

  if (loading) {
    return (
      <div className="loading-inline">
        <span className="btn-spinner" />
        Loading vendor profile...
      </div>
    );
  }

  if (!profile) {
    return (
      <div style={{ padding: 16 }}>
        <p className="error" style={{ marginBottom: 12 }}>
          {error || 'Could not load vendor profile.'}
        </p>
        <PremiumButton label="Retry Loading Profile" onClick={loadProfile} compact />
      </div>
    );
  }

  return (
    <div className={`vendor-profile-panel${compact ? ' compact' : ''}`} style={{ marginTop: compact ? 0 : 16 }}>
      {error ? <p className="error">{error}</p> : null}
      {message ? <p className="success-text">{message}</p> : null}

      {!compact ? (
        <div
          style={{
            display: 'flex',
            justifyContent: 'space-between',
            alignItems: 'center',
            gap: 12,
            flexWrap: 'wrap',
            marginBottom: 12,
          }}
        >
          <h2 className="heading-serif heading-serif-md" style={{ margin: 0 }}>Vendor Profile</h2>
          <div style={{ display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap' }}>
            <span className="muted" style={{ fontSize: 12, fontWeight: 600 }}>
              {profile.shopId}
            </span>
            <span className={statusBadgeClass(profile.status)}>
              {profile.status}
            </span>
          </div>
        </div>
      ) : null}

      {!hideStats ? (
        <div className="grid-stats stats-compact" style={{ marginTop: 0, marginBottom: compact ? 12 : 16 }}>
          <StatCard label="Total Orders" value={stats?.totalOrders ?? 0} icon="orders" accent="purple" compact={compact} />
          <StatCard label="Monthly Sales" value={`₹${stats?.monthlySales ?? 0}`} icon="sales" accent="neon" compact={compact} />
          <StatCard
            label="Units Sold"
            value={`${billing?.unitsSold ?? 0}/${billing?.subscriptionUnlockThreshold ?? 10}`}
            icon="total"
            accent="gold"
            compact={compact}
          />
          <StatCard
            label="Delivered Orders"
            value={billing?.completedOrdersCount ?? 0}
            icon="orders"
            accent="purple"
            compact={compact}
          />
        </div>
      ) : null}

      <div className={`card${compact ? ' compact shop-profile-card' : ' section-gap'}`} style={{ padding: compact ? undefined : 16, marginBottom: compact ? 12 : 16 }}>
        <div className={compact ? 'shop-panel-head' : undefined}>
          <h3 className="heading-serif heading-serif-sm" style={{ marginTop: 0 }}>
            Billing mode
          </h3>
          {compact ? (
            <p>Free plan until unlock, or activate a paid plan anytime.</p>
          ) : (
            <p className="muted" style={{ fontSize: 12, marginTop: 0, marginBottom: compact ? 8 : 0 }}>
              Free plan applies until the vendor sells {billing?.subscriptionUnlockThreshold ?? 10} product units
              (automatic unlock). Admin can bypass that rule anytime by activating a plan below for this vendor.
            </p>
          )}
        </div>
        {!compact ? null : (
          <p className="muted shop-help">
            Free until {billing?.subscriptionUnlockThreshold ?? 10} units sold
            {!billing?.subscriptionUnlocked
              ? ` · Progress ${billing?.unitsSold ?? 0}/${billing?.subscriptionUnlockThreshold ?? 10}`
              : ''}
            .
          </p>
        )}
        {!billing?.subscriptionUnlocked && !compact ? (
          <p className="muted" style={{ fontSize: 12, marginTop: 8, marginBottom: 0 }}>
            Unlock progress: {billing?.unitsSold ?? 0}/{billing?.subscriptionUnlockThreshold ?? 10} units sold.
            {billing?.subscriptionUnlockBypassed
              ? ' Admin bypass is enabled for this vendor.'
              : ' You can still activate a subscription plan below without waiting for unlock.'}
          </p>
        ) : billing?.canReceiveNewOrders === false ? (
          <p className="muted" style={{ fontSize: 12, marginTop: 8, marginBottom: 0, color: 'var(--danger, #c62828)' }}>
            New orders blocked: {billing?.ordersBlockedReason || 'Subscription approval required.'}
          </p>
        ) : billing?.billingMode === 'subscription' && !billing?.subscriptionActive ? (
          <p className="muted" style={{ fontSize: 12, marginTop: 8, marginBottom: 0 }}>
            Subscription mode is on but plan is offline. Activate a plan below, or approve UTR from Subscriptions.
          </p>
        ) : null}
        <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', marginTop: 12 }}>
          <PremiumButton
            label="Free Plan"
            variant={billing?.billingMode === 'free' ? 'primary' : 'ghost'}
            showArrow={false}
            compact
            type="button"
            onClick={() => saveBillingMode('free')}
            disabled={saving || billing?.billingMode === 'free'}
          />
          <PremiumButton
            label="Subscription Mode"
            variant={billing?.billingMode === 'subscription' ? 'primary' : 'ghost'}
            showArrow={false}
            compact
            type="button"
            onClick={() => saveBillingMode('subscription')}
            disabled={saving || billing?.billingMode === 'subscription'}
          />
        </div>

        <div style={{ marginTop: 14, paddingTop: 14, borderTop: '1px solid var(--border)' }}>
          <h4 style={{ margin: '0 0 8px', fontSize: 13, fontWeight: 700 }}>
            Direct plan activation (admin bypass)
          </h4>
          <p className="muted" style={{ fontSize: 12, marginTop: 0, marginBottom: 10 }}>
            Sets Basic / Standard / Gold active for this vendor immediately — skips the 10-unit unlock for them only.
            Paid UTR flow on Subscriptions page still works for normal renewals.
          </p>
          <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', alignItems: 'center' }}>
            <select
              className="input"
              style={{ maxWidth: 220, minHeight: 40 }}
              value={form.subscriptionPlan || 'standard'}
              onChange={(e) =>
                setForm((prev) => ({ ...prev, subscriptionPlan: e.target.value }))
              }
              disabled={saving}
            >
              {PLANS.map((plan) => (
                <option key={plan.value} value={plan.value}>
                  {plan.label}
                </option>
              ))}
            </select>
            <PremiumButton
              label={billing?.subscriptionActive ? 'Update & activate plan' : 'Activate plan'}
              variant="primary"
              showArrow={false}
              compact
              type="button"
              onClick={activateSubscriptionPlan}
              disabled={saving}
            />
          </div>
        </div>

        {billing?.billingMode === 'subscription' ? (
          <div style={{ marginTop: 14, paddingTop: 14, borderTop: '1px solid var(--border)' }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap', marginBottom: 10 }}>
              <span className="muted" style={{ fontSize: 12, fontWeight: 600 }}>
                Current status:
              </span>
              {billing?.subscriptionActive ? (
                <span className="badge badge-approved">
                  Active — {PLANS.find((p) => p.value === profile.subscriptionPlan)?.label || profile.subscriptionPlan}
                </span>
              ) : (
                <span className="badge badge-pending">Offline — plan not activated</span>
              )}
              {billing?.subscriptionUnlockBypassed ? (
                <span className="badge badge-pending">Unlock bypassed</span>
              ) : null}
            </div>
            <p className="muted" style={{ fontSize: 12, marginTop: 0, marginBottom: 10 }}>
              {billing?.subscriptionActive
                ? `Plan expires on ${formatDateTime(billing?.subscriptionExpiresAt)}. Renew via Activate plan above or UTR approval on Subscriptions.`
                : billing?.subscriptionExpired
                  ? 'Previous subscription window ended. Activate a plan above or approve a payment request.'
                  : 'Activate a plan above, or wait for vendor UTR and approve from Subscriptions.'}
            </p>
            <Link href="/vendors/subscriptions" className="btn-link" style={{ fontSize: 13, fontWeight: 600 }}>
              Open subscription requests →
            </Link>
            {billing?.subscriptionActive ? (
              <div style={{ marginTop: 12 }}>
                <PremiumButton
                  label="Set offline"
                  variant="ghost"
                  showArrow={false}
                  type="button"
                  onClick={deactivateSubscription}
                  disabled={saving}
                  compact
                />
              </div>
            ) : null}
          </div>
        ) : billing?.subscriptionUnlocked ? (
          <div style={{ marginTop: 14, paddingTop: 14, borderTop: '1px solid var(--border)' }}>
            <p className="muted" style={{ fontSize: 12, marginTop: 0, marginBottom: 10 }}>
              Vendor is unlocked for subscription billing. Use Activate plan above, or approve UTR on Subscriptions.
            </p>
            <Link href="/vendors/subscriptions" className="btn-link" style={{ fontSize: 13, fontWeight: 600 }}>
              Open subscription requests →
            </Link>
          </div>
        ) : null}
      </div>

      <form
        className={`card${compact ? ' compact shop-profile-card' : ''}`}
        style={{ padding: compact ? undefined : 16, marginBottom: compact ? 12 : 16 }}
        onSubmit={saveProfile}
      >
        <div className={compact ? 'shop-panel-head' : undefined}>
          <h3 className="heading-serif heading-serif-sm" style={{ marginTop: 0 }}>
            Edit profile
          </h3>
          {compact ? (
            <p>Same fields as the vendor app shop details.</p>
          ) : (
            <p className="muted" style={{ fontSize: 12, marginTop: 0 }}>
              Same fields as the vendor app Profile → Edit Shop Details.
            </p>
          )}
        </div>

        <div className={compact ? 'profile-form-grid' : undefined}>
          {[
            ['shopName', 'SHOP NAME'],
            ['shopTagline', 'TAGLINE'],
            ['ownerName', 'OWNER NAME'],
            ['mobile', 'MOBILE (10 digits)'],
            ['location', 'SHOP ADDRESS'],
          ].map(([key, label]) => (
            <div key={key} className={compact && key === 'location' ? 'field-full' : undefined} style={{ marginBottom: compact ? 0 : 12 }}>
              <label className="muted" style={{ fontSize: 11, fontWeight: 600 }}>
                {label}
              </label>
              <input
                className="input"
                value={form[key]}
                onChange={(e) => updateField(key, e.target.value)}
                required={key !== 'location'}
                style={{ marginTop: 6 }}
              />
            </div>
          ))}

          <div style={{ marginBottom: compact ? 0 : 12 }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 4 }}>
              <label className="muted" style={{ fontSize: 11, fontWeight: 600 }}>
                CATEGORY
              </label>
              <button
                type="button"
                className="btn-link"
                style={{ fontSize: 11, background: 'none', border: 'none', cursor: 'pointer', color: '#007bff' }}
                onClick={() => setIsCustomCategory(!isCustomCategory)}
              >
                {isCustomCategory ? '← Select from list' : '+ Type custom category'}
              </button>
            </div>
            {isCustomCategory ? (
              <input
                className="input"
                type="text"
                placeholder="Type custom shop category..."
                value={form.category}
                onChange={(e) => updateField('category', e.target.value)}
                style={{ marginTop: 2, width: '100%' }}
              />
            ) : (
              <select
                className="input"
                value={form.category}
                onChange={(e) => {
                  if (e.target.value === '__custom__') {
                    setIsCustomCategory(true);
                  } else {
                    updateField('category', e.target.value);
                  }
                }}
                style={{ marginTop: 2, width: '100%' }}
              >
                <option value="">Select shop category...</option>
                {getCategoryOptions(form.category).map((item) => (
                  <option key={item} value={item}>
                    {item}
                  </option>
                ))}
                <option value="__custom__">+ Type Custom Category...</option>
              </select>
            )}
          </div>

          <div style={{ marginBottom: compact ? 0 : 12 }}>
            <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 4 }}>
              <label className="muted" style={{ fontSize: 11, fontWeight: 600 }}>
                MARKET LOCATION
              </label>
              <button
                type="button"
                className="btn-link"
                style={{ fontSize: 11, background: 'none', border: 'none', cursor: 'pointer', color: '#007bff' }}
                onClick={() => setIsCustomMarket(!isCustomMarket)}
              >
                {isCustomMarket ? '← Select from list' : '+ Type custom market'}
              </button>
            </div>
            {isCustomMarket ? (
              <input
                className="input"
                type="text"
                placeholder="Type custom market location..."
                value={form.market}
                onChange={(e) => updateField('market', e.target.value)}
                style={{ marginTop: 2, width: '100%' }}
              />
            ) : (
              <select
                className="input"
                value={form.market}
                onChange={(e) => {
                  if (e.target.value === '__custom__') {
                    setIsCustomMarket(true);
                  } else {
                    updateField('market', e.target.value);
                  }
                }}
                style={{ marginTop: 2, width: '100%' }}
              >
                <option value="">Select market location...</option>
                {getMarketOptions(form.market).map((item) => (
                  <option key={item} value={item}>
                    {item}
                  </option>
                ))}
                <option value="__custom__">+ Type Custom Market...</option>
              </select>
            )}
          </div>

          <div className={compact ? 'field-full' : undefined} style={{ marginBottom: compact ? 0 : 12 }}>
            <label className="muted" style={{ fontSize: 11, fontWeight: 600 }}>
              DESCRIPTION
            </label>
            <textarea
              className="input"
              rows={compact ? 2 : 3}
              value={form.description}
              onChange={(e) => updateField('description', e.target.value)}
              style={{ marginTop: 6, width: '100%', resize: 'vertical' }}
            />
          </div>
        </div>

        <PremiumButton
          label={saving ? 'Saving...' : 'Save profile'}
          type="submit"
          loading={saving}
          disabled={saving}
          compact
          style={{ marginTop: compact ? 12 : 0 }}
        />
      </form>

      {!compact ? (
      <div
        className="grid-stats"
        style={{ marginTop: 0, marginBottom: 16 }}
      >
        <div className="stat-card-v2 stat-accent-purple password-stat-card">
          <div className="stat-card-v2-stripe" />
          <div className="stat-card-v2-icon password-stat-icon">
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round">
              <rect x="3" y="11" width="18" height="10" rx="2" />
              <path d="M7 11V8a5 5 0 0 1 10 0v3" />
            </svg>
          </div>
          <div className="stat-card-v2-content password-stat-content">
            <div className="stat-card-v2-label">Login Password</div>
            <div className="password-stat-value">
              {passwordVisible ? (profile.loginPassword || '—') : '••••••'}
            </div>
            <div style={{ marginTop: 10, display: 'grid', gap: 8 }}>
              <input
                className="input"
                type="password"
                placeholder="Reveal code"
                value={revealCode}
                onChange={(e) => setRevealCode(e.target.value)}
                style={{ width: '100%' }}
              />
              <PremiumButton
                label={passwordVisible ? 'Refresh' : 'Reveal'}
                compact
                type="button"
                onClick={revealPassword}
                disabled={saving || !revealCode.trim() || !profile?.passwordAvailable}
              />
            </div>
          </div>
        </div>
      </div>
      ) : null}

      <div className={`grid-2${compact ? ' compact profile-layout-compact' : ''}`}>
        {compact ? (
          <div className="vendor-quick-grid vendor-quick-grid-media">
            <div className="card compact shop-profile-card">
              <div className="shop-panel-head">
                <h3>Profile photo</h3>
                <p>Shop image shown on vendor profile.</p>
              </div>
              {resolvedShopPhotoUrl ? (
                <a
                  href={resolvedShopPhotoUrl}
                  target="_blank"
                  rel="noreferrer"
                  className="media-preview-link"
                  aria-label="Open profile photo"
                >
                  {/* eslint-disable-next-line @next/next/no-img-element */}
                  <img
                    src={resolvedShopPhotoUrl}
                    alt="Shop"
                    className="media-preview-image"
                    style={{
                      width: 72,
                      height: 72,
                      borderRadius: 14,
                      objectFit: 'cover',
                      marginBottom: 10,
                    }}
                  />
                </a>
              ) : (
                <p className="muted" style={{ fontSize: 13 }}>No photo uploaded</p>
              )}
              {resolvedShopPhotoUrl ? (
                <a
                  href={resolvedShopPhotoUrl}
                  target="_blank"
                  rel="noreferrer"
                  className="media-open-link"
                >
                  Open photo
                </a>
              ) : null}
              <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', marginTop: 8 }}>
                <label className="btn btn-ghost btn-compact" style={{ cursor: 'pointer' }}>
                  Upload photo
                  <input
                    type="file"
                    accept="image/jpeg,image/png,image/webp"
                    hidden
                    onChange={uploadPhoto}
                    disabled={saving}
                  />
                </label>
                {profile.shopPhotoUrl ? (
                  <PremiumButton
                    label="Remove"
                    variant="danger"
                    showArrow={false}
                    compact
                    type="button"
                    onClick={removePhoto}
                    disabled={saving}
                  />
                ) : null}
              </div>
            </div>

            <div className="card compact shop-profile-card">
              <div className="shop-panel-head">
                <h3>Payment QR & UTR ID</h3>
                <p>Upload or replace anytime.</p>
              </div>
              {resolvedPaymentQrUrl ? (
                <a
                  href={resolvedPaymentQrUrl}
                  target="_blank"
                  rel="noreferrer"
                  className="media-preview-link"
                  aria-label="Open payment QR"
                >
                  {/* eslint-disable-next-line @next/next/no-img-element */}
                  <img
                    src={resolvedPaymentQrUrl}
                    alt="Payment QR"
                    className="media-preview-image"
                    style={{
                      width: 96,
                      height: 96,
                      borderRadius: 14,
                      objectFit: 'contain',
                      background: '#fff',
                      border: '1px solid var(--border)',
                      marginBottom: 10,
                    }}
                  />
                </a>
              ) : (
                <p className="muted" style={{ fontSize: 13 }}>No payment QR uploaded</p>
              )}
              {resolvedPaymentQrUrl ? (
                <a
                  href={resolvedPaymentQrUrl}
                  target="_blank"
                  rel="noreferrer"
                  className="media-open-link"
                >
                  Open QR
                </a>
              ) : null}
              <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', marginTop: 8 }}>
                <label className="btn btn-ghost btn-compact" style={{ cursor: 'pointer' }}>
                  {profile.paymentQrUrl ? 'Replace QR' : 'Upload QR'}
                  <input
                    type="file"
                    accept="image/jpeg,image/png,image/webp"
                    hidden
                    onChange={uploadPaymentQr}
                    disabled={saving}
                  />
                </label>
                {profile.paymentQrUrl ? (
                  <PremiumButton
                    label="Remove QR"
                    variant="danger"
                    showArrow={false}
                    compact
                    type="button"
                    onClick={removePaymentQr}
                    disabled={saving}
                  />
                ) : null}
              </div>

              <form onSubmit={savePaymentUtrId} style={{ marginTop: 14 }}>
                <label className="label-caps">UTR ID</label>
                <input
                  className="input"
                  type="text"
                  placeholder="e.g. transaction / UTR reference"
                  value={paymentUtrId}
                  onChange={(e) => setPaymentUtrId(e.target.value)}
                  style={{ marginTop: 6, marginBottom: 8, width: '100%' }}
                />
                <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                  <PremiumButton
                    label={profile.paymentUtrId ? 'Replace UTR ID' : 'Save UTR ID'}
                    type="submit"
                    compact
                    loading={saving}
                    disabled={saving}
                    showArrow={false}
                  />
                  {profile.paymentUtrId ? (
                    <PremiumButton
                      label="Clear UTR"
                      variant="ghost"
                      showArrow={false}
                      compact
                      type="button"
                      onClick={clearPaymentUtrId}
                      disabled={saving}
                    />
                  ) : null}
                </div>
              </form>
            </div>
          </div>
        ) : null}

        {!compact ? (
          <div className="vendor-side-stack">
          <div className={`card${compact ? ' compact' : ''}`} style={{ padding: compact ? undefined : 16 }}>
            <h3 className="heading-serif heading-serif-sm" style={{ marginTop: 0 }}>Profile photo</h3>
            {resolvedShopPhotoUrl ? (
              <a
                href={resolvedShopPhotoUrl}
                target="_blank"
                rel="noreferrer"
                className="media-preview-link"
                aria-label="Open profile photo"
              >
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img
                  src={resolvedShopPhotoUrl}
                  alt="Shop"
                  className="media-preview-image"
                  style={{
                    width: compact ? 72 : 96,
                    height: compact ? 72 : 96,
                    borderRadius: 14,
                    objectFit: 'cover',
                    marginBottom: 10,
                  }}
                />
              </a>
            ) : (
              <p className="muted" style={{ fontSize: 13 }}>
                No photo uploaded
              </p>
            )}
            {resolvedShopPhotoUrl ? (
              <a
                href={resolvedShopPhotoUrl}
                target="_blank"
                rel="noreferrer"
                className="media-open-link"
              >
                Open photo
              </a>
            ) : null}
            <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
              <label className="btn btn-ghost btn-compact" style={{ cursor: 'pointer' }}>
                Upload photo
                <input
                  type="file"
                  accept="image/jpeg,image/png,image/webp"
                  hidden
                  onChange={uploadPhoto}
                  disabled={saving}
                />
              </label>
              {profile.shopPhotoUrl ? (
                <PremiumButton
                  label="Remove"
                  variant="danger"
                  showArrow={false}
                  compact
                  type="button"
                  onClick={removePhoto}
                  disabled={saving}
                />
              ) : null}
            </div>
          </div>

          <div className={`card${compact ? ' compact' : ''}`} style={{ padding: compact ? undefined : 16 }}>
            <h3 className="heading-serif heading-serif-sm" style={{ marginTop: 0 }}>
              Payment QR & UTR ID
            </h3>
            <p className="muted" style={{ fontSize: 12, marginTop: 0 }}>
              Attach / replace this vendor&apos;s payment QR image and UTR ID anytime.
            </p>
            {resolvedPaymentQrUrl ? (
              <a
                href={resolvedPaymentQrUrl}
                target="_blank"
                rel="noreferrer"
                className="media-preview-link"
                aria-label="Open payment QR"
              >
                {/* eslint-disable-next-line @next/next/no-img-element */}
                <img
                  src={resolvedPaymentQrUrl}
                  alt="Payment QR"
                  className="media-preview-image"
                  style={{
                    width: compact ? 96 : 120,
                    height: compact ? 96 : 120,
                    borderRadius: 14,
                    objectFit: 'contain',
                    background: '#fff',
                    border: '1px solid var(--border)',
                    marginBottom: 10,
                  }}
                />
              </a>
            ) : (
              <p className="muted" style={{ fontSize: 13 }}>
                No payment QR uploaded
              </p>
            )}
            {resolvedPaymentQrUrl ? (
              <a
                href={resolvedPaymentQrUrl}
                target="_blank"
                rel="noreferrer"
                className="media-open-link"
              >
                Open QR
              </a>
            ) : null}
            <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', marginTop: 8 }}>
              <label className="btn btn-ghost btn-compact" style={{ cursor: 'pointer' }}>
                {profile.paymentQrUrl ? 'Replace payment QR' : 'Upload payment QR'}
                <input
                  type="file"
                  accept="image/jpeg,image/png,image/webp"
                  hidden
                  onChange={uploadPaymentQr}
                  disabled={saving}
                />
              </label>
              {profile.paymentQrUrl ? (
                <PremiumButton
                  label="Remove QR"
                  variant="danger"
                  showArrow={false}
                  compact
                  type="button"
                  onClick={removePaymentQr}
                  disabled={saving}
                />
              ) : null}
            </div>

            <form onSubmit={savePaymentUtrId} style={{ marginTop: 14 }}>
              <label className="label-caps">UTR ID</label>
              <input
                className="input"
                type="text"
                placeholder="e.g. transaction / UTR reference"
                value={paymentUtrId}
                onChange={(e) => setPaymentUtrId(e.target.value)}
                style={{ marginTop: 6, marginBottom: 8, width: '100%' }}
              />
              <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap' }}>
                <PremiumButton
                  label={profile.paymentUtrId ? 'Replace UTR ID' : 'Save UTR ID'}
                  type="submit"
                  compact
                  loading={saving}
                  disabled={saving}
                  showArrow={false}
                />
                {profile.paymentUtrId ? (
                  <PremiumButton
                    label="Clear UTR"
                    variant="ghost"
                    showArrow={false}
                    compact
                    type="button"
                    onClick={clearPaymentUtrId}
                    disabled={saving}
                  />
                ) : null}
              </div>
            </form>
          </div>

          <form className={`card${compact ? ' compact' : ''}`} style={{ padding: compact ? undefined : 16 }} onSubmit={resetPassword}>
            <h3 className="heading-serif heading-serif-sm" style={{ marginTop: 0 }}>Reset password</h3>
            <input
              className="input"
              type="text"
              placeholder="New password (min 6 chars)"
              value={newPassword}
              onChange={(e) => setNewPassword(e.target.value)}
              style={{ marginBottom: 12, width: '100%' }}
            />
            <PremiumButton
              label="Reset vendor password"
              type="submit"
              loading={saving}
              disabled={saving}
              compact
            />
          </form>

          <div className={`card${compact ? ' compact' : ''}`} style={{ padding: compact ? undefined : 16 }}>
            <h3 className="heading-serif heading-serif-sm" style={{ marginTop: 0 }}>Account status</h3>
            {profile.status === 'active' ? (
              <PremiumButton
                label="Suspend vendor"
                variant="danger"
                showArrow={false}
                compact
                type="button"
                onClick={() => toggleStatus('suspended')}
                disabled={saving}
              />
            ) : profile.status === 'suspended' ? (
              <PremiumButton
                label="Reactivate vendor"
                compact
                type="button"
                onClick={() => toggleStatus('active')}
                disabled={saving}
              />
            ) : (
              <p className="muted" style={{ fontSize: 13, margin: 0 }}>
                Status changes apply only to active or suspended vendors.
              </p>
            )}
          </div>
        </div>
        ) : null}
      </div>

      {compact ? (
        <div className="vendor-security-row">
          <form className="card compact shop-profile-card" onSubmit={resetPassword}>
            <div className="shop-panel-head">
              <h3>Reset password</h3>
              <p>Set a new login password for this vendor.</p>
            </div>
            <input
              className="input"
              type="text"
              placeholder="New password (min 6 chars)"
              value={newPassword}
              onChange={(e) => setNewPassword(e.target.value)}
              style={{ marginBottom: 10, width: '100%' }}
            />
            <PremiumButton
              label="Reset vendor password"
              type="submit"
              loading={saving}
              disabled={saving}
              compact
            />
          </form>

          <div className="card compact shop-profile-card password-reveal-card">
            <div className="shop-panel-head">
              <h3>Reveal password</h3>
              <p>Show current vendor login password.</p>
            </div>
            <div className="password-stat-value">
              {passwordVisible ? (profile.loginPassword || '—') : '••••••'}
            </div>
            <div className="password-reveal-row">
              <input
                className="input"
                type="password"
                placeholder="Reveal code"
                value={revealCode}
                onChange={(e) => setRevealCode(e.target.value)}
              />
              <PremiumButton
                label={passwordVisible ? 'Refresh' : 'Reveal'}
                compact
                type="button"
                onClick={revealPassword}
                disabled={saving || !revealCode.trim() || !profile?.passwordAvailable}
              />
            </div>
          </div>

          <div className="card compact shop-profile-card">
            <div className="shop-panel-head">
              <h3>Account status</h3>
              <p>Suspend or reactivate this shop.</p>
            </div>
            {profile.status === 'active' ? (
              <PremiumButton
                label="Suspend vendor"
                variant="danger"
                showArrow={false}
                compact
                type="button"
                onClick={() => toggleStatus('suspended')}
                disabled={saving}
              />
            ) : profile.status === 'suspended' ? (
              <PremiumButton
                label="Reactivate vendor"
                compact
                type="button"
                onClick={() => toggleStatus('active')}
                disabled={saving}
              />
            ) : (
              <p className="muted" style={{ fontSize: 13, margin: 0 }}>
                Status changes apply only to active or suspended vendors.
              </p>
            )}
          </div>
        </div>
      ) : null}

      {monthlySales.length > 0 ? (
        <div className={`card section-gap${compact ? ' compact' : ''}`} style={{ padding: compact ? undefined : 16 }}>
          <h3 className="heading-serif heading-serif-sm" style={{ marginTop: 0 }}>Monthly sales (profile)</h3>
          <div style={{ display: 'grid', gap: 8 }}>
            {monthlySales.map((row) => (
              <div
                key={`${row.year}-${row.month}`}
                style={{
                  display: 'flex',
                  justifyContent: 'space-between',
                  gap: 12,
                  padding: '8px 0',
                  borderBottom: '1px solid var(--border)',
                }}
              >
                <span>{row.monthLabel}</span>
                <span style={{ fontWeight: 700 }}>
                  ₹{row.amount} · {row.orderCount} orders
                </span>
              </div>
            ))}
          </div>
        </div>
      ) : null}
    </div>
  );
}
