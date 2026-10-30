'use client';

import { useEffect, useMemo, useState } from 'react';
import AdminShell from '@/components/AdminShell';
import FilterChips from '@/components/ui/FilterChips';
import StatCard from '@/components/ui/StatCard';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import { customersApiRequest, getCustomersApiUrl } from '@/lib/api';
import { useAdminRefreshTick } from '@/lib/adminAutoRefresh';

const FILTER_OPTIONS = [
  { value: 'all', label: 'All users' },
  { value: 'pending', label: 'Pending bids' },
  { value: 'cart', label: 'With cart' },
  { value: 'accepted', label: 'Accepted' },
  { value: 'complete', label: 'No pending' },
];

function formatDate(value) {
  if (!value) return '—';
  return new Date(value).toLocaleString('en-IN', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  });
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

function formatMoney(value) {
  return new Intl.NumberFormat('en-IN', {
    style: 'currency',
    currency: 'INR',
    maximumFractionDigits: 0,
  }).format(Number(value) || 0);
}

export default function PriceRequestsPage() {
  const [users, setUsers] = useState([]);
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(true);
  const [filter, setFilter] = useState('all');
  const [search, setSearch] = useState('');
  const [openDeviceId, setOpenDeviceId] = useState('');
  const [savingId, setSavingId] = useState('');
  const refreshTick = useAdminRefreshTick();

  async function load() {
    setLoading(true);
    try {
      const result = await customersApiRequest(
        '/api/admin/price-requests?grouped=1&limit=200'
      );
      setUsers(result.data?.users || []);
      setError('');
    } catch (err) {
      setError(
        `${err.message}. Start Customers Backend at ${getCustomersApiUrl()}.`
      );
      setUsers([]);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    load();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [refreshTick]);

  async function saveRequest(row, patch) {
    setSavingId(row.id);
    setError('');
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

  const totals = useMemo(
    () => ({
      pending: users.reduce(
        (sum, user) => sum + (user.pendingCount || 0),
        0
      ),
      requests: users.reduce(
        (sum, user) => sum + (user.requestCount || 0),
        0
      ),
      accepted: users.reduce(
        (sum, user) => sum + (user.acceptedCount || 0),
        0
      ),
      withCart: users.filter((user) => (user.cartLineCount || 0) > 0).length,
    }),
    [users]
  );

  const visibleUsers = useMemo(() => {
    const query = search.trim().toLowerCase();
    return users.filter((user) => {
      if (filter === 'pending' && !(user.pendingCount > 0)) return false;
      if (filter === 'cart' && !(user.cartLineCount > 0)) return false;
      if (filter === 'accepted' && !(user.acceptedCount > 0)) return false;
      if (filter === 'complete' && user.pendingCount > 0) return false;
      if (!query) return true;
      return [
        user.customerName,
        user.customerMobile,
        user.market,
        user.deviceId,
        ...(user.requestProducts || []).map((row) => row.productName),
        ...(user.requestProducts || []).map((row) => row.requestNumber),
      ].some((value) => String(value || '').toLowerCase().includes(query));
    });
  }, [users, filter, search]);

  return (
    <AdminShell>
      <div className="price-requests-page">
        {error ? <div className="alert-inline alert-error">{error}</div> : null}

        <StaggeredEntrance index={0}>
          <div className="price-requests-notice">
            <div className="price-requests-notice-icon">₹</div>
            <div>
              <strong>
                {totals.pending
                  ? `${totals.pending} bid${totals.pending === 1 ? '' : 's'} awaiting review`
                  : 'No price bids need review'}
              </strong>
              <p>
                Review bids on this page. Approve or reject offers here —
                approved prices stay valid for 24 hours.
              </p>
            </div>
          </div>
        </StaggeredEntrance>

        <StaggeredEntrance index={1}>
          <div className="price-requests-summary">
            <StatCard
              label="Customers"
              value={loading ? '…' : users.length}
              icon="orders"
              accent="neon"
            />
            <StatCard
              label="Pending bids"
              value={loading ? '…' : totals.pending}
              icon="pending"
              accent="gold"
            />
            <StatCard
              label="All requests"
              value={loading ? '…' : totals.requests}
              icon="products"
              accent="purple"
            />
            <StatCard
              label="Accepted"
              value={loading ? '…' : totals.accepted}
              icon="active"
              accent="mint"
            />
            <StatCard
              label="With cart"
              value={loading ? '…' : totals.withCart}
              icon="active"
              accent="neon"
            />
          </div>
        </StaggeredEntrance>

        <StaggeredEntrance index={2}>
          <div className="price-requests-toolbar">
            <FilterChips
              options={FILTER_OPTIONS}
              value={filter}
              onChange={setFilter}
            />
            <div className="price-requests-search-wrap">
              <input
                className="input price-requests-search"
                value={search}
                onChange={(event) => setSearch(event.target.value)}
                placeholder="Search customer, mobile or product"
              />
              <button
                type="button"
                className="btn btn-ghost btn-compact"
                onClick={load}
                disabled={loading}
              >
                Refresh
              </button>
              <span>
                {loading
                  ? 'Loading…'
                  : `${visibleUsers.length} shown · ${users.length} total`}
              </span>
            </div>
          </div>
        </StaggeredEntrance>

        <StaggeredEntrance index={3}>
          {loading ? (
            <div className="price-requests-empty">Loading price requests…</div>
          ) : users.length === 0 ? (
            <div className="price-requests-empty">
              No price requests yet.
            </div>
          ) : visibleUsers.length === 0 ? (
            <div className="price-requests-empty">
              No customers match this filter or search.
            </div>
          ) : (
            <div className="price-requests-list">
              {visibleUsers.map((user) => (
                <UserPriceRow
                  key={user.deviceId}
                  user={user}
                  open={openDeviceId === user.deviceId}
                  savingId={savingId}
                  onToggle={() =>
                    setOpenDeviceId((current) =>
                      current === user.deviceId ? '' : user.deviceId
                    )
                  }
                  onSave={saveRequest}
                />
              ))}
            </div>
          )}
        </StaggeredEntrance>
      </div>
    </AdminShell>
  );
}

function UserPriceRow({ user, open, savingId, onToggle, onSave }) {
  const pending = user.pendingCount || 0;
  const products = (user.requestProducts || []).slice(0, 3);
  const requests = user.requests || [];
  const cartProducts = user.cartProducts || [];

  return (
    <article
      className={`price-request-user-card${pending ? ' needs-action' : ''}${
        open ? ' is-open' : ''
      }`}
    >
      <div className="price-request-user-accent" />
      <div className="price-request-user-shell">
        <div className="price-request-user-top">
          <div className="price-request-user-main">
            <div className="price-request-user-heading">
              <div>
                <span>Customer bids</span>
                <strong>{user.customerName || 'Customer'}</strong>
                <small>
                  {user.customerMobile || 'No mobile'} ·{' '}
                  {user.market || 'Aminabad'}
                </small>
              </div>
              <span
                className={`price-request-user-status${
                  pending ? ' is-pending' : ''
                }`}
              >
                {pending ? `${pending} pending` : 'Reviewed'}
              </span>
            </div>

            <div className="price-request-user-facts">
              <div>
                <span>Requests</span>
                <strong>{user.requestCount || 0}</strong>
                <small>{user.acceptedCount || 0} accepted</small>
              </div>
              <div>
                <span>Cart</span>
                <strong>{user.cartLineCount || 0} products</strong>
                <small>{user.cartItemCount || 0} total quantity</small>
              </div>
              <div>
                <span>Locked</span>
                <strong>{user.lockedCount || 0}</strong>
                <small>price requests</small>
              </div>
              <div>
                <span>Last activity</span>
                <strong>{formatDate(user.latestUpdatedAt)}</strong>
                <small>{String(user.deviceId || '').slice(-10)}</small>
              </div>
            </div>

            {products.length ? (
              <div className="price-request-products">
                {products.map((product) => (
                  <div
                    className="price-request-product"
                    key={product.id || product.requestNumber}
                  >
                    <strong>{product.productName || 'Product'}</strong>
                    <span>
                      {formatMoney(product.listedPrice)} →{' '}
                      {formatMoney(product.requestedPrice)}
                    </span>
                  </div>
                ))}
                {(user.requestProducts || []).length > products.length ? (
                  <span className="price-request-products-more">
                    +{user.requestProducts.length - products.length} more
                  </span>
                ) : null}
              </div>
            ) : null}
          </div>

          <div className="price-request-user-action">
            <button
              type="button"
              className={`btn btn-compact ${open ? 'btn-ghost' : 'btn-primary'}`}
              onClick={onToggle}
            >
              {open ? 'Close' : 'Review bids'}
            </button>
          </div>
        </div>

        {open ? (
          <div className="price-request-review-panel">
            <div className="price-request-review-section">
              <h4>Cart snapshot</h4>
              {cartProducts.length === 0 ? (
                <p className="price-request-review-empty">
                  Cart is empty for this customer right now.
                </p>
              ) : (
                <div className="price-request-cart-grid">
                  {cartProducts.map((item) => (
                    <div
                      className={`price-request-cart-item${
                        item.hasPriceRequest ? ' has-bid' : ''
                      }`}
                      key={`${item.productId}-${item.name}`}
                    >
                      <strong>{item.name}</strong>
                      <span>
                        Qty {item.quantity} · {formatMoney(item.price)}
                        {item.hasPriceRequest ? ' · has bid' : ''}
                      </span>
                    </div>
                  ))}
                </div>
              )}
            </div>

            <div className="price-request-review-section">
              <h4>
                Price requests
                {pending ? ` · ${pending} pending` : ''}
              </h4>
              {requests.length === 0 ? (
                <p className="price-request-review-empty">
                  No price requests for this customer.
                </p>
              ) : (
                <div className="price-request-bid-list">
                  {requests.map((row) => (
                    <PriceBidCard
                      key={row.id}
                      row={row}
                      saving={savingId === row.id}
                      onSave={onSave}
                    />
                  ))}
                </div>
              )}
            </div>
          </div>
        ) : null}
      </div>
    </article>
  );
}

function PriceBidCard({ row, saving, onSave }) {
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
      className={`price-bid-card${
        pending
          ? ' is-pending'
          : locked
            ? ' is-locked'
            : acceptedActive
              ? ' is-accepted'
              : ''
      }`}
    >
      <div className="price-bid-heading">
        <div>
          <strong>
            {row.requestNumber} · {row.productName}
          </strong>
          <small>
            Listed {formatMoney(row.listedPrice)} → Offer{' '}
            {formatMoney(row.requestedPrice)}
            {diff !== 0 ? ` (${diff > 0 ? '+' : ''}${diff})` : ''} · Qty{' '}
            {row.quantity || 1}
          </small>
        </div>
        <span className="price-bid-status">{row.status}</span>
      </div>

      <div className="price-bid-meta">
        Attempt {row.bidAttempt || 1}/3 · Rejects {row.rejectCount ?? 0}/3
        {row.customerMessage ? ` · ${row.customerMessage}` : ''}
      </div>

      {acceptedActive ? (
        <div className="price-bid-note is-ok">
          Approved {formatMoney(row.acceptedPrice || row.requestedPrice)} until{' '}
          {formatWhen(row.acceptedUntil)}
        </div>
      ) : null}

      {locked && row.lockedUntil ? (
        <div className="price-bid-note is-error">
          Locked until {formatWhen(row.lockedUntil)}
        </div>
      ) : null}

      {history.length > 0 ? (
        <div className="price-bid-history">
          {history.map((entry, index) => (
            <div key={`${entry.attempt}-${entry.status}-${index}`}>
              <span>#{entry.attempt || index + 1}</span>
              <strong>{formatMoney(entry.price)}</strong>
              <em>{entry.status}</em>
              <small>{formatWhen(entry.at)}</small>
            </div>
          ))}
        </div>
      ) : null}

      <label>
        <span>Admin note</span>
        <textarea
          className="input"
          value={adminNote}
          onChange={(event) => setAdminNote(event.target.value)}
          rows={2}
          placeholder="Optional note"
        />
      </label>

      <div className="price-bid-actions">
        {pending ? (
          <>
            <button
              type="button"
              className="btn btn-primary btn-compact"
              disabled={saving}
              onClick={() => onSave(row, { status: 'accepted', adminNote })}
            >
              {saving ? 'Saving…' : 'Approve offer'}
            </button>
            <button
              type="button"
              className="btn btn-ghost btn-compact price-bid-reject"
              disabled={saving}
              onClick={() =>
                onSave(row, {
                  status: 'rejected',
                  adminNote: adminNote || 'Increasing price may help you',
                })
              }
            >
              {saving ? 'Saving…' : 'Not approve'}
            </button>
          </>
        ) : (
          <button
            type="button"
            className="btn btn-ghost btn-compact"
            disabled={saving}
            onClick={() => onSave(row, { status: row.status, adminNote })}
          >
            {saving ? 'Saving…' : 'Save note'}
          </button>
        )}
      </div>
    </div>
  );
}
