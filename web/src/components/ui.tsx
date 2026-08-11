import { AlertTriangle, Inbox, TrendingDown, TrendingUp, X, type LucideIcon } from 'lucide-react';
import type { ReactNode } from 'react';
import './ui.css';

export type Tone = 'default' | 'success' | 'error' | 'warning';

export function StatCard({
  label,
  value,
  sub,
  icon: Icon,
  trend,
  tone = 'default',
}: {
  label: string;
  value: string;
  sub?: string;
  icon: LucideIcon;
  trend?: { value: string; direction: 'up' | 'down' };
  tone?: Tone;
}) {
  const toneClass = tone === 'default' ? '' : ` stat-card-value--${tone}`;
  return (
    <div className="stat-card">
      <div className="stat-card-top">
        <div className="stat-card-icon">
          <Icon size={20} strokeWidth={2} />
        </div>
        {trend && (
          <span className={`stat-card-trend stat-card-trend--${trend.direction}`}>
            {trend.direction === 'up' ? <TrendingUp size={12} strokeWidth={2.5} /> : <TrendingDown size={12} strokeWidth={2.5} />}
            {trend.value}
          </span>
        )}
      </div>
      <div className="stat-card-bottom">
        <div className="stat-card-label">{label}</div>
        <div className={`stat-card-value${toneClass}`}>{value}</div>
        {sub && <div className="stat-card-sub">{sub}</div>}
      </div>
    </div>
  );
}

export function Card({ title, action, children }: { title?: string; action?: ReactNode; children: ReactNode }) {
  return (
    <div className="card">
      {(title || action) && (
        <div className="card-header">
          {title && <h2 className="card-title">{title}</h2>}
          {action}
        </div>
      )}
      {children}
    </div>
  );
}

export function LoadingState() {
  return (
    <div className="skeleton" role="status" aria-label="Loading">
      <div className="skeleton-bar" />
      <div className="skeleton-bar" />
      <div className="skeleton-bar" />
    </div>
  );
}

export function ErrorState({ message }: { message: string }) {
  return (
    <div className="state state--error">
      <AlertTriangle size={48} strokeWidth={1.5} className="state-icon" style={{ color: 'var(--error-ink)' }} />
      <p className="state-headline">Something went wrong</p>
      <p className="state-sub">{message}</p>
    </div>
  );
}

export function EmptyState({ message, headline = 'Nothing here yet' }: { message: string; headline?: string }) {
  return (
    <div className="state state--empty">
      <Inbox size={48} strokeWidth={1.5} className="state-icon" />
      <p className="state-headline">{headline}</p>
      <p className="state-sub">{message}</p>
    </div>
  );
}

export function Badge({ children, variant = 'default' }: { children: ReactNode; variant?: 'default' | 'amber' | 'red' | 'green' }) {
  return <span className={`badge badge--${variant}`}>{children}</span>;
}

export function Modal({ title, onClose, children }: { title: string; onClose: () => void; children: ReactNode }) {
  return (
    <div className="modal-backdrop" onClick={onClose}>
      <div className="modal" role="dialog" aria-modal="true" aria-label={title} onClick={(e) => e.stopPropagation()}>
        <div className="modal-header">
          <h2 className="card-title">{title}</h2>
          <button type="button" className="btn btn-ghost" aria-label="Close" onClick={onClose} style={{ padding: 8 }}>
            <X size={16} strokeWidth={2} />
          </button>
        </div>
        {children}
      </div>
    </div>
  );
}

export function AttentionItem({
  icon: Icon,
  tone,
  label,
  value,
}: {
  icon: LucideIcon;
  tone: 'ok' | 'warn' | 'error';
  label: string;
  value: string;
}) {
  return (
    <div className="attention-item">
      <div className="attention-label">
        <span className={`attention-icon attention-icon--${tone}`}>
          <Icon size={16} strokeWidth={2} />
        </span>
        {label}
      </div>
      <strong>{value}</strong>
    </div>
  );
}
