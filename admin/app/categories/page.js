'use client';

import { useEffect, useState } from 'react';
import AdminShell from '@/components/AdminShell';
import PremiumButton from '@/components/ui/PremiumButton';
import SectionCard from '@/components/ui/SectionCard';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import { apiRequest } from '@/lib/api';

export default function ShopCategoriesPage() {
  const [categories, setCategories] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [success, setSuccess] = useState('');

  // Modal / Form state
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingCategory, setEditingCategory] = useState(null);
  const [name, setName] = useState('');
  const [icon, setIcon] = useState('category');
  const [sortOrder, setSortOrder] = useState('0');
  const [submitting, setSubmitting] = useState(false);
  const [deletingId, setDeletingId] = useState(null);

  async function loadCategories() {
    setLoading(true);
    setError('');
    try {
      const result = await apiRequest('/api/admin/categories');
      setCategories(result.data?.categories || []);
    } catch (err) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadCategories();
  }, []);

  function openCreateModal() {
    setEditingCategory(null);
    setName('');
    setIcon('category');
    setSortOrder(String(categories.length + 1));
    setError('');
    setIsModalOpen(true);
  }

  function openEditModal(category) {
    setEditingCategory(category);
    setName(category.name || '');
    setIcon(category.icon || 'category');
    setSortOrder(String(category.sortOrder || 0));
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
      if (editingCategory) {
        const id = editingCategory._id || editingCategory.id;
        await apiRequest(`/api/admin/categories/${id}`, {
          method: 'PATCH',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            name: name.trim(),
            icon: icon.trim(),
            sortOrder: Number(sortOrder) || 0,
          }),
        });
        setSuccess(`Category "${name.trim()}" updated successfully.`);
      } else {
        await apiRequest('/api/admin/categories', {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          body: JSON.stringify({
            name: name.trim(),
            icon: icon.trim(),
            sortOrder: Number(sortOrder) || 0,
          }),
        });
        setSuccess(`Category "${name.trim()}" created successfully.`);
      }

      setIsModalOpen(false);
      await loadCategories();
    } catch (err) {
      setError(err.message);
    } finally {
      setSubmitting(false);
    }
  }

  async function handleDelete(category) {
    const id = category._id || category.id;
    const ok = window.confirm(
      `Delete category "${category.name}"?\n\nThis will remove it from category dropdown options across apps.`
    );
    if (!ok) return;

    setDeletingId(id);
    setError('');
    setSuccess('');

    try {
      await apiRequest(`/api/admin/categories/${id}`, {
        method: 'DELETE',
      });
      setSuccess(`Category "${category.name}" deleted.`);
      await loadCategories();
    } catch (err) {
      setError(err.message);
    } finally {
      setDeletingId(null);
    }
  }

  return (
    <AdminShell>
      <div className="categories-page">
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
                Shop Categories
              </h1>
              <p className="muted" style={{ margin: '4px 0 0', fontSize: 13 }}>
                Manage shop categories synced across Vendor App, Customer App, and Admin Panel.
              </p>
            </div>
            <PremiumButton
              label="+ Add Shop Category"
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
            title="Active Categories"
            subtitle={`${categories.length} total categories registered`}
            noPadding
          >
            <div className="table-wrap">
              {loading ? (
                <div className="loading-inline">Loading categories...</div>
              ) : categories.length === 0 ? (
                <div className="empty-state">
                  <p>No categories found. Click "+ Add Shop Category" to create one.</p>
                </div>
              ) : (
                <table className="table">
                  <thead>
                    <tr>
                      <th>Order</th>
                      <th>Category Name</th>
                      <th>Icon Code</th>
                      <th>Status</th>
                      <th>Actions</th>
                    </tr>
                  </thead>
                  <tbody>
                    {categories.map((cat, idx) => {
                      const id = cat._id || cat.id;
                      return (
                        <tr key={id || idx}>
                          <td style={{ fontWeight: 700, width: 80 }}>
                            {cat.sortOrder ?? idx + 1}
                          </td>
                          <td>
                            <div style={{ fontWeight: 600, fontSize: 15 }}>
                              {cat.name}
                            </div>
                          </td>
                          <td>
                            <code>{cat.icon || 'category'}</code>
                          </td>
                          <td>
                            <span
                              className={
                                cat.isActive !== false
                                  ? 'badge badge-approved'
                                  : 'badge badge-rejected'
                              }
                            >
                              {cat.isActive !== false ? 'Active' : 'Disabled'}
                            </span>
                          </td>
                          <td>
                            <div style={{ display: 'flex', gap: 8 }}>
                              <PremiumButton
                                label="Edit"
                                variant="ghost"
                                showArrow={false}
                                onClick={() => openEditModal(cat)}
                                compact
                              />
                              <PremiumButton
                                label={deletingId === id ? 'Deleting...' : 'Delete'}
                                variant="danger"
                                showArrow={false}
                                onClick={() => handleDelete(cat)}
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
                  {editingCategory ? 'Edit Shop Category' : 'Add New Shop Category'}
                </h3>
                <p className="muted" style={{ margin: '4px 0 0', fontSize: 13 }}>
                  This category will sync to Vendor App and Customer App.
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
                    Category Name *
                  </label>
                  <input
                    className="input"
                    type="text"
                    placeholder="e.g. Footwear & Shoes"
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
                    label={submitting ? 'Saving...' : 'Save Category'}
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
