'use client';

import { useEffect, useState } from 'react';
import AdminShell from '@/components/AdminShell';
import PremiumButton from '@/components/ui/PremiumButton';
import SectionCard from '@/components/ui/SectionCard';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import { apiRequest } from '@/lib/api';

export default function MarketLocationsPage() {
  const [markets, setMarkets] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [success, setSuccess] = useState('');

  // Modal / Form state
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingMarket, setEditingMarket] = useState(null);
  const [name, setName] = useState('');
  const [city, setCity] = useState('Lucknow');
  const [sortOrder, setSortOrder] = useState('0');
  const [submitting, setSubmitting] = useState(false);
  const [deletingId, setDeletingId] = useState(null);

  async function loadMarkets() {
    setLoading(true);
    setError('');
    try {
      const result = await apiRequest('/api/admin/markets');
      setMarkets(result.data?.markets || []);
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadMarkets();
  }, []);

  function openCreateModal() {
    setEditingMarket(null);
    setName('');
    setCity('Lucknow');
    setSortOrder(String(markets.length + 1));
    setError('');
    setIsModalOpen(true);
  }

  function openEditModal(market) {
    setEditingMarket(market);
    setName(market.name || '');
    setCity(market.city || 'Lucknow');
    setSortOrder(String(market.sortOrder || 0));
    setError('');
    setIsModalOpen(true);
  }

  async function handleSubmit(e) {
    e.preventDefault();
    if (!name.trim()) return;

    setSubmitting(true);
    setError('');
    setSuccess('');

    try {
      if (editingMarket) {
        const id = editingMarket._id || editingMarket.id;
        await apiRequest(`/api/admin/markets/${id}`, {
          method: 'PATCH',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            name: name.trim(),
            city: city.trim() || 'Lucknow',
            sortOrder: Number(sortOrder) || 0,
          }),
        });
        setSuccess(`Market location "${name.trim()}" updated successfully.`);
      } else {
        await apiRequest('/api/admin/markets', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            name: name.trim(),
            city: city.trim() || 'Lucknow',
            sortOrder: Number(sortOrder) || 0,
          }),
        });
        setSuccess(`Market location "${name.trim()}" created successfully.`);
      }

      setIsModalOpen(false);
      await loadMarkets();
    } catch (err) {
      setError(err.message);
    } finally {
      setSubmitting(false);
    }
  }

  async function handleDelete(market) {
    const id = market._id || market.id;
    const ok = window.confirm(
      `Delete market location "${market.name}"?\n\nThis will remove it from market dropdown options across apps.`
    );
    if (!ok) return;

    setDeletingId(id);
    setError('');
    setSuccess('');

    try {
      await apiRequest(`/api/admin/markets/${id}`, {
        method: 'DELETE',
      });
      setSuccess(`Market location "${market.name}" deleted.`);
      await loadMarkets();
    } catch (err) {
      setError(err.message);
    } finally {
      setDeletingId(null);
    }
  }

  return (
    <AdminShell>
      <div className="markets-page">
        <StaggeredEntrance index={0}>
          <div
            style={{
              display: 'flex',
              justifyContent: 'space-between',
              alignItems: 'center',
              marginBottom: 16,
              flexWrap: 'wrap',
              gap: 12,
            }}
          >
            <div>
              <h1 style={{ fontSize: 24, fontWeight: 700, margin: 0 }}>
                Market Locations
              </h1>
              <p className="muted" style={{ margin: '4px 0 0', fontSize: 13 }}>
                Manage market locations synced across Vendor App, Customer App, and Admin Panel.
              </p>
            </div>
            <PremiumButton
              label="+ Add Market Location"
              onClick={openCreateModal}
              compact
            />
          </div>
        </StaggeredEntrance>

        {success ? (
          <div className="banner banner-success" style={{ marginBottom: 16 }}>
            {success}
          </div>
        ) : null}

        {error ? (
          <div className="alert-inline alert-error" style={{ marginBottom: 16 }}>
            {error}
          </div>
        ) : null}

        <StaggeredEntrance index={1}>
          <SectionCard
            title="Active Market Locations"
            subtitle={`${markets.length} total market locations registered`}
            noPadding
          >
            <div className="table-wrap">
              {loading ? (
                <div className="loading-inline">Loading market locations...</div>
              ) : markets.length === 0 ? (
                <div className="empty-state">
                  <p>No market locations found. Click "+ Add Market Location" to create one.</p>
                </div>
              ) : (
                <table className="table">
                  <thead>
                    <tr>
                      <th>Order</th>
                      <th>Market Location</th>
                      <th>City</th>
                      <th>Status</th>
                      <th>Actions</th>
                    </tr>
                  </thead>
                  <tbody>
                    {markets.map((m, idx) => {
                      const id = m._id || m.id;
                      return (
                        <tr key={id || idx}>
                          <td style={{ fontWeight: 700, width: 80 }}>
                            {m.sortOrder ?? idx + 1}
                          </td>
                          <td>
                            <div style={{ fontWeight: 600, fontSize: 15 }}>
                              {m.name}
                            </div>
                          </td>
                          <td>
                            <span style={{ fontSize: 14, color: '#64748b' }}>
                              {m.city || 'Lucknow'}
                            </span>
                          </td>
                          <td>
                            <span
                              className={
                                m.isActive !== false
                                  ? 'badge badge-approved'
                                  : 'badge badge-rejected'
                              }
                            >
                              {m.isActive !== false ? 'Active' : 'Disabled'}
                            </span>
                          </td>
                          <td>
                            <div style={{ display: 'flex', gap: 8 }}>
                              <PremiumButton
                                label="Edit"
                                variant="ghost"
                                showArrow={false}
                                onClick={() => openEditModal(m)}
                                compact
                              />
                              <PremiumButton
                                label={deletingId === id ? 'Deleting...' : 'Delete'}
                                variant="danger"
                                showArrow={false}
                                onClick={() => handleDelete(m)}
                                disabled={deletingId === id}
                                compact
                              />
                            </div>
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

        {isModalOpen ? (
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
                maxWidth: 460,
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
                <h3 style={{ margin: 0, fontSize: 18, fontWeight: 700 }}>
                  {editingMarket ? 'Edit Market Location' : 'Add New Market Location'}
                </h3>
                <p className="muted" style={{ margin: '4px 0 0', fontSize: 13 }}>
                  This location will sync to Vendor App, Customer App, and Admin Panel.
                </p>
              </div>

              <form onSubmit={handleSubmit} style={{ display: 'grid', gap: 14 }}>
                <div>
                  <label
                    style={{
                      display: 'block',
                      fontSize: 13,
                      fontWeight: 600,
                      marginBottom: 6,
                    }}
                  >
                    Market Location Name *
                  </label>
                  <input
                    className="input"
                    type="text"
                    placeholder="e.g. Aminabad, Hazratganj"
                    value={name}
                    onChange={(e) => setName(e.target.value)}
                    required
                    style={{ width: '100%' }}
                    autoFocus
                  />
                </div>

                <div>
                  <label
                    style={{
                      display: 'block',
                      fontSize: 13,
                      fontWeight: 600,
                      marginBottom: 6,
                    }}
                  >
                    City
                  </label>
                  <input
                    className="input"
                    type="text"
                    placeholder="e.g. Lucknow"
                    value={city}
                    onChange={(e) => setCity(e.target.value)}
                    style={{ width: '100%' }}
                  />
                </div>

                <div>
                  <label
                    style={{
                      display: 'block',
                      fontSize: 13,
                      fontWeight: 600,
                      marginBottom: 6,
                    }}
                  >
                    Display Sort Order
                  </label>
                  <input
                    className="input"
                    type="number"
                    placeholder="e.g. 1, 2, 3"
                    value={sortOrder}
                    onChange={(e) => setSortOrder(e.target.value)}
                    style={{ width: '100%' }}
                  />
                </div>

                <div
                  style={{
                    display: 'flex',
                    gap: 10,
                    justifyContent: 'flex-end',
                    marginTop: 8,
                  }}
                >
                  <PremiumButton
                    label="Cancel"
                    variant="ghost"
                    showArrow={false}
                    type="button"
                    onClick={() => setIsModalOpen(false)}
                    disabled={submitting}
                    compact
                  />
                  <PremiumButton
                    label={submitting ? 'Saving...' : 'Save Market'}
                    type="submit"
                    disabled={submitting}
                    loading={submitting}
                    compact
                  />
                </div>
              </form>
            </div>
          </div>
        ) : null}
      </div>
    </AdminShell>
  );
}
