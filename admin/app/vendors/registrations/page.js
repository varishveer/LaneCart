'use client';

import { useEffect, useState } from 'react';
import PremiumButton from '@/components/ui/PremiumButton';
import SectionCard from '@/components/ui/SectionCard';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import FilterChips from '@/components/ui/FilterChips';
import { MARKETS, statusBadgeClass } from '@/lib/vendorConstants';
import { apiMultipart, apiRequest, resolveMediaUrl } from '@/lib/api';
import { useAdminRefreshTick } from '@/lib/adminAutoRefresh';
import Link from 'next/link';

const STATUS_OPTIONS = [
  { value: 'pending', label: 'Pending' },
  { value: 'rejected', label: 'Rejected' },
  { value: 'all', label: 'All' },
];

const PRESET_MARKETS = MARKETS;

function MediaThumb({ url, label }) {
  const src = resolveMediaUrl(url);
  if (!src) {
    return (
      <div
        className="muted"
        style={{
          width: 56,
          height: 56,
          borderRadius: 10,
          background: 'var(--surface-muted, #f3f4f6)',
          display: 'grid',
          placeItems: 'center',
          fontSize: 10,
          textAlign: 'center',
          padding: 4,
        }}
      >
        No {label}
      </div>
    );
  }

  return (
    <a href={src} target="_blank" rel="noreferrer" title={`Open ${label}`}>
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img
        src={src}
        alt={label}
        style={{
          width: 56,
          height: 56,
          objectFit: 'cover',
          borderRadius: 10,
          border: '1px solid rgba(0,0,0,0.08)',
          display: 'block',
        }}
      />
    </a>
  );
}

export default function VendorRegistrationsPage() {
  const [status, setStatus] = useState('pending');
  const [vendors, setVendors] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [actionId, setActionId] = useState('');
  const [credentials, setCredentials] = useState(null);
  const [approvedVendor, setApprovedVendor] = useState(null);
  const [qrUploading, setQrUploading] = useState(false);
  const [qrMessage, setQrMessage] = useState('');
  const [approvedUtrId, setApprovedUtrId] = useState('');
  const [utrSaving, setUtrSaving] = useState(false);
  const [rejectReasons, setRejectReasons] = useState({});
  const [approvingVendor, setApprovingVendor] = useState(null);
  const [selectedMarketMode, setSelectedMarketMode] = useState('Aminabad');
  const [customMarketText, setCustomMarketText] = useState('');
  const [selectedCategoryMode, setSelectedCategoryMode] = useState('Chikan & Embroidery');
  const [customCategoryText, setCustomCategoryText] = useState('');
  const [dbMarkets, setDbMarkets] = useState([]);
  const [dbCategories, setDbCategories] = useState([]);
  const refreshTick = useAdminRefreshTick();

  const approvedVendorId = approvedVendor?.id || approvedVendor?._id || '';

  const PRESET_CATEGORIES = [
    'Chikan & Embroidery',
    'Artificial Jewelry & Accessories',
    'Decorative Items',
    'Toys & Gift Shop',
    "Women's Clothing",
  ];

  useEffect(() => {
    async function fetchOptions() {
      try {
        const resM = await apiRequest('/api/admin/markets');
        const listM = resM.data?.markets?.map((m) => m.name) || [];
        if (listM.length) setDbMarkets(listM);
      } catch (_) {}

      try {
        const resC = await apiRequest('/api/admin/categories');
        const listC = resC.data?.categories?.map((c) => c.name) || [];
        if (listC.length) setDbCategories(listC);
      } catch (_) {}
    }
    fetchOptions();
  }, [refreshTick]);

  const availableMarkets = Array.from(
    new Set([...dbMarkets, ...PRESET_MARKETS])
  ).filter(Boolean).sort((a, b) => a.localeCompare(b));

  const availableCategories = Array.from(
    new Set([...dbCategories, ...PRESET_CATEGORIES])
  ).filter(Boolean).sort((a, b) => a.localeCompare(b));

  async function loadVendors(nextStatus = status) {
    setLoading(true);
    setError('');
    try {
      const query = nextStatus === 'all' ? '?status=all' : `?status=${nextStatus}`;
      const result = await apiRequest(`/api/admin/vendors${query}`);
      setVendors(result.data.vendors || []);
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadVendors(status);
  }, [status, refreshTick]);

  function openApproveModal(vendor) {
    const currentMarket = vendor.market?.trim() || '';
    setCustomMarketText(currentMarket);
    if (availableMarkets.includes(currentMarket)) {
      setSelectedMarketMode(currentMarket);
    } else if (currentMarket) {
      setSelectedMarketMode('TYPE');
    } else {
      setSelectedMarketMode(availableMarkets[0] || 'Aminabad');
    }

    const currentCategory = vendor.category?.trim() || '';
    setCustomCategoryText(currentCategory);
    if (availableCategories.includes(currentCategory)) {
      setSelectedCategoryMode(currentCategory);
    } else if (currentCategory) {
      setSelectedCategoryMode('TYPE');
    } else {
      setSelectedCategoryMode(availableCategories[0] || 'Chikan & Embroidery');
    }

    setApprovingVendor(vendor);
  }

  async function handleConfirmApprove() {
    if (!approvingVendor) return;
    const id = approvingVendor._id || approvingVendor.id;
    const finalMarket =
      selectedMarketMode === 'TYPE'
        ? customMarketText.trim()
        : selectedMarketMode;
    const finalCategory =
      selectedCategoryMode === 'TYPE'
        ? customCategoryText.trim()
        : selectedCategoryMode;

    if (!finalMarket) {
      setError('Please select or type a valid market location');
      return;
    }
    if (!finalCategory) {
      setError('Please select or type a valid shop category');
      return;
    }

    setActionId(id);
    setError('');
    setQrMessage('');
    try {
      const result = await apiRequest(`/api/admin/vendors/${id}/approve`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ market: finalMarket, category: finalCategory }),
      });
      const nextVendor = result.data.vendor || approvingVendor;
      setCredentials(result.data.credentials);
      setApprovedVendor(nextVendor);
      setApprovedUtrId(nextVendor.paymentUtrId || '');
      setQrMessage(
        nextVendor.paymentQrUrl && nextVendor.paymentUtrId
          ? 'Shop already submitted payment QR + UPI ID at registration. Replace only if needed.'
          : 'Add missing payment QR / UPI ID, or update anytime from the vendor page.'
      );
      setApprovingVendor(null);
      await loadVendors(status);
    } catch (err) {
      setError(err.message);
    } finally {
      setActionId('');
    }
  }

  async function uploadApprovedPaymentQr(event) {
    const file = event.target.files?.[0];
    if (!file || !approvedVendorId) return;
    setQrUploading(true);
    setQrMessage('');
    setError('');
    try {
      const body = new FormData();
      body.append('paymentQr', file);
      const result = await apiMultipart(
        `/api/admin/vendors/${approvedVendorId}/profile/payment-qr`,
        {
          method: 'PATCH',
          formData: body,
        }
      );
      const updated = result?.data?.vendor || result?.data?.profile || null;
      if (updated?.paymentQrUrl) {
        setApprovedVendor((prev) => ({
          ...(prev || {}),
          ...updated,
        }));
      }
      setQrMessage('Payment QR updated — can be replaced anytime from vendor page.');
    } catch (err) {
      setError(err.message);
    } finally {
      setQrUploading(false);
      event.target.value = '';
    }
  }

  async function saveApprovedUtrId() {
    if (!approvedVendorId) return;
    setUtrSaving(true);
    setQrMessage('');
    setError('');
    try {
      const result = await apiRequest(`/api/admin/vendors/${approvedVendorId}/profile`, {
        method: 'PATCH',
        body: JSON.stringify({ paymentUtrId: approvedUtrId.trim() }),
      });
      const updated = result?.data?.vendor || result?.data?.profile || null;
      if (updated) {
        setApprovedVendor((prev) => ({
          ...(prev || {}),
          ...updated,
        }));
      }
      setQrMessage(
        approvedUtrId.trim()
          ? 'UPI / UTR saved — can be replaced anytime from vendor page.'
          : 'UPI / UTR cleared.'
      );
    } catch (err) {
      setError(err.message);
    } finally {
      setUtrSaving(false);
    }
  }

  async function reject(id, shopName) {
    const ok = window.confirm(
      `Reject "${shopName || 'this shop'}"?\n\nThey can register again with the same mobile after rejection.`
    );
    if (!ok) return;

    setActionId(id);
    setError('');
    try {
      await apiRequest(`/api/admin/vendors/${id}/reject`, {
        method: 'POST',
        body: JSON.stringify({
          rejectionReason:
            rejectReasons[id] || 'Registration rejected by admin',
        }),
      });
      setRejectReasons((prev) => ({ ...prev, [id]: '' }));
      await loadVendors(status);
    } catch (err) {
      setError(err.message);
    } finally {
      setActionId('');
    }
  }

  async function removeVendor(id, shopName) {
    const confirmed = window.confirm(
      `Delete "${shopName}" permanently?\n\nThis removes the vendor, products, categories, and orders.`
    );
    if (!confirmed) return;

    setActionId(id);
    setError('');
    try {
      await apiRequest(`/api/admin/vendors/${id}`, { method: 'DELETE' });
      await loadVendors(status);
    } catch (err) {
      setError(err.message);
    } finally {
      setActionId('');
    }
  }

  return (
    <div className="vendor-registration-page">
      <div className="vendor-registration-toolbar">
        <div className="vendor-registration-filter">
          <span className="vendor-registration-label">Application status</span>
          <FilterChips options={STATUS_OPTIONS} value={status} onChange={setStatus} />
        </div>
        <span className="vendor-registration-count">
          <strong>{loading ? '…' : vendors.length}</strong>
          {vendors.length === 1 ? ' registration' : ' registrations'}
        </span>
        <PremiumButton
          label={loading ? 'Refreshing...' : 'Refresh'}
          variant="ghost"
          showArrow={false}
          onClick={() => loadVendors(status)}
          disabled={loading}
          compact
        />
      </div>

      {credentials ? (
        <div className="banner banner-success">
          <div style={{ flex: 1 }}>
            <strong>Vendor approved</strong>
            <div style={{ marginTop: 8, display: 'grid', gap: 4 }}>
              <div>
                Shop ID: <code>{credentials.shopId}</code>
              </div>
              <div>
                Mobile: <code>{credentials.mobile}</code>
              </div>
              {credentials.note ? (
                <div className="muted" style={{ fontSize: 13 }}>
                  {credentials.note}
                </div>
              ) : null}
            </div>

            <div
              style={{
                marginTop: 14,
                paddingTop: 12,
                borderTop: '1px solid rgba(27, 142, 99, 0.2)',
                display: 'grid',
                gap: 10,
              }}
            >
              <div style={{ fontWeight: 700, fontSize: 13 }}>
                Payment QR & UPI ID
              </div>
              <p className="muted" style={{ margin: 0, fontSize: 12 }}>
                Submitted at registration is shown below. Replace only if something is wrong.
              </p>
              <div style={{ display: 'flex', gap: 12, flexWrap: 'wrap', alignItems: 'center' }}>
                <MediaThumb url={approvedVendor?.shopPhotoUrl} label="shop" />
                <MediaThumb url={approvedVendor?.paymentQrUrl} label="QR" />
                <div style={{ fontSize: 12 }}>
                  <div className="muted">Current UPI / UTR</div>
                  <strong style={{ wordBreak: 'break-all' }}>
                    {approvedVendor?.paymentUtrId || '—'}
                  </strong>
                </div>
              </div>
              <div style={{ display: 'flex', gap: 8, flexWrap: 'wrap', alignItems: 'center' }}>
                <label className="btn btn-ghost btn-compact" style={{ cursor: 'pointer' }}>
                  {qrUploading ? 'Uploading…' : 'Replace payment QR'}
                  <input
                    type="file"
                    accept="image/jpeg,image/png,image/webp"
                    hidden
                    onChange={uploadApprovedPaymentQr}
                    disabled={qrUploading || !approvedVendorId}
                  />
                </label>
                {approvedVendorId ? (
                  <Link
                    href={`/vendors/${approvedVendorId}`}
                    className="btn btn-ghost btn-compact"
                  >
                    Open vendor page
                  </Link>
                ) : null}
              </div>
              <div>
                <label className="label-caps">UPI ID / UTR</label>
                <div
                  style={{
                    display: 'flex',
                    gap: 8,
                    flexWrap: 'wrap',
                    marginTop: 6,
                    alignItems: 'center',
                  }}
                >
                  <input
                    className="input"
                    type="text"
                    placeholder="e.g. shopname@oksbi"
                    value={approvedUtrId}
                    onChange={(e) => setApprovedUtrId(e.target.value)}
                    style={{ maxWidth: 280, flex: 1 }}
                    disabled={!approvedVendorId || utrSaving}
                  />
                  <PremiumButton
                    label={utrSaving ? 'Saving…' : 'Save'}
                    showArrow={false}
                    compact
                    type="button"
                    onClick={saveApprovedUtrId}
                    disabled={!approvedVendorId || utrSaving}
                    loading={utrSaving}
                  />
                </div>
              </div>
              {qrMessage ? <div className="success-text">{qrMessage}</div> : null}
            </div>
          </div>
          <PremiumButton
            label="Dismiss"
            variant="ghost"
            showArrow={false}
            onClick={() => {
              setCredentials(null);
              setApprovedVendor(null);
              setQrMessage('');
              setApprovedUtrId('');
            }}
            compact
          />
        </div>
      ) : null}

      {error ? <div className="alert-inline alert-error">{error}</div> : null}

      <StaggeredEntrance index={0}>
        <SectionCard
          title="Registration queue"
          subtitle={`Showing ${status === 'all' ? 'all' : status} applications`}
          noPadding
        >
          <div className="table-wrap">
            {loading ? (
              <div className="loading-inline">
                <span className="btn-spinner" />
                Loading registrations...
              </div>
            ) : vendors.length === 0 ? (
              <div className="empty-state">
                <p>No registrations in this queue.</p>
              </div>
            ) : (
              <table className="table vendor-registration-table">
                <thead>
                  <tr>
                    <th>Shop</th>
                    <th>Photos</th>
                    <th>UPI / UTR</th>
                    <th>Owner</th>
                    <th>Mobile</th>
                    <th>Category</th>
                    <th>Status</th>
                    <th>Actions</th>
                  </tr>
                </thead>
                <tbody>
                  {vendors.map((vendor) => {
                    const id = vendor._id || vendor.id;
                    return (
                      <tr key={id}>
                        <td>
                          <div className="shop-cell">
                            <div className="shop-avatar">
                              {vendor.shopName?.charAt(0)?.toUpperCase() || '?'}
                            </div>
                            <div>
                              <div style={{ fontWeight: 700 }}>{vendor.shopName}</div>
                              <div className="muted" style={{ fontSize: 12 }}>
                                {vendor.market}
                              </div>
                            </div>
                          </div>
                        </td>
                        <td>
                          <div style={{ display: 'flex', gap: 8 }}>
                            <MediaThumb url={vendor.shopPhotoUrl} label="shop" />
                            <MediaThumb url={vendor.paymentQrUrl} label="QR" />
                          </div>
                        </td>
                        <td>
                          <div
                            style={{
                              fontWeight: 700,
                              fontSize: 12,
                              wordBreak: 'break-all',
                              maxWidth: 160,
                              color: vendor.paymentUtrId
                                ? 'var(--purple)'
                                : 'var(--text-muted)',
                            }}
                          >
                            {vendor.paymentUtrId || 'Missing'}
                          </div>
                        </td>
                        <td>{vendor.ownerName}</td>
                        <td>{vendor.mobile}</td>
                        <td>{vendor.category}</td>
                        <td>
                          <span className={statusBadgeClass(vendor.status)}>
                            {vendor.status}
                          </span>
                        </td>
                        <td>
                          {vendor.status === 'pending' ? (
                            <div className="vendor-registration-actions">
                              <PremiumButton
                                label={actionId === id ? 'Working...' : 'Approve'}
                                loading={actionId === id}
                                disabled={actionId === id}
                                onClick={() => openApproveModal(vendor)}
                                compact
                                block
                              />
                              <input
                                className="input"
                                placeholder="Reject reason (optional)"
                                value={rejectReasons[id] || ''}
                                onChange={(e) =>
                                  setRejectReasons((prev) => ({
                                    ...prev,
                                    [id]: e.target.value,
                                  }))
                                }
                              />
                              <PremiumButton
                                label="Reject"
                                variant="danger"
                                showArrow={false}
                                disabled={actionId === id}
                                onClick={() => reject(id, vendor.shopName)}
                                compact
                                block
                              />
                            </div>
                          ) : (
                            <div className="vendor-registration-actions">
                              <span className="muted" style={{ fontSize: 12 }}>
                                {vendor.rejectionReason || 'Reviewed'}
                              </span>
                              <PremiumButton
                                label="Delete"
                                variant="danger"
                                showArrow={false}
                                disabled={actionId === id}
                                onClick={() => removeVendor(id, vendor.shopName)}
                                compact
                                block
                              />
                            </div>
                          )}
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            )}
          </div>
        </SectionCard>
      </StaggeredEntrance>

      {approvingVendor ? (
        <div
          style={{
            position: 'fixed',
            top: 0,
            left: 0,
            right: 0,
            bottom: 0,
            backgroundColor: 'rgba(15, 23, 42, 0.65)',
            backdropFilter: 'blur(4px)',
            display: 'grid',
            placeItems: 'center',
            zIndex: 9999,
            padding: 16,
          }}
        >
          <div
            style={{
              backgroundColor: '#ffffff',
              borderRadius: 16,
              maxWidth: 480,
              width: '100%',
              padding: 24,
              boxShadow:
                '0 20px 25px -5px rgba(0, 0, 0, 0.1), 0 10px 10px -5px rgba(0, 0, 0, 0.04)',
              display: 'flex',
              flexDirection: 'column',
              gap: 16,
            }}
          >
            <div>
              <h3
                style={{
                  margin: 0,
                  fontSize: 18,
                  fontWeight: 700,
                  color: 'var(--lc-navy, #1e293b)',
                }}
              >
                Approve Vendor Application
              </h3>
              <p className="muted" style={{ margin: '4px 0 0', fontSize: 13 }}>
                Review shop category and market location before approving <strong>{approvingVendor.shopName}</strong>.
              </p>
            </div>

            <div
              style={{
                background: 'var(--surface-muted, #f8fafc)',
                padding: 12,
                borderRadius: 10,
                fontSize: 13,
                display: 'grid',
                gap: 6,
              }}
            >
              <div>
                <strong>Shop Name:</strong> {approvingVendor.shopName}
              </div>
              <div>
                <strong>Owner Name:</strong> {approvingVendor.ownerName} ({approvingVendor.mobile})
              </div>
              <div>
                <strong>Submitted Category:</strong>{' '}
                <span style={{ color: 'var(--purple, #7c3aed)', fontWeight: 600 }}>
                  {approvingVendor.category || 'Not specified'}
                </span>
              </div>
              <div>
                <strong>Submitted Market Location:</strong>{' '}
                <span style={{ color: 'var(--purple, #7c3aed)', fontWeight: 600 }}>
                  {approvingVendor.market || 'Not specified'}
                </span>
              </div>
            </div>

            {/* Shop Category Field */}
            <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                <label style={{ fontSize: 13, fontWeight: 600, color: '#334155' }}>
                  Assign Shop Category:
                </label>
                <button
                  type="button"
                  className="btn-link"
                  style={{ fontSize: 12, background: 'none', border: 'none', cursor: 'pointer', color: '#007bff' }}
                  onClick={() => {
                    if (selectedCategoryMode === 'TYPE') {
                      setSelectedCategoryMode(availableCategories[0] || 'Chikan & Embroidery');
                    } else {
                      setSelectedCategoryMode('TYPE');
                      if (!customCategoryText) {
                        setCustomCategoryText(approvingVendor?.category?.trim() || '');
                      }
                    }
                  }}
                >
                  {selectedCategoryMode === 'TYPE' ? '← Select from list' : '+ Type custom category'}
                </button>
              </div>

              {selectedCategoryMode !== 'TYPE' ? (
                <select
                  className="input"
                  value={selectedCategoryMode}
                  onChange={(e) => {
                    const val = e.target.value;
                    setSelectedCategoryMode(val);
                    if (val === 'TYPE' && !customCategoryText) {
                      setCustomCategoryText(approvingVendor?.category?.trim() || '');
                    }
                  }}
                  style={{ width: '100%', padding: '10px 12px', fontSize: 14 }}
                >
                  {availableCategories.map((c) => (
                    <option key={c} value={c}>
                      {c}
                    </option>
                  ))}
                  <option value="TYPE">+ Type Custom Category...</option>
                </select>
              ) : null}

              {selectedCategoryMode === 'TYPE' ? (
                <input
                  className="input"
                  type="text"
                  placeholder="Type custom shop category..."
                  value={customCategoryText}
                  onChange={(e) => setCustomCategoryText(e.target.value)}
                  style={{ width: '100%', padding: '10px 12px', fontSize: 14 }}
                />
              ) : null}
            </div>

            {/* Market Location Field */}
            <div style={{ display: 'flex', flexDirection: 'column', gap: 6 }}>
              <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                <label style={{ fontSize: 13, fontWeight: 600, color: '#334155' }}>
                  Assign Market Location:
                </label>
                <button
                  type="button"
                  className="btn-link"
                  style={{ fontSize: 12, background: 'none', border: 'none', cursor: 'pointer', color: '#007bff' }}
                  onClick={() => {
                    if (selectedMarketMode === 'TYPE') {
                      setSelectedMarketMode(availableMarkets[0] || 'Aminabad');
                    } else {
                      setSelectedMarketMode('TYPE');
                      if (!customMarketText) {
                        setCustomMarketText(approvingVendor?.market?.trim() || '');
                      }
                    }
                  }}
                >
                  {selectedMarketMode === 'TYPE' ? '← Select from list' : '+ Type custom market'}
                </button>
              </div>

              {selectedMarketMode !== 'TYPE' ? (
                <select
                  className="input"
                  value={selectedMarketMode}
                  onChange={(e) => {
                    const val = e.target.value;
                    setSelectedMarketMode(val);
                    if (val === 'TYPE' && !customMarketText) {
                      setCustomMarketText(approvingVendor?.market?.trim() || '');
                    }
                  }}
                  style={{ width: '100%', padding: '10px 12px', fontSize: 14 }}
                >
                  {availableMarkets.map((m) => (
                    <option key={m} value={m}>
                      {m}
                    </option>
                  ))}
                  <option value="TYPE">+ Type Custom Location...</option>
                </select>
              ) : null}

              {selectedMarketMode === 'TYPE' ? (
                <input
                  className="input"
                  type="text"
                  placeholder="Type custom market location (e.g. Bhootnath Market)"
                  value={customMarketText}
                  onChange={(e) => setCustomMarketText(e.target.value)}
                  style={{ width: '100%', padding: '10px 12px', fontSize: 14 }}
                />
              ) : null}
            </div>

            <div style={{ display: 'flex', gap: 10, justifyContent: 'flex-end', marginTop: 8 }}>
              <PremiumButton
                label="Cancel"
                variant="ghost"
                showArrow={false}
                onClick={() => setApprovingVendor(null)}
                disabled={actionId === (approvingVendor._id || approvingVendor.id)}
                compact
              />
              <PremiumButton
                label={
                  actionId === (approvingVendor._id || approvingVendor.id)
                    ? 'Approving...'
                    : 'Confirm & Approve'
                }
                loading={actionId === (approvingVendor._id || approvingVendor.id)}
                disabled={actionId === (approvingVendor._id || approvingVendor.id)}
                onClick={handleConfirmApprove}
                compact
              />
            </div>
          </div>
        </div>
      ) : null}
    </div>
  );
}
