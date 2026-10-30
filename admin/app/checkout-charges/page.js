'use client';

import { useEffect, useState } from 'react';
import AdminShell from '@/components/AdminShell';
import PageHeader from '@/components/ui/PageHeader';
import PremiumButton from '@/components/ui/PremiumButton';
import StatCard from '@/components/ui/StatCard';
import StaggeredEntrance from '@/components/ui/StaggeredEntrance';
import {
  customersApiRequest,
  getCustomersApiUrl,
} from '@/lib/api';
import { useAdminRefreshTick } from '@/lib/adminAutoRefresh';

const emptyForm = {
  label: '',
  scope: 'universal',
  categoryName: '',
  amountInr: '',
  applyPer: 'order',
  isActive: true,
  sortOrder: 0,
};

export default function CheckoutChargesPage() {
  const [rules, setRules] = useState([]);
  const [categories, setCategories] = useState([]);
  const [form, setForm] = useState(emptyForm);
  const [editingId, setEditingId] = useState('');
  const [error, setError] = useState('');
  const [message, setMessage] = useState('');
  const refreshTick = useAdminRefreshTick();
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);

  async function load() {
    setLoading(true);
    try {
      const result = await customersApiRequest('/api/admin/checkout-charges');
      setRules(result.data?.rules || []);
      setCategories(result.data?.categories || []);
      setError('');
    } catch (err) {
      setError(
        `${err.message}. Start Customers Backend at ${getCustomersApiUrl()}.`
      );
      setRules([]);
      setCategories([]);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    load();
  }, [refreshTick]);

  function resetForm() {
    setForm(emptyForm);
    setEditingId('');
    setMessage('');
  }

  function startEdit(rule) {
    setEditingId(rule.id);
    setForm({
      label: rule.label || '',
      scope: rule.scope || 'universal',
      categoryName: rule.categoryName || '',
      amountInr: String(rule.amountInr ?? ''),
      applyPer: rule.applyPer || 'order',
      isActive: rule.isActive !== false,
      sortOrder: rule.sortOrder || 0,
    });
    setMessage('');
  }

  async function saveRule(event) {
    event.preventDefault();
    setSaving(true);
    setMessage('');
    setError('');
    try {
      const payload = {
        label: form.label.trim(),
        scope: form.scope,
        categoryName: form.scope === 'category' ? form.categoryName.trim() : '',
        amountInr: Number(form.amountInr),
        applyPer: form.applyPer,
        isActive: form.isActive,
        sortOrder: Number(form.sortOrder) || 0,
      };

      if (editingId) {
        await customersApiRequest(`/api/admin/checkout-charges/${editingId}`, {
          method: 'PATCH',
          body: JSON.stringify(payload),
        });
        setMessage('Charge updated.');
      } else {
        await customersApiRequest('/api/admin/checkout-charges', {
          method: 'POST',
          body: JSON.stringify(payload),
        });
        setMessage('Charge added.');
      }

      resetForm();
      await load();
    } catch (err) {
      setError(err.message || 'Could not save charge');
    } finally {
      setSaving(false);
    }
  }

  async function removeRule(id) {
    if (!window.confirm('Delete this checkout charge?')) return;
    setSaving(true);
    setError('');
    try {
      await customersApiRequest(`/api/admin/checkout-charges/${id}`, {
        method: 'DELETE',
      });
      if (editingId === id) resetForm();
      await load();
      setMessage('Charge deleted.');
    } catch (err) {
      setError(err.message || 'Could not delete charge');
    } finally {
      setSaving(false);
    }
  }

  async function toggleActive(rule) {
    setSaving(true);
    setError('');
    try {
      await customersApiRequest(`/api/admin/checkout-charges/${rule.id}`, {
        method: 'PATCH',
        body: JSON.stringify({ isActive: !rule.isActive }),
      });
      await load();
    } catch (err) {
      setError(err.message || 'Could not update charge');
    } finally {
      setSaving(false);
    }
  }

  const activeCount = rules.filter((row) => row.isActive).length;
  const universalCount = rules.filter((row) => row.scope === 'universal').length;
  const categoryCount = rules.filter((row) => row.scope === 'category').length;

  return (
    <AdminShell>
      <PageHeader
        eyebrow="Customer app"
        title="Checkout charges"
        subtitle="Add universal or category-wise extra charges applied at checkout. Platform fee is ₹0 until you add rules here."
      />

      {error ? <div className="alert-inline alert-error">{error}</div> : null}
      {message ? <div className="alert-inline alert-success">{message}</div> : null}

      <StaggeredEntrance index={0}>
        <div
          style={{
            display: 'grid',
            gridTemplateColumns: 'repeat(auto-fit, minmax(160px, 1fr))',
            gap: 16,
            marginBottom: 28,
          }}
        >
          <StatCard
            label="Total rules"
            value={loading ? '…' : rules.length}
            icon="orders"
            accent="neon"
          />
          <StatCard
            label="Active"
            value={loading ? '…' : activeCount}
            icon="active"
            accent="mint"
          />
          <StatCard
            label="Universal"
            value={loading ? '…' : universalCount}
            icon="pending"
            accent="gold"
          />
          <StatCard
            label="Category-wise"
            value={loading ? '…' : categoryCount}
            icon="products"
            accent="purple"
          />
        </div>
      </StaggeredEntrance>

      <StaggeredEntrance index={1}>
        <div
          style={{
            display: 'grid',
            gridTemplateColumns: 'minmax(280px, 380px) 1fr',
            gap: 20,
            alignItems: 'start',
          }}
        >
          <form
            onSubmit={saveRule}
            style={{
              border: '1px solid rgba(255,255,255,0.08)',
              borderRadius: 14,
              padding: 18,
              background: 'rgba(255,255,255,0.03)',
            }}
          >
            <div style={{ fontWeight: 700, marginBottom: 14 }}>
              {editingId ? 'Edit charge' : 'Add charge'}
            </div>

            <label style={labelStyle}>Label</label>
            <input
              style={inputStyle}
              value={form.label}
              onChange={(e) => setForm({ ...form, label: e.target.value })}
              placeholder="e.g. Platform fee, Fragile handling"
              required
            />

            <label style={labelStyle}>Applies to</label>
            <select
              style={inputStyle}
              value={form.scope}
              onChange={(e) =>
                setForm({
                  ...form,
                  scope: e.target.value,
                  categoryName:
                    e.target.value === 'category' ? form.categoryName : '',
                })
              }
            >
              <option value="universal">Universal (all orders)</option>
              <option value="category">Category-wise</option>
            </select>

            {form.scope === 'category' ? (
              <>
                <label style={labelStyle}>Product category</label>
                <select
                  style={inputStyle}
                  value={form.categoryName}
                  onChange={(e) =>
                    setForm({ ...form, categoryName: e.target.value })
                  }
                  required
                >
                  <option value="">Select category</option>
                  {categories.map((name) => (
                    <option key={name} value={name}>
                      {name}
                    </option>
                  ))}
                </select>
                {!categories.length ? (
                  <p style={{ fontSize: 12, opacity: 0.65, marginTop: 6 }}>
                    No categories yet — add products in vendor catalog first.
                  </p>
                ) : null}
              </>
            ) : null}

            <label style={labelStyle}>Amount (₹)</label>
            <input
              style={inputStyle}
              type="number"
              min="1"
              step="1"
              value={form.amountInr}
              onChange={(e) => setForm({ ...form, amountInr: e.target.value })}
              required
            />

            <label style={labelStyle}>Apply</label>
            <select
              style={inputStyle}
              value={form.applyPer}
              onChange={(e) => setForm({ ...form, applyPer: e.target.value })}
            >
              <option value="order">Once per order</option>
              <option value="line">Per matching item (× quantity)</option>
            </select>

            <label style={labelStyle}>Sort order</label>
            <input
              style={inputStyle}
              type="number"
              step="1"
              value={form.sortOrder}
              onChange={(e) =>
                setForm({ ...form, sortOrder: Number(e.target.value) || 0 })
              }
            />

            <label style={{ ...labelStyle, display: 'flex', alignItems: 'center', gap: 8 }}>
              <input
                type="checkbox"
                checked={form.isActive}
                onChange={(e) =>
                  setForm({ ...form, isActive: e.target.checked })
                }
              />
              Active
            </label>

            <div style={{ display: 'flex', gap: 10, marginTop: 16 }}>
              <PremiumButton
                label={saving ? 'Saving…' : editingId ? 'Update' : 'Add charge'}
                showArrow={false}
                disabled={saving}
                loading={saving}
                type="submit"
              />
              {editingId ? (
                <PremiumButton
                  label="Cancel"
                  variant="ghost"
                  showArrow={false}
                  onClick={resetForm}
                />
              ) : null}
            </div>
          </form>

          <div className="table-card">
            <table className="data-table">
              <thead>
                <tr>
                  <th>Label</th>
                  <th>Scope</th>
                  <th>Amount</th>
                  <th>Apply</th>
                  <th>Status</th>
                  <th />
                </tr>
              </thead>
              <tbody>
                {loading ? (
                  <tr>
                    <td colSpan={6}>Loading charges…</td>
                  </tr>
                ) : rules.length === 0 ? (
                  <tr>
                    <td colSpan={6}>
                      No checkout charges yet. Customer orders have ₹0 extra
                      fees until you add a rule.
                    </td>
                  </tr>
                ) : (
                  rules.map((rule) => (
                    <tr key={rule.id}>
                      <td>
                        <div style={{ fontWeight: 600 }}>{rule.label}</div>
                        {rule.sortOrder ? (
                          <div style={{ fontSize: 11, opacity: 0.55 }}>
                            Sort {rule.sortOrder}
                          </div>
                        ) : null}
                      </td>
                      <td>
                        {rule.scope === 'category'
                          ? `Category · ${rule.categoryName}`
                          : 'Universal'}
                      </td>
                      <td>₹{rule.amountInr}</td>
                      <td>
                        {rule.applyPer === 'line'
                          ? 'Per item × qty'
                          : 'Once / order'}
                      </td>
                      <td>
                        <button
                          type="button"
                          className={`badge ${
                            rule.isActive ? 'badge-active' : 'badge-rejected'
                          }`}
                          style={{ border: 'none', cursor: 'pointer' }}
                          onClick={() => toggleActive(rule)}
                          disabled={saving}
                        >
                          {rule.isActive ? 'Active' : 'Off'}
                        </button>
                      </td>
                      <td>
                        <div style={{ display: 'flex', gap: 8 }}>
                          <button
                            type="button"
                            className="text-link"
                            onClick={() => startEdit(rule)}
                          >
                            Edit
                          </button>
                          <button
                            type="button"
                            className="text-link"
                            onClick={() => removeRule(rule.id)}
                            disabled={saving}
                          >
                            Delete
                          </button>
                        </div>
                      </td>
                    </tr>
                  ))
                )}
              </tbody>
            </table>
          </div>
        </div>
      </StaggeredEntrance>
    </AdminShell>
  );
}

const labelStyle = {
  display: 'block',
  fontSize: 12,
  opacity: 0.75,
  marginBottom: 6,
  marginTop: 12,
};

const inputStyle = {
  width: '100%',
  background: '#1a1a22',
  color: '#fff',
  border: '1px solid rgba(255,255,255,0.12)',
  borderRadius: 8,
  padding: '10px 12px',
};
