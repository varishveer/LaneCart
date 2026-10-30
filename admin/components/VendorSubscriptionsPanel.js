'use client';

import { useEffect, useState } from 'react';
import PremiumButton from '@/components/ui/PremiumButton';
import SectionCard from '@/components/ui/SectionCard';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import FilterChips from '@/components/ui/FilterChips';
import { apiRequest } from '@/lib/api';
import { useAdminRefreshTick } from '@/lib/adminAutoRefresh';

const STATUS_OPTIONS = [
  { value: 'pending', label: 'Pending' },
  { value: 'approved', label: 'Approved' },
  { value: 'rejected', label: 'Rejected' },
  { value: 'all', label: 'All' },
];

function planLabel(plan) {
  if (plan === 'basic') return 'Basic';
  if (plan === 'gold') return 'Gold';
  return 'Standard';
}

function statusBadge(status) {
  if (status === 'approved') return 'badge badge-approved';
  if (status === 'pending') return 'badge badge-pending';
  if (status === 'rejected') return 'badge badge-rejected';
  return 'badge';
}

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

export default function VendorSubscriptionsPanel() {
  const [status, setStatus] = useState('pending');
  const [requests, setRequests] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [actionId, setActionId] = useState('');
  const [rejectReasons, setRejectReasons] = useState({});
  const refreshTick = useAdminRefreshTick();

  async function loadRequests(nextStatus = status) {
    setLoading(true);
    setError('');
    try {
      const query = nextStatus === 'all' ? '?status=all' : `?status=${nextStatus}`;
      const result = await apiRequest(`/api/admin/subscriptions${query}`);
      setRequests(result.data.requests || []);
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadRequests(status);
  }, [status, refreshTick]);

  async function approve(id) {
    const request = requests.find((item) => item.id === id);
    const shop = request?.vendor?.shopName || 'this vendor';
    const plan = planLabel(request?.requestedPlan);
    const utr = request?.paymentUtr || '—';
    const ok = window.confirm(
      `Approve ${plan} for ${shop}?\n\nUTR: ${utr}\nAmount: ₹${request?.amount ?? '—'}\n\nThis activates the plan for 30 days (stacked if renewing early).`
    );
    if (!ok) return;

    setActionId(id);
    setError('');
    try {
      await apiRequest(`/api/admin/subscriptions/${id}/approve`, { method: 'POST' });
      await loadRequests(status);
    } catch (err) {
      setError(err.message);
    } finally {
      setActionId('');
    }
  }

  async function reject(id) {
    const request = requests.find((item) => item.id === id);
    const shop = request?.vendor?.shopName || 'this vendor';
    const ok = window.confirm(
      `Reject subscription payment for ${shop}?\n\nUTR: ${request?.paymentUtr || '—'}`
    );
    if (!ok) return;

    setActionId(id);
    setError('');
    try {
      await apiRequest(`/api/admin/subscriptions/${id}/reject`, {
        method: 'POST',
        body: JSON.stringify({
          rejectionReason: rejectReasons[id] || 'Payment could not be verified',
        }),
      });
      setRejectReasons((prev) => ({ ...prev, [id]: '' }));
      await loadRequests(status);
    } catch (err) {
      setError(err.message);
    } finally {
      setActionId('');
    }
  }

  async function copyText(value, label = 'Copied') {
    try {
      await navigator.clipboard.writeText(value);
      setError('');
      window.alert(label);
    } catch (_) {
      setError('Could not copy to clipboard');
    }
  }

  return (
    <>
      <div className="filter-bar">
        <FilterChips options={STATUS_OPTIONS} value={status} onChange={setStatus} />
        <span className="muted" style={{ fontSize: 13 }}>
          {loading ? '...' : `${requests.length} request${requests.length !== 1 ? 's' : ''}`}
        </span>
      </div>

      {error ? <div className="alert-inline alert-error">{error}</div> : null}

      <StaggeredEntrance index={0}>
        <SectionCard
          title="Subscription requests"
          subtitle="Approve to activate the requested plan on the vendor account — no profile change needed"
          noPadding
        >
          <div className="subscription-requests-sheet">
            {loading ? (
              <div className="loading-inline">
                <span className="btn-spinner" />
                Loading subscription requests...
              </div>
            ) : requests.length === 0 ? (
              <div className="empty-state">
                <div className="empty-state-icon">
                  <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
                    <rect x="1" y="4" width="22" height="16" rx="2" />
                    <line x1="1" y1="10" x2="23" y2="10" />
                  </svg>
                </div>
                <p>No subscription requests for this filter.</p>
              </div>
            ) : (
              <div className={`subscription-request-list${status === 'pending' || status === 'all' ? '' : ' no-actions'}`}>
                <div className="subscription-request-head" aria-hidden="true">
                  <span>Vendor & contact</span>
                  <span>Plan & amount</span>
                  <span>UTR ID</span>
                  <span>Request status</span>
                  {status === 'pending' || status === 'all' ? <span>Action</span> : null}
                </div>

                {requests.map((request) => {
                  const vendor = request.vendor || {};
                  const busy = actionId === request.id;
                  const isPending = request.status === 'pending';

                  return (
                    <article
                      className={`subscription-request-row${isPending ? '' : ' is-complete'}`}
                      key={request.id}
                    >
                      <div className="subscription-request-vendor">
                        <div className="shop-avatar">
                          {vendor.shopName?.charAt(0)?.toUpperCase() || '?'}
                        </div>
                        <div className="subscription-request-value">
                          <strong>{vendor.shopName || 'Unknown shop'}</strong>
                          <span>{vendor.ownerName || 'Owner not available'}</span>
                          <span className="subscription-contact">
                            {vendor.mobile || 'No mobile'}
                          </span>
                          {vendor.shopId ? <span>Shop ID: {vendor.shopId}</span> : null}
                        </div>
                      </div>

                      <div className="subscription-request-value">
                        <span className="subscription-mobile-label">Plan & amount</span>
                        <strong className="subscription-plan-change">
                          {planLabel(request.currentPlan)}
                          <span>→</span>
                          {planLabel(request.requestedPlan)}
                        </strong>
                        <span className="subscription-amount">₹{request.amount}/-</span>
                      </div>

                      <div className="subscription-request-value">
                        <span className="subscription-mobile-label">UTR ID</span>
                        <div className="subscription-utr-line">
                          <span className={request.paymentUtr ? 'subscription-utr' : 'muted'}>
                            {request.paymentUtr || 'UTR not submitted'}
                          </span>
                          {request.paymentUtr ? (
                            <button
                              type="button"
                              className="subscription-copy-button"
                              onClick={() => copyText(request.paymentUtr, 'UTR copied')}
                            >
                              Copy
                            </button>
                          ) : null}
                        </div>
                        {request.utrSubmittedAt ? (
                          <span>Submitted {formatDate(request.utrSubmittedAt)}</span>
                        ) : null}
                      </div>

                      <div className="subscription-request-value">
                        <span className="subscription-mobile-label">Request status</span>
                        <div className="subscription-status-line">
                          <span className={statusBadge(request.status)}>{request.status}</span>
                          <span>{formatDate(request.createdAt)}</span>
                        </div>
                        {request.status === 'rejected' ? (
                          <span>{request.rejectionReason || 'Payment could not be verified'}</span>
                        ) : request.status === 'approved' ? (
                          <span>Approved {formatDate(request.reviewedAt)}</span>
                        ) : (
                          <span>Awaiting verification</span>
                        )}
                      </div>

                      {isPending ? (
                        <div className="subscription-request-actions">
                          <span className="subscription-mobile-label">Action</span>
                          <input
                            className="input subscription-reject-input"
                            placeholder="Rejection reason (optional)"
                            value={rejectReasons[request.id] || ''}
                            onChange={(event) =>
                              setRejectReasons((prev) => ({
                                ...prev,
                                [request.id]: event.target.value,
                              }))
                            }
                          />
                          <div className="subscription-action-buttons">
                            <PremiumButton
                              label={busy ? 'Working...' : 'Approve'}
                              compact
                              loading={busy}
                              onClick={() => approve(request.id)}
                              disabled={busy || !request.paymentUtr}
                            />
                            <PremiumButton
                              label="Reject"
                              variant="danger"
                              showArrow={false}
                              compact
                              onClick={() => reject(request.id)}
                              disabled={busy}
                            />
                          </div>
                          {!request.paymentUtr ? (
                            <span className="subscription-action-note">
                              Approve unlocks after UTR
                            </span>
                          ) : null}
                        </div>
                      ) : (
                        <div className="subscription-request-actions is-empty" aria-hidden="true" />
                      )}
                    </article>
                  );
                })}
              </div>
            )}
          </div>
        </SectionCard>
      </StaggeredEntrance>
    </>
  );
}
