import { Bell, Menu, Search } from 'lucide-react';
import { useAuth } from '../context/AuthContext';
import { useMobileNav } from '../context/MobileNavContext';

function initials(name?: string): string {
  if (!name) return '?';
  const parts = name.trim().split(/\s+/);
  return parts
    .slice(0, 2)
    .map((p) => p[0]?.toUpperCase())
    .join('');
}

interface PageHeaderProps {
  title: string;
  search?: { value: string; onChange: (value: string) => void; placeholder?: string };
}

export default function PageHeader({ title, search }: PageHeaderProps) {
  const { user } = useAuth();
  const { toggle } = useMobileNav();

  return (
    <header className="topbar">
      <div className="topbar-left">
        <button type="button" className="mobile-menu-btn" aria-label="Open menu" onClick={toggle}>
          <Menu size={20} strokeWidth={2} />
        </button>
        <h1 className="topbar-title">{title}</h1>
      </div>
      <div className="topbar-right">
        {search && (
          <label className="topbar-search">
            <Search size={16} strokeWidth={2} />
            <input
              type="search"
              value={search.value}
              onChange={(e) => search.onChange(e.target.value)}
              placeholder={search.placeholder ?? 'Search…'}
              aria-label={search.placeholder ?? 'Search'}
            />
          </label>
        )}
        <button type="button" className="topbar-icon-btn" aria-label="Notifications">
          <Bell size={16} strokeWidth={2} />
        </button>
        <div className="topbar-avatar" aria-hidden="true">
          {initials(user?.name)}
        </div>
      </div>
    </header>
  );
}
