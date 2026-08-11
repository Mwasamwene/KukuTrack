import { BarChart3, Bird, KeyRound, LayoutDashboard, LogOut, Package, Sparkles, Users, Wallet, Warehouse, X } from 'lucide-react';
import { useEffect, useState, type FormEvent } from 'react';
import { NavLink, Outlet, useLocation } from 'react-router-dom';
import { api, ApiError } from '../api/client';
import { useAuth } from '../context/AuthContext';
import { MobileNavContext } from '../context/MobileNavContext';
import { Modal } from './ui';
import './layout.css';

const NAV_ITEMS = [
  { to: '/', label: 'Dashboard', Icon: LayoutDashboard, end: true },
  { to: '/assistant', label: 'Assistant', Icon: Sparkles },
  { to: '/flocks', label: 'Flocks', Icon: Bird },
  { to: '/sales', label: 'Sales', Icon: Wallet },
  { to: '/inventory', label: 'Inventory', Icon: Package },
  { to: '/reports', label: 'Reports', Icon: BarChart3 },
  { to: '/farms', label: 'Farms', Icon: Warehouse },
  { to: '/team', label: 'Team', Icon: Users },
];

function initials(name?: string): string {
  if (!name) return '?';
  const parts = name.trim().split(/\s+/);
  return parts
    .slice(0, 2)
    .map((p) => p[0]?.toUpperCase())
    .join('');
}

const EMPTY_PASSWORD_FORM = { currentPassword: '', newPassword: '', confirmPassword: '' };

function ChangePasswordModal({ onClose }: { onClose: () => void }) {
  const [form, setForm] = useState(EMPTY_PASSWORD_FORM);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState(false);
  const [submitting, setSubmitting] = useState(false);

  async function handleSubmit(e: FormEvent) {
    e.preventDefault();
    setError(null);
    if (form.newPassword !== form.confirmPassword) {
      setError('New passwords do not match');
      return;
    }
    if (form.newPassword.length < 6) {
      setError('New password must be at least 6 characters');
      return;
    }
    setSubmitting(true);
    try {
      await api.post('/auth/change-password', {
        currentPassword: form.currentPassword,
        newPassword: form.newPassword,
      });
      setSuccess(true);
    } catch (err) {
      setError(err instanceof ApiError ? err.message : 'Could not change password');
    } finally {
      setSubmitting(false);
    }
  }

  return (
    <Modal title="Change Password" onClose={onClose}>
      {success ? (
        <p style={{ fontSize: 14 }}>Password changed successfully.</p>
      ) : (
        <form onSubmit={handleSubmit} style={{ display: 'flex', flexDirection: 'column', gap: 16 }}>
          <div className="filter-field">
            <label htmlFor="current-password">Current password</label>
            <input
              id="current-password"
              type="password"
              required
              value={form.currentPassword}
              onChange={(e) => setForm({ ...form, currentPassword: e.target.value })}
            />
          </div>
          <div className="filter-field">
            <label htmlFor="new-password">New password</label>
            <input
              id="new-password"
              type="password"
              required
              value={form.newPassword}
              onChange={(e) => setForm({ ...form, newPassword: e.target.value })}
            />
          </div>
          <div className="filter-field">
            <label htmlFor="confirm-password">Confirm new password</label>
            <input
              id="confirm-password"
              type="password"
              required
              value={form.confirmPassword}
              onChange={(e) => setForm({ ...form, confirmPassword: e.target.value })}
            />
          </div>
          {error && <p style={{ fontSize: 12, color: 'var(--error-ink)', margin: 0 }}>{error}</p>}
          <button type="submit" className="btn btn-primary" disabled={submitting}>
            {submitting ? 'Changing…' : 'Change password'}
          </button>
        </form>
      )}
    </Modal>
  );
}

export default function Layout() {
  const { user, logout } = useAuth();
  const [showPasswordModal, setShowPasswordModal] = useState(false);
  const [mobileNavOpen, setMobileNavOpen] = useState(false);
  const location = useLocation();

  useEffect(() => {
    setMobileNavOpen(false);
  }, [location.pathname]);

  return (
    <div className="layout">
      <a href="#main" className="skip-link">
        Skip to content
      </a>
      {mobileNavOpen && <div className="sidebar-backdrop" onClick={() => setMobileNavOpen(false)} />}
      <aside className={`sidebar${mobileNavOpen ? ' sidebar-open' : ''}`}>
        <div className="sidebar-brand">
          <div className="sidebar-logo-tile" aria-hidden="true">
            <Bird size={18} strokeWidth={2} />
          </div>
          <div className="sidebar-brand-text">
            <span className="sidebar-brand-name">KukuTrack</span>
            <span className="sidebar-brand-sub">Farm OS</span>
          </div>
          <button
            type="button"
            className="sidebar-close-btn"
            aria-label="Close menu"
            onClick={() => setMobileNavOpen(false)}
          >
            <X size={18} strokeWidth={2} />
          </button>
        </div>
        <nav className="sidebar-nav" aria-label="Primary">
          {NAV_ITEMS.map(({ to, label, Icon, end }) => (
            <NavLink key={to} to={to} end={end} className={({ isActive }) => `sidebar-link${isActive ? ' active' : ''}`}>
              <span className="sidebar-link-icon">
                <Icon size={16} strokeWidth={2} />
              </span>
              {label}
            </NavLink>
          ))}
        </nav>
        <div className="sidebar-footer">
          <div className="sidebar-user">
            <div className="sidebar-avatar" aria-hidden="true">
              {initials(user?.name)}
            </div>
            <div className="sidebar-user-info">
              <div className="sidebar-user-name">{user?.name}</div>
              <div className="sidebar-user-email">{user?.email}</div>
            </div>
          </div>
          <button className="sidebar-logout" onClick={() => setShowPasswordModal(true)}>
            <KeyRound size={16} strokeWidth={2} />
            Change password
          </button>
          <button className="sidebar-logout" onClick={logout}>
            <LogOut size={16} strokeWidth={2} />
            Sign out
          </button>
        </div>
      </aside>
      <MobileNavContext.Provider value={{ toggle: () => setMobileNavOpen((v) => !v) }}>
        <main className="main" id="main" tabIndex={-1}>
          <Outlet />
        </main>
      </MobileNavContext.Provider>
      {showPasswordModal && <ChangePasswordModal onClose={() => setShowPasswordModal(false)} />}
    </div>
  );
}
