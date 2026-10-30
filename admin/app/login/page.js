'use client';

import { Suspense, useEffect, useState } from 'react';
import { useRouter, useSearchParams } from 'next/navigation';
import PremiumButton from '@/components/ui/PremiumButton';
import LoadingScreen from '@/components/ui/LoadingScreen';
import { resolveRedirectPath } from '@/lib/adminNavigation';
import { apiRequest, getToken, setAdminUser, setToken } from '@/lib/api';

function LoginForm() {
  const router = useRouter();
  const searchParams = useSearchParams();
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');

  useEffect(() => {
    if (!getToken()) return;
    router.replace(resolveRedirectPath(searchParams.get('next')));
  }, [router, searchParams]);

  async function onSubmit(event) {
    event.preventDefault();
    setLoading(true);
    setError('');

    try {
      const result = await apiRequest('/api/admin/login', {
        method: 'POST',
        body: JSON.stringify({ email, password }),
      });

      setToken(result.data.token);
      setAdminUser(result.data.admin);
      router.replace(resolveRedirectPath(searchParams.get('next')));
    } catch (err) {
      setError(err.message || 'Login failed');
    } finally {
      setLoading(false);
    }
  }

  return (
    <div className="login-split">
      <div className="login-brand-panel">
        <div className="login-brand-content">
          <img
            src="/lane_cart_logo.png"
            alt="Lane Cart"
            className="login-brand-logo"
          />
          <p className="login-brand-name">Lane Cart</p>
          <h1 className="login-brand-title">
            Operations console for local commerce
          </h1>
          <p className="login-brand-tagline">
            Manage vendors, marketplace visibility, orders, and customer
            requests from one unified admin workspace.
          </p>
          <div className="login-brand-features">
            {[
              'Vendor onboarding & approvals',
              'Marketplace & catalog control',
              'Orders, enquiries & support',
            ].map((item) => (
              <div key={item} className="login-brand-feature">
                <span className="login-brand-feature-dot" />
                {item}
              </div>
            ))}
          </div>
        </div>
      </div>

      <div className="login-form-panel">
        <div className="login-form-inner">
          <h2 className="login-form-title">Sign in</h2>
          <p className="login-form-sub">Access the Lane Cart admin panel</p>

          <form onSubmit={onSubmit} className="login-form-card">
            <div className="field">
              <label className="label-caps">Email</label>
              <input
                className="input"
                type="email"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                placeholder="admin@lanecart.in"
                required
              />
            </div>

            <div className="field">
              <label className="label-caps">Password</label>
              <input
                className="input"
                type="password"
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                required
              />
            </div>

            {error ? <div className="alert-inline alert-error">{error}</div> : null}

            <PremiumButton
              label={loading ? 'Signing in...' : 'Continue'}
              type="submit"
              block
              loading={loading}
            />
          </form>
        </div>
      </div>
    </div>
  );
}

export default function LoginPage() {
  return (
    <Suspense fallback={<LoadingScreen message="Loading sign in..." />}>
      <LoginForm />
    </Suspense>
  );
}
