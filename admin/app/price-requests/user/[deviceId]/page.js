'use client';

import { useEffect, useMemo, useState } from 'react';
import { useParams } from 'next/navigation';
import AdminShell from '@/components/AdminShell';
import PageHeader from '@/components/ui/PageHeader';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import {
  customersApiRequest,
  getCustomersApiUrl,
} from '@/lib/api';
import { useAdminRefreshTick } from '@/lib/adminAutoRefresh';

export default function PriceRequestUserPage() {
  const params = useParams();
  const deviceId = decodeURIComponent(params?.deviceId || '');
  const [user, setUser] = useState(null);
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(true);
  const [savingId, setSavingId] = useState('');
  const refreshTick = useAdminRefreshTick();

  async function load() {
    if (!deviceId) return;
    setLoading(true);
    try {
      const result = await customersApiRequest(
        `/api/admin/price-requests/users/${encodeURIComponent(deviceId)}`
      );
      setUser(result.data?.user || null);
      setError('');
    } catch (err) {
      setError(
        `${err.message}. Start Customers Backend at ${getCustomersApiUrl()}.`
      );
      setUser(null);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    load();
  }, [deviceId, refreshTick]);

  async function saveRequest(row, patch) {
    setSavingId(row.id);
    try {
      await customersApiRequest(`/api/admin/price-requests/${row.id}`, {
        method: 'PATCH',
        body: JSON.stringify(patch),
      });
      await load();
    } catch (err) {
      setError(err.message || 'Failed to update price request');
    } finally {
      setSavingId('');
    }
  }

  const requests = user?.requests || [];
  const pending = useMemo(
    () => requests.filter((r) => r.status === 'pending'),
    [requests]
  );

  return (
    <AdminShell>
      <PageHeader
        eyebrow="Price request · user"
        title={user?.customerName || (loading ? 'Loading…' : 'Customer')}
        subtitle={
          user
            ? `${user.customerMobile || 'No mobile'} · ${user.market || 'Aminabad'} · Cart ${user.cartLineCount || 0} products`
            : 'Approve bids for products that have a price request.'
        }
      />
      {error ? <div className="alert-inline alert-error">{error}</div> : null}

      {loading ? (
        <p style={{ opacity: 0.7 }}>Loading user details…</p>
      ) : !user ? (
        <p style={{ opacity: 0.7 }}>User not found.</p>
      ) : (
        <>
          <StaggeredEntrance index={0}>
            <div
              style={{
                display: 'grid',
                gridTemplateColumns: 'repeat(auto-fit, minmax(180px, 1fr))',
                gap: 12,
                marginBottom: 22,
              }}
            >
              <InfoChip
                label="Pending bids"
                value={String(user.pendingCount || 0)}
              />
              <InfoChip
                label="Cart products"
                value={String(user.cartLineCount || 0)}
              />
              <InfoChip
                label="Total qty in cart"
                value={String(user.cartItemCount || 0)}
              />
              <InfoChip
                label="All requests"
                value={String(user.requestCount || 0)}
              />
            </div>
          </StaggeredEntrance>

          <StaggeredEntrance index={1}>
            <SectionTitle>Cart snapshot</SectionTitle>
            {(user.cartProducts || []).length === 0 ? (
              <p style={{ opacity: 0.65, marginBottom: 22 }}>
                Cart is empty for this user right now.
              </p>
            ) : (
              <div
                style={{
                  display: 'grid',
                  gap: 8,
                  marginBottom: 24,
                }}
              >
                {user.cartProducts.map((item) => (
                  <div
                    key={`${item.productId}-${item.name}`}
                    style={{
                      display: 'flex',
                      justifyContent: 'space-between',
                      gap: 10,
                      padding: '10px 12px',
                      borderRadius: 10,
                      border: item.hasPriceRequest
                        ? '1px solid rgba(124, 92, 255, 0.45)'
                        : '1px solid rgba(255,255,255,0.08)',
                      background: item.hasPriceRequest
                        ? 'rgba(124, 92, 255, 0.08)'
                        : 'rgba(255,255,255,0.03)',
                      fontSize: 13,
                    }}
                  >
                    <div>
                      <div style={{ fontWeight: 600 }}>{item.name}</div>
                      <div style={{ opacity: 0.6, marginTop: 2 }}>
                        Qty {item.quantity} · ₹{item.price}
                        {item.hasPriceRequest ? ' · has price request' : ''}
                      </div>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </StaggeredEntrance>

          <StaggeredEntrance index={2}>
            <SectionTitle>
              Price requests {pending.length ? `(${pending.length} pending)` : ''}
            </SectionTitle>
            {requests.length === 0 ? (
              <p style={{ opacity: 0.65 }}>No price requests for this user.</p>
            ) : (
              <div style={{ display: 'grid', gap: 14 }}>
                {requests.map((row) => (
                  <PriceRequestCard
                    key={row.id}
                    row={row}
                    saving={savingId === row.id}
                    onSave={saveRequest}
                  />
                ))}
              </div>
            )}
          </StaggeredEntrance>
        </>
      )}
    </AdminShell>
  );
}

function SectionTitle({ children }) {
  return (
    <h3
      style={{
        margin: '0 0 12px',
        fontSize: 14,
        letterSpacing: 0.4,
        textTransform: 'uppercase',
        opacity: 0.7,
      }}
    >
      {children}
    </h3>
  );
}

function InfoChip({ label, value }) {
  return (
    <div
      style={{
        border: '1px solid rgba(255,255,255,0.08)',
        borderRadius: 12,
        padding: '12px 14px',
        background: 'rgba(255,255,255,0.03)',
      }}
    >
      <div style={{ fontSize: 11, opacity: 0.55 }}>{label}</div>
      <div style={{ fontSize: 20, fontWeight: 700, marginTop: 4 }}>{value}</div>
    </div>
  );
}

function formatWhen(value) {
  if (!value) return '';
  try {
    return new Date(value).toLocaleString('en-IN', {
      day: '2-digit',
      month: 'short',
      hour: '2-digit',
      minute: '2-digit',
    });
  } catch (_) {
    return String(value);
  }
}

function PriceRequestCard({ row, saving, onSave }) {
  const [adminNote, setAdminNote] = useState(row.adminNote || '');

  useEffect(() => {
    setAdminNote(row.adminNote || '');
  }, [row]);

  const diff = (row.requestedPrice || 0) - (row.listedPrice || 0);
  const pending = row.status === 'pending';
  const locked = row.status === 'locked' || row.lockedToListed;
  const acceptedActive = row.approvedPriceActive;
  const history = Array.isArray(row.bidHistory) ? row.bidHistory : [];

  return (
    <div
      style={{
        border: pending
          ? '1px solid rgba(255, 193, 7, 0.35)'
          : locked
            ? '1px solid rgba(231, 76, 60, 0.35)'
            : acceptedActive
              ? '1px solid rgba(46, 204, 113, 0.35)'
              : '1px solid rgba(255,255,255,0.08)',
        borderRadius: 14,
        padding: 16,
        background: pending
          ? 'rgba(255, 193, 7, 0.06)'
          : locked
            ? 'rgba(231, 76, 60, 0.06)'
            : acceptedActive
              ? 'rgba(46, 204, 113, 0.06)'
              : 'rgba(255,255,255,0.03)',
      }}
    >
      <div style={{ fontWeight: 700, fontSize: 16 }}>
        {row.requestNumber} · {row.productName}
      </div>
      <div style={{ fontSize: 13, marginTop: 10, opacity: 0.9 }}>
        Listed ₹{row.listedPrice} → Offer ₹{row.requestedPrice}
        {diff !== 0 ? ` (${diff > 0 ? '+' : ''}${diff})` : ''} · Qty{' '}
        {row.quantity || 1}
      </div>
      <div style={{ fontSize: 12, opacity: 0.55, marginTop: 4 }}>
        Attempt {row.bidAttempt || 1}/3 · Rejects {row.rejectCount ?? 0}/3 ·
        Status: {row.status}
        {row.customerMessage ? ` · ${row.customerMessage}` : ''}
      </div>
      {acceptedActive ? (
        <div style={{ fontSize: 12, color: '#69f0ae', marginTop: 4 }}>
          Approved ₹{row.acceptedPrice || row.requestedPrice} valid until{' '}
          {formatWhen(row.acceptedUntil)}
        </div>
      ) : null}
      {locked && row.lockedUntil ? (
        <div style={{ fontSize: 12, color: '#ff8a80', marginTop: 4 }}>
          Locked until {formatWhen(row.lockedUntil)}
        </div>
      ) : null}

      {history.length > 0 ? (
        <div
          style={{
            marginTop: 12,
            padding: 10,
            borderRadius: 10,
            background: 'rgba(0,0,0,0.22)',
            border: '1px solid rgba(255,255,255,0.06)',
          }}
        >
          <div
            style={{
              fontSize: 11,
              letterSpacing: 0.4,
              textTransform: 'uppercase',
              opacity: 0.55,
              marginBottom: 8,
            }}
          >
            Bid timeline · same request
          </div>
          <div style={{ display: 'grid', gap: 6 }}>
            {history.map((entry, index) => (
              <div
                key={`${entry.attempt}-${entry.status}-${index}`}
                style={{
                  display: 'flex',
                  gap: 10,
                  alignItems: 'baseline',
                  fontSize: 12,
                  opacity: 0.9,
                }}
              >
                <span style={{ minWidth: 54, opacity: 0.55 }}>
                  #{entry.attempt || index + 1}
                </span>
                <span style={{ fontWeight: 600 }}>₹{entry.price}</span>
                <span style={{ opacity: 0.7 }}>{entry.status}</span>
                <span style={{ marginLeft: 'auto', opacity: 0.45 }}>
                  {formatWhen(entry.at)}
                </span>
              </div>
            ))}
          </div>
        </div>
      ) : null}

      <label
        style={{ display: 'block', fontSize: 12, opacity: 0.8, marginTop: 10 }}
      >
        Admin note
        <textarea
          value={adminNote}
          onChange={(e) => setAdminNote(e.target.value)}
          rows={2}
          style={{ ...fieldStyle, resize: 'vertical' }}
        />
      </label>

      <div style={{ display: 'flex', gap: 10, flexWrap: 'wrap', marginTop: 12 }}>
        {pending ? (
          <>
            <button
              type="button"
              disabled={saving}
              onClick={() => onSave(row, { status: 'accepted', adminNote })}
              style={btnStyle('#2ecc71', '#0b1a12', saving)}
            >
              {saving ? 'Saving…' : 'Approve offer'}
            </button>
            <button
              type="button"
              disabled={saving}
              onClick={() =>
                onSave(row, {
                  status: 'rejected',
                  adminNote: adminNote || 'Increasing price may help you',
                })
              }
              style={btnStyle('#e74c3c', '#fff', saving)}
            >
              {saving ? 'Saving…' : 'Not approve'}
            </button>
          </>
        ) : (
          <button
            type="button"
            disabled={saving}
            onClick={() => onSave(row, { status: row.status, adminNote })}
            style={btnStyle('#7c5cff', '#fff', saving)}
          >
            {saving ? 'Saving…' : 'Save note'}
          </button>
        )}
      </div>
    </div>
  );
}

function btnStyle(bg, color, saving) {
  return {
    background: bg,
    color,
    border: 0,
    borderRadius: 8,
    padding: '10px 14px',
    cursor: 'pointer',
    fontWeight: 700,
    opacity: saving ? 0.6 : 1,
  };
}

const fieldStyle = {
  display: 'block',
  width: '100%',
  marginTop: 6,
  background: '#1a1a22',
  color: '#fff',
  border: '1px solid rgba(255,255,255,0.12)',
  borderRadius: 8,
  padding: '8px 10px',
};
