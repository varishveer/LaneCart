'use client';

import { useEffect, useMemo, useState } from 'react';
import AdminShell from '@/components/AdminShell';
import FilterChips from '@/components/ui/FilterChips';
import StatCard from '@/components/ui/StatCard';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import {
  customersApiRequest,
  getCustomersApiUrl,
  resolveCustomerMediaUrl,
} from '@/lib/api';
import { useAdminRefreshTick } from '@/lib/adminAutoRefresh';

const FILTER_OPTIONS = [
  { value: 'all', label: 'All' },
  { value: 'searching', label: 'Searching' },
  { value: 'found', label: 'Found' },
  { value: 'not_found', label: 'Not found' },
];

function statusLabel(status) {
  if (status === 'not_found') return 'Not found';
  return String(status || 'searching').replaceAll('_', ' ');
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

function formatMoney(value) {
  const amount = Number(value);
  if (!Number.isFinite(amount) || amount <= 0) return '—';
  return new Intl.NumberFormat('en-IN', {
    style: 'currency',
    currency: 'INR',
    maximumFractionDigits: 0,
  }).format(amount);
}

export default function EnquiriesPage() {
  const [enquiries, setEnquiries] = useState([]);
  const [error, setError] = useState('');
  const [loading, setLoading] = useState(true);
  const [savingId, setSavingId] = useState('');
  const [filter, setFilter] = useState('all');
  const [search, setSearch] = useState('');
  const [openEnquiryId, setOpenEnquiryId] = useState('');
  const refreshTick = useAdminRefreshTick();

  async function load() {
    setLoading(true);
    try {
      const result = await customersApiRequest('/api/admin/enquiries');
      setEnquiries(result.data?.enquiries || []);
      setError('');
    } catch (err) {
      setError(
        `${err.message}. Start Customers Backend at ${getCustomersApiUrl()}.`
      );
      setEnquiries([]);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    load();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [refreshTick]);

  async function saveEnquiry(enquiry, patch) {
    if (patch.status === 'found') {
      const price = patch.orderPrice;
      if (price == null || Number(price) <= 0) {
        setError('Add order price (₹) before marking enquiry as Found.');
        return;
      }
    }
    setSavingId(enquiry.id);
    setError('');
    try {
      await customersApiRequest(`/api/admin/enquiries/${enquiry.id}`, {
        method: 'PATCH',
        body: JSON.stringify(patch),
      });
      await load();
    } catch (err) {
      setError(err.message || 'Failed to update enquiry');
    } finally {
      setSavingId('');
    }
  }

  const counts = useMemo(
    () => ({
      searching: enquiries.filter((row) => row.status === 'searching').length,
      found: enquiries.filter((row) => row.status === 'found').length,
      notFound: enquiries.filter((row) => row.status === 'not_found').length,
    }),
    [enquiries]
  );

  const visibleEnquiries = useMemo(() => {
    const query = search.trim().toLowerCase();
    return enquiries.filter((row) => {
      if (filter !== 'all' && row.status !== filter) return false;
      if (!query) return true;
      return [
        row.enquiryNumber,
        row.productName,
        row.customerName,
        row.customerMobile,
        row.market,
        row.description,
      ].some((value) => String(value || '').toLowerCase().includes(query));
    });
  }, [enquiries, filter, search]);

  return (
    <AdminShell>
      <div className="enquiries-page">
        {error ? <div className="alert-inline alert-error">{error}</div> : null}

        <StaggeredEntrance index={0}>
          <div className="enquiries-notice">
            <div className="enquiries-notice-icon">E</div>
            <div>
              <strong>
                {counts.searching
                  ? `${counts.searching} enquir${
                      counts.searching === 1 ? 'y' : 'ies'
                    } still searching`
                  : 'No open enquiries need action'}
              </strong>
              <p>
                Update status and confirmed price so customers can use Request to
                order from the enquiry.
              </p>
            </div>
          </div>
        </StaggeredEntrance>

        <StaggeredEntrance index={1}>
          <div className="enquiries-summary">
            <StatCard
              label="Total"
              value={loading ? '…' : enquiries.length}
              icon="orders"
              accent="neon"
            />
            <StatCard
              label="Searching"
              value={loading ? '…' : counts.searching}
              icon="pending"
              accent="gold"
            />
            <StatCard
              label="Found"
              value={loading ? '…' : counts.found}
              icon="active"
              accent="mint"
            />
            <StatCard
              label="Not found"
              value={loading ? '…' : counts.notFound}
              icon="products"
              accent="purple"
            />
          </div>
        </StaggeredEntrance>

        <StaggeredEntrance index={2}>
          <div className="enquiries-toolbar">
            <FilterChips
              options={FILTER_OPTIONS}
              value={filter}
              onChange={setFilter}
            />
            <div className="enquiries-search-wrap">
              <input
                className="input enquiries-search"
                value={search}
                onChange={(event) => setSearch(event.target.value)}
                placeholder="Search enquiry, product or customer"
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
                  : `${visibleEnquiries.length} shown · ${enquiries.length} total`}
              </span>
            </div>
          </div>
        </StaggeredEntrance>

        <StaggeredEntrance index={3}>
          {loading ? (
            <div className="enquiries-empty">Loading enquiries…</div>
          ) : enquiries.length === 0 ? (
            <div className="enquiries-empty">No enquiries yet.</div>
          ) : visibleEnquiries.length === 0 ? (
            <div className="enquiries-empty">
              No enquiries match this filter or search.
            </div>
          ) : (
            <div className="enquiries-list">
              {visibleEnquiries.map((enquiry) => (
                <EnquiryCard
                  key={enquiry.id}
                  enquiry={enquiry}
                  saving={savingId === enquiry.id}
                  onSave={saveEnquiry}
                  open={openEnquiryId === enquiry.id}
                  onToggle={() =>
                    setOpenEnquiryId((current) =>
                      current === enquiry.id ? '' : enquiry.id
                    )
                  }
                />
              ))}
            </div>
          )}
        </StaggeredEntrance>
      </div>
    </AdminShell>
  );
}

function EnquiryCard({ enquiry, saving, onSave, open, onToggle }) {
  const [status, setStatus] = useState(enquiry.status || 'searching');
  const [responseNote, setResponseNote] = useState(enquiry.responseNote || '');
  const [orderPrice, setOrderPrice] = useState(
    enquiry.orderPrice == null ? '' : String(enquiry.orderPrice)
  );
  const [orderMatchNote, setOrderMatchNote] = useState(
    enquiry.orderMatchNote || ''
  );

  useEffect(() => {
    setStatus(enquiry.status || 'searching');
    setResponseNote(enquiry.responseNote || '');
    setOrderPrice(enquiry.orderPrice == null ? '' : String(enquiry.orderPrice));
    setOrderMatchNote(enquiry.orderMatchNote || '');
  }, [enquiry]);

  const photoSrc = resolveCustomerMediaUrl(enquiry.photoUrl);
  const needsAction = enquiry.status === 'searching';

  return (
    <article
      className={`enquiry-card is-${enquiry.status || 'searching'}${
        needsAction ? ' needs-action' : ''
      }${open ? ' is-open' : ''}`}
    >
      <div className="enquiry-card-accent" />

      <div className="enquiry-card-main">
        <div className="enquiry-card-top">
          {photoSrc ? (
            <a
              href={photoSrc}
              target="_blank"
              rel="noreferrer"
              className="enquiry-photo"
              title="Open enquiry photo"
            >
              {/* eslint-disable-next-line @next/next/no-img-element */}
              <img
                src={photoSrc}
                alt={`${enquiry.productName} enquiry`}
              />
            </a>
          ) : (
            <div className="enquiry-photo is-empty">No photo</div>
          )}

          <div className="enquiry-card-intro">
            <div className="enquiry-card-heading">
              <div>
                <span className="enquiry-card-kicker">Enquiry</span>
                <strong>{enquiry.enquiryNumber}</strong>
                <small>{formatDate(enquiry.createdAt)}</small>
              </div>
              <div className="enquiry-card-heading-actions">
                <span className={`enquiry-status is-${enquiry.status || 'searching'}`}>
                  {statusLabel(enquiry.status)}
                </span>
                <button
                  type="button"
                  className={`btn btn-compact ${open ? 'btn-ghost' : 'btn-primary'}`}
                  onClick={onToggle}
                >
                  {open ? 'Close' : 'Manage'}
                </button>
              </div>
            </div>

            <div className="enquiry-card-facts">
              <div className="is-product">
                <span>Product</span>
                <strong>{enquiry.productName || 'Unknown product'}</strong>
                <small>{enquiry.description || 'No description'}</small>
              </div>
              <div>
                <span>Customer</span>
                <strong>{enquiry.customerName || 'Customer'}</strong>
                <small>{enquiry.customerMobile || 'No mobile'}</small>
              </div>
              <div>
                <span>Market</span>
                <strong>{enquiry.market || '—'}</strong>
                <small>{formatMoney(enquiry.orderPrice)}</small>
              </div>
            </div>
          </div>
        </div>
      </div>

      {open ? <div className="enquiry-card-actions">
        <label>
          <span>Status</span>
          <select
            value={status}
            onChange={(event) => setStatus(event.target.value)}
          >
            <option value="searching">Searching</option>
            <option value="found">Found</option>
            <option value="not_found">Not found</option>
          </select>
        </label>
        <label>
          <span>Order price (₹)</span>
          <input
            className="input"
            value={orderPrice}
            onChange={(event) => setOrderPrice(event.target.value)}
            placeholder="Required for Found"
          />
        </label>
        <label>
          <span>Match note</span>
          <input
            className="input"
            value={orderMatchNote}
            onChange={(event) => setOrderMatchNote(event.target.value)}
            placeholder="Optional"
          />
        </label>
        <label className="is-full">
          <span>Response note</span>
          <textarea
            className="input"
            value={responseNote}
            onChange={(event) => setResponseNote(event.target.value)}
            rows={2}
            placeholder="Note for customer"
          />
        </label>
        <button
          type="button"
          className="btn btn-primary btn-compact enquiry-save-btn"
          disabled={saving}
          onClick={() =>
            onSave(enquiry, {
              status,
              responseNote,
              orderPrice: orderPrice === '' ? null : Number(orderPrice),
              orderMatchNote,
            })
          }
        >
          {saving ? 'Saving…' : 'Save enquiry'}
        </button>
      </div> : null}
    </article>
  );
}
