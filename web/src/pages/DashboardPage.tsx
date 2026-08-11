import { useEffect, useMemo, useRef, useState } from 'react';
import { Link } from 'react-router-dom';
import { AlertTriangle, Bell, Bird, Check, Egg, Fuel, HeartPulse, ListChecks, Package, Scale, Syringe, Wallet, X } from 'lucide-react';
import { api } from '../api/client';
import type { Alert, DashboardStats, Sale, StockActivity } from '../api/types';
import { useAuth } from '../context/AuthContext';
import { useApiData } from '../hooks/useApiData';
import { useFilterOptions } from '../hooks/useFilterOptions';
import { AttentionItem, Badge, Card, EmptyState, ErrorState, LoadingState, StatCard } from '../components/ui';
import PageHeader from '../components/PageHeader';
import FilterBar, { EMPTY_FILTERS, filtersToQuery, type Filters } from '../components/FilterBar';

const numberFmt = new Intl.NumberFormat('en-US');
const currencyFmt = new Intl.NumberFormat('en-US', { style: 'currency', currency: 'TZS', maximumFractionDigits: 0 });
const dateFmt = new Intl.DateTimeFormat('en-US', { day: '2-digit', month: 'short', year: 'numeric' });

function saleEventLabel(product: string): string {
  if (product === 'eggs') return 'Egg Sale';
  if (product === 'live_chicken') return 'Live Chicken Sale';
  return `${product.charAt(0).toUpperCase()}${product.slice(1).replace(/_/g, ' ')} Sale`;
}

interface ActivityRow {
  key: string;
  date: string;
  event: string;
  details: string;
  amount: number;
  positive: boolean;
  status: string;
  statusVariant: 'green' | 'amber' | 'default';
}

function buildActivityFeed(sales: Sale[], activities: StockActivity[]): ActivityRow[] {
  const saleRows: ActivityRow[] = sales.map((s) => ({
    key: `sale-${s.id}`,
    date: s.date,
    event: saleEventLabel(s.product),
    details: `${numberFmt.format(s.quantity)}${s.unit ? ` ${s.unit}` : ''} to ${s.buyer ?? 'walk-in'}`,
    amount: s.totalAmount,
    positive: true,
    status: s.isCredit ? (s.isPaid ? 'Paid' : 'Credit') : 'Paid',
    statusVariant: s.isCredit && !s.isPaid ? 'amber' : 'green',
  }));
  const stockRows: ActivityRow[] = activities
    .filter((a) => a.action === 'added')
    .map((a) => ({
      key: `stock-${a.id}`,
      date: a.date,
      event: 'Inventory Restock',
      details: `${numberFmt.format(a.quantity)}${a.item?.unit ?? ''} ${a.item?.name ?? ''}`.trim(),
      amount: a.totalCost ?? 0,
      positive: false,
      status: 'Expense',
      statusVariant: 'default',
    }));
  return [...saleRows, ...stockRows].sort((a, b) => new Date(b.date).getTime() - new Date(a.date).getTime());
}

function alertIcon(ruleType: string) {
  if (ruleType === 'overdue_vaccine') return Syringe;
  if (ruleType === 'low_stock') return Package;
  if (ruleType === 'credit_due') return Wallet;
  if (ruleType === 'mortality_anomaly') return HeartPulse;
  if (ruleType === 'feed_depletion') return Fuel;
  if (ruleType === 'weight_deviation') return Scale;
  return Bell;
}

export default function DashboardPage() {
  const { farms, flocks } = useFilterOptions();
  const [filters, setFilters] = useState<Filters>(EMPTY_FILTERS);
  const [search, setSearch] = useState('');
  const query = filtersToQuery(filters);

  const { data, loading, error } = useApiData(() => api.get<DashboardStats>(`/dashboard${query}`), [query]);
  const { data: salesData } = useApiData(() => api.get<{ sales: Sale[] }>(`/sales${query}`), [query]);
  const { data: activityData } = useApiData(() => api.get<{ activities: StockActivity[] }>('/inventory/activity'), []);
  const { data: alertsData } = useApiData(() => api.get<{ alerts: Alert[] }>('/alerts'), []);
  const [hiddenAlertIds, setHiddenAlertIds] = useState<Set<number>>(new Set());
  const visibleAlerts = (alertsData?.alerts ?? []).filter((a) => !hiddenAlertIds.has(a.id));

  function hideAlert(id: number) {
    setHiddenAlertIds((prev) => new Set(prev).add(id));
  }
  function dismissAlert(id: number) {
    hideAlert(id);
    api.patch(`/alerts/${id}/dismiss`).catch(() => {});
  }
  function readAlert(id: number) {
    hideAlert(id);
    api.patch(`/alerts/${id}/read`).catch(() => {});
  }

  const activityFeed = useMemo(
    () => buildActivityFeed(salesData?.sales ?? [], activityData?.activities ?? []),
    [salesData, activityData]
  );
  const visibleActivity = useMemo(() => {
    const q = search.trim().toLowerCase();
    const rows = q
      ? activityFeed.filter((r) => `${r.event} ${r.details}`.toLowerCase().includes(q))
      : activityFeed;
    return rows.slice(0, 6);
  }, [activityFeed, search]);

  const { user } = useAuth();
  const firstName = user?.name?.split(' ')[0] ?? '';

  // The Recent Activity table this search box filters sits below several
  // other cards — scroll it into view on the first keystroke so results
  // aren't invisible off-screen while the sticky search box stays put.
  const activityRef = useRef<HTMLDivElement>(null);
  useEffect(() => {
    if (!search.trim()) return;
    const timer = setTimeout(() => {
      activityRef.current?.scrollIntoView({ behavior: 'smooth', block: 'start' });
    }, 300);
    return () => clearTimeout(timer);
  }, [search]);

  return (
    <>
      <PageHeader title="Dashboard" search={{ value: search, onChange: setSearch, placeholder: 'Search activity…' }} />

      <div className="main-content">
        <div className="filter-row">
          <FilterBar farms={farms} flocks={flocks} value={filters} onChange={setFilters} fields={{ date: false }} />
        </div>

        {filters.flockId && (
          <p style={{ fontSize: 12, color: 'var(--on-surface-faint)', margin: 0 }}>
            Batch filter doesn't narrow low stock items — inventory isn't tracked per batch.
          </p>
        )}

        {loading && <LoadingState />}
        {error && <ErrorState message={error} />}

        {data && (
          <>
            <div className="kpi-grid">
              <StatCard label="Total Birds" value={numberFmt.format(data.totalBirds)} sub={`${data.activeBatches} Active Batch${data.activeBatches === 1 ? '' : 'es'}`} icon={Bird} />
              <StatCard label="Tasks Today" value={`${data.tasksToday.done}/${data.tasksToday.total}`} sub="Completed" icon={ListChecks} />
              <StatCard label="Eggs Today" value={numberFmt.format(data.eggsToday)} sub={data.eggsToday === 0 ? 'No collections' : undefined} icon={Egg} />
              <StatCard
                label="Mortality (7d)"
                value={numberFmt.format(data.mortality7d)}
                sub={data.mortality7d === 0 ? 'Healthy flock' : undefined}
                icon={HeartPulse}
                tone={data.mortality7d > 0 ? 'error' : 'default'}
              />
              <StatCard
                label="Low Stock"
                value={numberFmt.format(data.lowStockCount)}
                sub={data.lowStockCount === 0 ? 'Inventory OK' : undefined}
                icon={Package}
                tone={data.lowStockCount > 0 ? 'warning' : 'default'}
              />
              <StatCard
                label="Overdue Vaccines"
                value={numberFmt.format(data.overdueVaccinesCount)}
                sub={data.overdueVaccinesCount === 0 ? 'Up to date' : undefined}
                icon={Syringe}
                tone={data.overdueVaccinesCount > 0 ? 'error' : 'default'}
              />
            </div>

            <div className="welcome-banner">
              <div>
                <h2 className="welcome-banner-title">Welcome back{firstName ? `, ${firstName}` : ''}</h2>
                <p className="welcome-banner-sub">
                  Here's what's happening across {data.farms} farm{data.farms === 1 ? '' : 's'} today.
                </p>
              </div>
              <Link to="/reports" className="btn btn-primary">
                View Reports
              </Link>
            </div>

            {data.creditBalance > 0 && (
              <div className="banner">
                <div>
                  <div className="banner-label">Outstanding Credit Balance</div>
                  <div className="banner-value">{currencyFmt.format(data.creditBalance)}</div>
                  <div className="banner-sub">outstanding from credit sales</div>
                </div>
                <Link to="/sales" className="btn btn-warning">
                  View Credit Sales
                </Link>
              </div>
            )}

            <Card title="Recent Alerts">
              {visibleAlerts.length === 0 ? (
                <EmptyState headline="All clear" message="No active alerts right now." />
              ) : (
                <div className="attention-list">
                  {visibleAlerts.map((a) => {
                    const Icon = alertIcon(a.ruleType);
                    return (
                      <div className="attention-item" key={a.id}>
                        <div className="attention-label">
                          <span className={`attention-icon attention-icon--${a.severity === 'critical' ? 'error' : 'warn'}`}>
                            <Icon size={16} strokeWidth={2} />
                          </span>
                          <div>
                            <div>{a.title}</div>
                            {a.body && (
                              <div style={{ fontSize: 12, color: 'var(--on-surface-faint)' }}>{a.body}</div>
                            )}
                          </div>
                        </div>
                        {a.ruleType === 'overdue_vaccine' ? (
                          <span style={{ fontSize: 12, color: 'var(--on-surface-faint)', whiteSpace: 'nowrap' }}>
                            Clears when administered in the app
                          </span>
                        ) : (
                          <div style={{ display: 'flex', gap: 4 }}>
                            <button
                              type="button"
                              className="btn btn-ghost"
                              style={{ padding: 6 }}
                              aria-label="Mark read"
                              onClick={() => readAlert(a.id)}
                            >
                              <Check size={14} strokeWidth={2} />
                            </button>
                            <button
                              type="button"
                              className="btn btn-ghost"
                              style={{ padding: 6 }}
                              aria-label="Dismiss"
                              onClick={() => dismissAlert(a.id)}
                            >
                              <X size={14} strokeWidth={2} />
                            </button>
                          </div>
                        )}
                      </div>
                    );
                  })}
                </div>
              )}
            </Card>

            <div className="split-2-1" ref={activityRef}>
              <Card title="Recent Activity" action={<Link to="/sales" className="card-link">View all activity</Link>}>
                {visibleActivity.length === 0 ? (
                  <EmptyState message={search ? 'No activity matches your search.' : 'No recent activity yet.'} />
                ) : (
                  <div className="data-table-wrap">
                    <table className="data-table">
                      <thead>
                        <tr>
                          <th>Date</th>
                          <th>Event</th>
                          <th>Details</th>
                          <th className="is-numeric">Amount</th>
                          <th>Status</th>
                        </tr>
                      </thead>
                      <tbody>
                        {visibleActivity.map((row) => (
                          <tr key={row.key}>
                            <td>{dateFmt.format(new Date(row.date))}</td>
                            <td>{row.event}</td>
                            <td>{row.details}</td>
                            <td className={`is-numeric ${row.positive ? 'amount-positive' : 'amount-negative'}`}>
                              {row.positive ? '' : '−'}
                              {currencyFmt.format(row.amount)}
                            </td>
                            <td>
                              <Badge variant={row.statusVariant}>{row.status}</Badge>
                            </td>
                          </tr>
                        ))}
                      </tbody>
                    </table>
                  </div>
                )}
              </Card>

              <Card title="Needs Attention">
                <div className="attention-list">
                  <AttentionItem
                    icon={Package}
                    tone={data.lowStockCount > 0 ? 'warn' : 'ok'}
                    label="Low stock items"
                    value={numberFmt.format(data.lowStockCount)}
                  />
                  <AttentionItem
                    icon={Syringe}
                    tone={data.overdueVaccinesCount > 0 ? 'error' : 'ok'}
                    label="Overdue vaccines"
                    value={numberFmt.format(data.overdueVaccinesCount)}
                  />
                  <AttentionItem
                    icon={AlertTriangle}
                    tone={data.mortality7d > 0 ? 'error' : 'ok'}
                    label="Mortality (7d)"
                    value={numberFmt.format(data.mortality7d)}
                  />
                </div>
              </Card>
            </div>
          </>
        )}
      </div>
    </>
  );
}

