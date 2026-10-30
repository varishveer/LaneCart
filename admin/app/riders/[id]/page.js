'use client';

import Link from 'next/link';
import { useParams } from 'next/navigation';
import { useEffect, useState } from 'react';
import PremiumButton from '@/components/ui/PremiumButton';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import { statusBadgeClass } from '@/lib/vendorConstants';
import {
  deliveryApiRequest,
  getDeliveryApiUrl,
  resolveMediaUrl,
  resolveDeliveryMediaUrl,
} from '@/lib/api';
import { useAdminRefreshTick } from '@/lib/adminAutoRefresh';

const TABS = [
  { id: 'overview', label: 'Overview' },
  { id: 'account', label: 'Account' },
];

const VEHICLE_TYPES = ['Bike', 'Scooter', 'E-bike', 'Car', 'Other'];
const PAYOUT_MODES = [
  'Daily settlement',
  'Weekly settlement',
  'Bi-weekly settlement',
  'Monthly settlement',
];
const EMPTY_PROFILE = {
  fullName: '',
  email: '',
  city: '',
  aadhaar: '',
  pan: '',
  vehicleType: 'Bike',
  vehicleNumber: '',
  vehicleModel: '',
  vehicleColor: '',
  licence: '',
  accountHolder: '',
  bankName: '',
  accountNumber: '',
  ifsc: '',
  upiId: '',
  payoutMode: 'Daily settlement',
};

function profileFromRider(rider) {
  if (!rider) return { ...EMPTY_PROFILE };
  const next = { ...EMPTY_PROFILE };
  for (const key of Object.keys(EMPTY_PROFILE)) {
    const value = rider[key];
    next[key] =
      value == null || value === ''
        ? EMPTY_PROFILE[key]
        : String(value);
  }
  return next;
}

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

function InfoBlock({ label, value }) {
  return (
    <div className="rider-info-block">
      <span>{label}</span>
      <strong>{value || '—'}</strong>
    </div>
  );
}

function Field({
  label,
  name,
  value,
  onChange,
  placeholder = '',
  readOnly = false,
  type = 'text',
}) {
  return (
    <label className="rider-field">
      <span>{label}</span>
      <input
        className="input"
        type={type}
        name={name}
        value={value || ''}
        placeholder={placeholder}
        readOnly={readOnly}
        disabled={readOnly}
        onChange={(e) => onChange(name, e.target.value)}
      />
    </label>
  );
}

function SelectField({ label, name, value, onChange, options }) {
  const current = value || '';
  const merged =
    current && !options.includes(current) ? [current, ...options] : options;
  return (
    <label className="rider-field">
      <span>{label}</span>
      <select
        className="input"
        name={name}
        value={current || merged[0] || ''}
        onChange={(e) => onChange(name, e.target.value)}
      >
        {merged.map((option) => (
          <option key={option} value={option}>
            {option}
          </option>
        ))}
      </select>
    </label>
  );
}

export default function RiderDetailsPage() {
  const params = useParams();
  const riderId = params?.id;

  const [activeTab, setActiveTab] = useState('overview');
  const [rider, setRider] = useState(null);
  const [profile, setProfile] = useState(EMPTY_PROFILE);
  const [profileDirty, setProfileDirty] = useState(false);
  const [passwordReset, setPasswordReset] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [message, setMessage] = useState('');
  const [actionBusy, setActionBusy] = useState(false);
  const [profileBusy, setProfileBusy] = useState(false);
  const [suspendReason, setSuspendReason] = useState('');
  const [newPassword, setNewPassword] = useState('');
  const [lastCredentials, setLastCredentials] = useState(null);
  const refreshTick = useAdminRefreshTick();

  function setProfileField(name, value) {
    setProfileDirty(true);
    setProfile((prev) => ({ ...prev, [name]: value }));
  }

  async function loadRider({ preserveDirtyProfile = false } = {}) {
    if (!riderId) return;
    setLoading(true);
    setError('');
    try {
      const result = await deliveryApiRequest(`/api/admin/riders/${riderId}`);
      const nextRider = result.data?.rider || null;
      setRider(nextRider);
      if (!preserveDirtyProfile || !profileDirty) {
        setProfile(profileFromRider(nextRider));
        setProfileDirty(false);
      }
      setPasswordReset(result.data?.passwordReset || null);
    } catch (err) {
      setError(
        `${err.message}. Start Delivery Backend at ${getDeliveryApiUrl()}.`
      );
      setRider(null);
      if (!preserveDirtyProfile || !profileDirty) {
        setProfile({ ...EMPTY_PROFILE });
        setProfileDirty(false);
      }
      setPasswordReset(null);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    setProfileDirty(false);
    loadRider({ preserveDirtyProfile: false });
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [riderId]);

  useEffect(() => {
    if (!riderId) return;
    loadRider({ preserveDirtyProfile: true });
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [refreshTick]);

  async function saveProfile() {
    if (!riderId) return;
    const fullName = String(profile.fullName || '').trim();
    if (!fullName) {
      setError('Full name is required.');
      return;
    }
    setProfileBusy(true);
    setError('');
    setMessage('');
    try {
      const result = await deliveryApiRequest(`/api/admin/riders/${riderId}`, {
        method: 'PATCH',
        body: JSON.stringify(profile),
      });
      const nextRider = result.data?.rider || null;
      if (nextRider) {
        setRider(nextRider);
        setProfile(profileFromRider(nextRider));
        setProfileDirty(false);
      }
      setMessage('Bank, vehicle, and KYC details saved.');
    } catch (err) {
      setError(err.message);
    } finally {
      setProfileBusy(false);
    }
  }

  async function suspend() {
    setActionBusy(true);
    setError('');
    setMessage('');
    try {
      await deliveryApiRequest(`/api/admin/riders/${riderId}/suspend`, {
        method: 'POST',
        body: JSON.stringify({
          reason: suspendReason || 'Suspended by admin',
        }),
      });
      setMessage('Rider suspended and forced offline.');
      setSuspendReason('');
      await loadRider();
    } catch (err) {
      setError(err.message);
    } finally {
      setActionBusy(false);
    }
  }

  async function unsuspend() {
    setActionBusy(true);
    setError('');
    setMessage('');
    try {
      await deliveryApiRequest(`/api/admin/riders/${riderId}/unsuspend`, {
        method: 'POST',
      });
      setMessage('Rider reactivated.');
      await loadRider();
    } catch (err) {
      setError(err.message);
    } finally {
      setActionBusy(false);
    }
  }

  async function resetPassword() {
    const password = newPassword.trim();
    if (password.length < 6) {
      setError('Enter a new password with at least 6 characters.');
      return;
    }
    setActionBusy(true);
    setError('');
    setMessage('');
    try {
      const result = await deliveryApiRequest(
        `/api/admin/riders/${riderId}/password`,
        {
          method: 'PATCH',
          body: JSON.stringify({ newPassword: password }),
        }
      );
      if (result.data?.credentials) {
        setLastCredentials(result.data.credentials);
      }
      setMessage(
        'Password updated. Call / WhatsApp the rider with the new password.'
      );
      setNewPassword('');
      await loadRider();
    } catch (err) {
      setError(err.message);
    } finally {
      setActionBusy(false);
    }
  }

  async function resolvePendingReset(reject = false) {
    const password = newPassword.trim();
    if (!reject && password.length < 6) {
      setError('Enter a new password with at least 6 characters.');
      return;
    }
    setActionBusy(true);
    setError('');
    setMessage('');
    try {
      const result = await deliveryApiRequest(
        `/api/admin/riders/${riderId}/password-reset`,
        {
          method: 'PATCH',
          body: JSON.stringify(
            reject ? { reject: true } : { newPassword: password }
          ),
        }
      );
      if (!reject && result.data?.credentials) {
        setLastCredentials(result.data.credentials);
        setMessage(
          'Password updated from reset request. Inform the rider manually.'
        );
      } else {
        setMessage('Reset request rejected.');
      }
      setNewPassword('');
      await loadRider();
    } catch (err) {
      setError(err.message);
    } finally {
      setActionBusy(false);
    }
  }

  const qrSrc =
    resolveDeliveryMediaUrl(rider?.upiQrImageUrl) ||
    resolveMediaUrl(rider?.upiQrImageUrl);

  const onlineLabel =
    rider?.status === 'active'
      ? rider.isOnline
        ? 'Online'
        : 'Offline'
      : '—';

  return (
    <div className="rider-detail-page">
      {error ? <div className="alert-inline alert-error">{error}</div> : null}
      {message ? <div className="alert-inline alert-success">{message}</div> : null}
      {lastCredentials ? (
        <div className="banner banner-success">
          <div style={{ flex: 1 }}>
            <strong>Tell the rider</strong>
            <div style={{ marginTop: 6, fontSize: 13 }}>
              Phone <code>{lastCredentials.phone}</code> · New password{' '}
              <code>{lastCredentials.password}</code>
            </div>
          </div>
          <PremiumButton
            label="Copy"
            variant="ghost"
            showArrow={false}
            compact
            onClick={() => {
              const text = `Lane Cart delivery login\nPhone: ${lastCredentials.phone}\nNew password: ${lastCredentials.password}`;
              if (navigator?.clipboard?.writeText) {
                navigator.clipboard.writeText(text);
              }
            }}
          />
          <PremiumButton
            label="Dismiss"
            variant="ghost"
            showArrow={false}
            compact
            onClick={() => setLastCredentials(null)}
          />
        </div>
      ) : null}

      {loading && !rider ? (
        <div className="loading-inline">
          <span className="btn-spinner" />
          Loading rider details...
        </div>
      ) : !rider ? (
        <div className="empty-state">
          <p>Rider not found.</p>
          <Link href="/riders/manage" className="btn btn-ghost btn-compact">
            Back to All riders
          </Link>
        </div>
      ) : (
        <>
          <div className="vendor-detail-tabs">
            {TABS.map((tab) => (
              <button
                key={tab.id}
                type="button"
                className={`vendor-detail-tab${
                  activeTab === tab.id ? ' active' : ''
                }`}
                onClick={() => setActiveTab(tab.id)}
              >
                {tab.label}
              </button>
            ))}
            <PremiumButton
              label={loading ? 'Loading...' : 'Refresh'}
              variant="ghost"
              showArrow={false}
              onClick={() => loadRider({ preserveDirtyProfile: false })}
              disabled={loading || profileBusy}
              compact
            />
          </div>

          {activeTab === 'overview' ? (
            <div className="rider-detail-stack">
              <StaggeredEntrance index={0}>
                <div className="card vendor-overview-card compact rider-hero-card">
                  <div className="vendor-overview-body">
                    <div className="vendor-overview-main">
                      <div className="vendor-overview-avatar">
                        {(rider.fullName || '?').charAt(0).toUpperCase()}
                      </div>
                      <div className="rider-hero-copy">
                        <h2
                          className="heading-serif heading-serif-md"
                          style={{ margin: 0 }}
                        >
                          {rider.fullName}
                        </h2>
                        <p className="rider-hero-sub">
                          {rider.phone || '—'}
                          {rider.email ? ` · ${rider.email}` : ''}
                        </p>
                        <div className="rider-hero-badges">
                          <span className={statusBadgeClass(rider.status)}>
                            {rider.status}
                          </span>
                          {rider.status === 'active' ? (
                            <span
                              className={statusBadgeClass(
                                rider.isOnline ? 'active' : 'pending'
                              )}
                            >
                              {rider.isOnline ? 'Online' : 'Offline'}
                            </span>
                          ) : null}
                          {passwordReset ? (
                            <span className="badge badge-pending">
                              Password reset pending
                            </span>
                          ) : null}
                        </div>
                      </div>
                    </div>
                    <dl className="vendor-overview-meta compact">
                      <div>
                        <dt>City</dt>
                        <dd>{rider.city || '—'}</dd>
                      </div>
                      <div>
                        <dt>Vehicle</dt>
                        <dd>
                          {rider.vehicleType || 'Bike'}
                          {rider.vehicleNumber
                            ? ` · ${rider.vehicleNumber}`
                            : ''}
                        </dd>
                      </div>
                      <div>
                        <dt>Joined</dt>
                        <dd>{formatDate(rider.createdAt)}</dd>
                      </div>
                      <div>
                        <dt>Last online</dt>
                        <dd>{formatDateTime(rider.lastOnlineAt)}</dd>
                      </div>
                    </dl>
                  </div>
                </div>
              </StaggeredEntrance>

              <StaggeredEntrance index={1}>
                <div className="shop-tab-summary rider-summary-row">
                  <div className="shop-tab-summary-card is-primary">
                    <span>Presence</span>
                    <strong style={{ fontSize: 18 }}>{onlineLabel}</strong>
                  </div>
                  <div className="shop-tab-summary-card">
                    <span>City</span>
                    <strong style={{ fontSize: 18 }}>
                      {rider.city || '—'}
                    </strong>
                  </div>
                  <div className="shop-tab-summary-card">
                    <span>Vehicle</span>
                    <strong style={{ fontSize: 18 }}>
                      {rider.vehicleType || 'Bike'}
                    </strong>
                  </div>
                  <div className="shop-tab-summary-card">
                    <span>Payout</span>
                    <strong style={{ fontSize: 18 }}>
                      {rider.payoutMode || '—'}
                    </strong>
                  </div>
                </div>
              </StaggeredEntrance>

              <StaggeredEntrance index={2}>
                <div className="rider-profile-toolbar">
                  <div>
                    <strong>Edit profile</strong>
                    <p className="muted" style={{ margin: '4px 0 0' }}>
                      Correct personal, KYC, vehicle, and bank / UPI details.
                      Phone login stays unchanged.
                    </p>
                  </div>
                  <div className="rider-profile-toolbar-actions">
                    <PremiumButton
                      label="Reset changes"
                      variant="ghost"
                      showArrow={false}
                      compact
                      disabled={profileBusy || !profileDirty}
                      onClick={() => {
                        setProfile(profileFromRider(rider));
                        setProfileDirty(false);
                      }}
                    />
                    <PremiumButton
                      label={
                        profileBusy
                          ? 'Saving…'
                          : profileDirty
                            ? 'Save details'
                            : 'Saved'
                      }
                      compact
                      disabled={profileBusy || !profileDirty}
                      loading={profileBusy}
                      onClick={saveProfile}
                    />
                  </div>
                </div>
              </StaggeredEntrance>

              <StaggeredEntrance index={3}>
                <div className="rider-info-grid">
                  <section className="shop-panel rider-info-panel">
                    <div className="shop-panel-head compact">
                      <h3>Personal</h3>
                      <p>Contact and basic profile</p>
                    </div>
                    <div className="rider-field-list">
                      <Field
                        label="Full name"
                        name="fullName"
                        value={profile.fullName}
                        onChange={setProfileField}
                      />
                      <Field
                        label="Phone (login)"
                        name="phone"
                        value={rider.phone}
                        onChange={() => {}}
                        readOnly
                      />
                      <Field
                        label="Email"
                        name="email"
                        value={profile.email}
                        onChange={setProfileField}
                        type="email"
                      />
                      <Field
                        label="City"
                        name="city"
                        value={profile.city}
                        onChange={setProfileField}
                      />
                      <InfoBlock
                        label="Approved at"
                        value={formatDateTime(rider.approvedAt)}
                      />
                      <InfoBlock
                        label="Account note"
                        value={rider.rejectionReason}
                      />
                    </div>
                  </section>

                  <section className="shop-panel rider-info-panel">
                    <div className="shop-panel-head compact">
                      <h3>KYC</h3>
                      <p>Identity documents on file</p>
                    </div>
                    <div className="rider-field-list">
                      <Field
                        label="Aadhaar"
                        name="aadhaar"
                        value={profile.aadhaar}
                        onChange={setProfileField}
                      />
                      <Field
                        label="PAN"
                        name="pan"
                        value={profile.pan}
                        onChange={setProfileField}
                      />
                      <Field
                        label="Licence"
                        name="licence"
                        value={profile.licence}
                        onChange={setProfileField}
                      />
                    </div>
                  </section>

                  <section className="shop-panel rider-info-panel">
                    <div className="shop-panel-head compact">
                      <h3>Vehicle</h3>
                      <p>Delivery vehicle details</p>
                    </div>
                    <div className="rider-field-list">
                      <SelectField
                        label="Type"
                        name="vehicleType"
                        value={profile.vehicleType}
                        onChange={setProfileField}
                        options={VEHICLE_TYPES}
                      />
                      <Field
                        label="Number"
                        name="vehicleNumber"
                        value={profile.vehicleNumber}
                        onChange={setProfileField}
                        placeholder="UP32AB1234"
                      />
                      <Field
                        label="Model"
                        name="vehicleModel"
                        value={profile.vehicleModel}
                        onChange={setProfileField}
                      />
                      <Field
                        label="Color"
                        name="vehicleColor"
                        value={profile.vehicleColor}
                        onChange={setProfileField}
                      />
                    </div>
                  </section>

                  <section className="shop-panel rider-info-panel">
                    <div className="shop-panel-head compact">
                      <h3>Bank & UPI</h3>
                      <p>Payout account for settlements</p>
                    </div>
                    <div className="rider-field-list">
                      <Field
                        label="Account holder"
                        name="accountHolder"
                        value={profile.accountHolder}
                        onChange={setProfileField}
                      />
                      <Field
                        label="Bank"
                        name="bankName"
                        value={profile.bankName}
                        onChange={setProfileField}
                      />
                      <Field
                        label="Account no."
                        name="accountNumber"
                        value={profile.accountNumber}
                        onChange={setProfileField}
                      />
                      <Field
                        label="IFSC"
                        name="ifsc"
                        value={profile.ifsc}
                        onChange={setProfileField}
                        placeholder="SBIN0001234"
                      />
                      <Field
                        label="UPI ID"
                        name="upiId"
                        value={profile.upiId}
                        onChange={setProfileField}
                      />
                      <SelectField
                        label="Payout mode"
                        name="payoutMode"
                        value={profile.payoutMode}
                        onChange={setProfileField}
                        options={PAYOUT_MODES}
                      />
                    </div>
                    <div className="rider-qr-block">
                      <span>UPI QR</span>
                      {qrSrc ? (
                        // eslint-disable-next-line @next/next/no-img-element
                        <img
                          src={qrSrc}
                          alt={`UPI QR for ${rider.fullName || rider.phone}`}
                          className="rider-qr-image"
                        />
                      ) : (
                        <em className="muted">No QR uploaded</em>
                      )}
                    </div>
                  </section>
                </div>
              </StaggeredEntrance>
            </div>
          ) : null}

          {activeTab === 'account' ? (
            <div className="rider-detail-stack">
              <StaggeredEntrance index={0}>
                <div className="shop-tab-summary rider-summary-row">
                  <div className="shop-tab-summary-card is-primary">
                    <span>Status</span>
                    <strong style={{ fontSize: 18 }}>{rider.status}</strong>
                  </div>
                  <div className="shop-tab-summary-card">
                    <span>Presence</span>
                    <strong style={{ fontSize: 18 }}>{onlineLabel}</strong>
                  </div>
                  <div className="shop-tab-summary-card">
                    <span>Reset request</span>
                    <strong style={{ fontSize: 18 }}>
                      {passwordReset ? 'Pending' : 'None'}
                    </strong>
                  </div>
                  <div className="shop-tab-summary-card">
                    <span>Phone</span>
                    <strong style={{ fontSize: 18 }}>
                      {rider.phone || '—'}
                    </strong>
                  </div>
                </div>
              </StaggeredEntrance>

              <StaggeredEntrance index={1}>
                <div className="vendor-security-row rider-account-row">
                  <div className="card compact shop-profile-card">
                    <div className="shop-panel-head">
                      <h3>Account status</h3>
                      <p>Suspend or reactivate this delivery partner.</p>
                    </div>
                    {rider.status === 'active' ? (
                      <div className="rider-detail-form">
                        <input
                          className="input"
                          placeholder="Suspend reason (optional)"
                          value={suspendReason}
                          onChange={(e) => setSuspendReason(e.target.value)}
                        />
                        <PremiumButton
                          label="Suspend rider"
                          variant="danger"
                          showArrow={false}
                          compact
                          disabled={actionBusy}
                          loading={actionBusy}
                          onClick={suspend}
                        />
                      </div>
                    ) : rider.status === 'suspended' ? (
                      <div className="rider-detail-form">
                        {rider.rejectionReason ? (
                          <p className="rider-detail-note">
                            Reason: {rider.rejectionReason}
                          </p>
                        ) : null}
                        <PremiumButton
                          label="Reactivate rider"
                          compact
                          disabled={actionBusy}
                          loading={actionBusy}
                          onClick={unsuspend}
                        />
                      </div>
                    ) : rider.status === 'pending' ? (
                      <p className="rider-detail-note">
                        Approve or reject from{' '}
                        <Link href="/riders/registrations">
                          New registrations
                        </Link>
                        .
                      </p>
                    ) : (
                      <p className="rider-detail-note">
                        {rider.rejectionReason ||
                          'This rider was rejected and cannot be reactivated here.'}
                      </p>
                    )}
                  </div>

                  <div className="card compact shop-profile-card">
                    <div className="shop-panel-head">
                      <h3>Reset password</h3>
                      <p>
                        {passwordReset
                          ? `Pending request · ${formatDateTime(
                              passwordReset.createdAt
                            )}`
                          : 'Set a new login password, then tell the rider.'}
                      </p>
                    </div>
                    <div className="rider-detail-form">
                      <input
                        className="input"
                        type="text"
                        placeholder="New password (min 6 chars)"
                        value={newPassword}
                        onChange={(e) => setNewPassword(e.target.value)}
                      />
                      {passwordReset ? (
                        <div className="rider-account-actions">
                          <PremiumButton
                            label={
                              actionBusy ? 'Saving…' : 'Confirm reset request'
                            }
                            compact
                            disabled={actionBusy}
                            loading={actionBusy}
                            onClick={() => resolvePendingReset(false)}
                          />
                          <PremiumButton
                            label="Reject request"
                            variant="danger"
                            showArrow={false}
                            compact
                            disabled={actionBusy}
                            onClick={() => resolvePendingReset(true)}
                          />
                        </div>
                      ) : (
                        <PremiumButton
                          label={actionBusy ? 'Saving…' : 'Reset password'}
                          compact
                          disabled={actionBusy}
                          loading={actionBusy}
                          onClick={resetPassword}
                        />
                      )}
                    </div>
                  </div>
                </div>
              </StaggeredEntrance>
            </div>
          ) : null}
        </>
      )}
    </div>
  );
}
