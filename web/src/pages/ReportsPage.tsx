import { useState } from 'react';
import { DollarSign, TrendingDown, TrendingUp } from 'lucide-react';
import { api } from '../api/client';
import type { ProfitLoss } from '../api/types';
import { useApiData } from '../hooks/useApiData';
import { useFilterOptions } from '../hooks/useFilterOptions';
import { Card, EmptyState, ErrorState, LoadingState, StatCard } from '../components/ui';
import BarRows from '../components/BarRow';
import PageHeader from '../components/PageHeader';
import FilterBar, { EMPTY_FILTERS, filtersToQuery, type Filters } from '../components/FilterBar';

const currencyFmt = new Intl.NumberFormat('en-US', { style: 'currency', currency: 'TZS', maximumFractionDigits: 0 });
const compactCurrencyFmt = new Intl.NumberFormat('en-US', {
  style: 'currency',
  currency: 'TZS',
  notation: 'compact',
  maximumFractionDigits: 1,
});

const CATEGORY_LABEL: Record<string, string> = {
  feed: 'Feed',
  equipment: 'Equipment',
  medication: 'Medication',
};

export default function ReportsPage() {
  const { farms, flocks } = useFilterOptions();
  const [filters, setFilters] = useState<Filters>(EMPTY_FILTERS);
  const query = filtersToQuery(filters);

  const { data, loading, error } = useApiData(() => api.get<ProfitLoss>(`/reports/profit-loss${query}`), [query]);

  const byProduct = (data?.byProduct ?? []).map((p) => ({
    name: p.product.charAt(0).toUpperCase() + p.product.slice(1).replace('_', ' '),
    amount: p.amount,
  }));
  const byCategory = (data?.byCategory ?? []).map((c) => ({
    name: CATEGORY_LABEL[c.category] ?? c.category ?? 'Other',
    amount: c.amount,
  }));

  return (
    <>
      <PageHeader title="Reports" />

      <div className="main-content">
        <div className="filter-row">
          <FilterBar farms={farms} flocks={flocks} value={filters} onChange={setFilters} />
        </div>

        {filters.flockId && (
          <p style={{ fontSize: 12, color: 'var(--on-surface-faint)', margin: 0 }}>
            Batch filter only narrows revenue — inventory purchases aren't tracked per batch.
          </p>
        )}

        {loading && <LoadingState />}
        {error && <ErrorState message={error} />}

        {data && (
          <>
            <div className="stat-grid">
              <StatCard
                label="Revenue"
                value={currencyFmt.format(data.revenue)}
                sub={`${currencyFmt.format(data.cashCollected)} collected in cash`}
                icon={TrendingUp}
                tone="success"
              />
              <StatCard label="Expenses" value={currencyFmt.format(data.expenses)} sub="inventory purchases" icon={TrendingDown} />
              <StatCard
                label="Net Profit"
                value={currencyFmt.format(data.profit)}
                sub="Net across the period"
                icon={DollarSign}
                tone={data.profit < 0 ? 'error' : 'success'}
              />
            </div>

            <div className="chart-grid">
              <Card title="Revenue by product">
                {byProduct.length === 0 ? (
                  <EmptyState message="No sales match these filters." />
                ) : (
                  <BarRows data={byProduct} color="#1a4d32" legend="Revenue" valueFormatter={(v) => compactCurrencyFmt.format(v)} />
                )}
              </Card>

              <Card title="Expenses by category">
                {byCategory.length === 0 ? (
                  <EmptyState message="No inventory purchases match these filters." />
                ) : (
                  <BarRows data={byCategory} color="#854d0e" legend="Expense" valueFormatter={(v) => compactCurrencyFmt.format(v)} />
                )}
              </Card>
            </div>
          </>
        )}
      </div>
    </>
  );
}
