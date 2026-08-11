import { useMemo, useState } from 'react';
import { Boxes, DollarSign, PackageX } from 'lucide-react';
import { api } from '../api/client';
import type { InventoryItem } from '../api/types';
import { useApiData } from '../hooks/useApiData';
import { useFilterOptions } from '../hooks/useFilterOptions';
import { Badge, EmptyState, ErrorState, LoadingState, StatCard } from '../components/ui';
import PageHeader from '../components/PageHeader';
import FilterBar, { EMPTY_FILTERS, filtersToQuery, type Filters } from '../components/FilterBar';

const numberFmt = new Intl.NumberFormat('en-US');
const currencyFmt = new Intl.NumberFormat('en-US', { style: 'currency', currency: 'TZS', maximumFractionDigits: 0 });

const CATEGORY_LABEL: Record<string, string> = {
  feed: 'Feed',
  equipment: 'Equipment',
  medication: 'Medication',
};

export default function InventoryPage() {
  const { farms } = useFilterOptions();
  const [filters, setFilters] = useState<Filters>(EMPTY_FILTERS);
  const [search, setSearch] = useState('');
  const query = filtersToQuery(filters);

  const { data, loading, error } = useApiData(() => api.get<{ items: InventoryItem[] }>(`/inventory${query}`), [query]);
  const allItems = data?.items ?? [];
  const items = useMemo(() => {
    const q = search.trim().toLowerCase();
    if (!q) return allItems;
    return allItems.filter((i) => `${i.name} ${i.category ?? ''}`.toLowerCase().includes(q));
  }, [allItems, search]);
  const lowStock = allItems.filter((i) => i.currentQty <= i.lowStockThreshold);
  const totalValue = allItems.reduce((sum, i) => sum + i.currentQty * i.costPerUnit, 0);

  return (
    <>
      <PageHeader title="Inventory" search={{ value: search, onChange: setSearch, placeholder: 'Search items…' }} />

      <div className="main-content">
        <div className="filter-row">
          <FilterBar farms={farms} flocks={[]} value={filters} onChange={setFilters} fields={{ batch: false, date: false }} />
        </div>

        {loading && <LoadingState />}
        {error && <ErrorState message={error} />}

        {data && (
          <>
            <div className="stat-grid">
              <StatCard label="Total Items" value={numberFmt.format(allItems.length)} icon={Boxes} />
              <StatCard label="Estimated Stock Value" value={currencyFmt.format(totalValue)} icon={DollarSign} />
              <StatCard
                label="Low Stock"
                value={numberFmt.format(lowStock.length)}
                icon={PackageX}
                tone={lowStock.length > 0 ? 'warning' : 'default'}
              />
            </div>

            {items.length === 0 ? (
              <EmptyState message={search ? 'No items match your search.' : 'No inventory items match this filter.'} />
            ) : (
              <div className="data-table-wrap">
                <table className="data-table">
                  <thead>
                    <tr>
                      <th>Item</th>
                      <th>Category</th>
                      <th className="is-numeric">Quantity</th>
                      <th className="is-numeric">Low Stock At</th>
                      <th className="is-numeric">Cost/unit</th>
                      <th>Status</th>
                    </tr>
                  </thead>
                  <tbody>
                    {items.map((i) => {
                      const isLow = i.currentQty <= i.lowStockThreshold;
                      return (
                        <tr key={i.id}>
                          <td>{i.name}</td>
                          <td>{CATEGORY_LABEL[i.category ?? ''] ?? i.category ?? '—'}</td>
                          <td className="is-numeric">
                            {numberFmt.format(i.currentQty)} {i.unit ?? ''}
                          </td>
                          <td className="is-numeric">
                            {numberFmt.format(i.lowStockThreshold)} {i.unit ?? ''}
                          </td>
                          <td className="is-numeric">{currencyFmt.format(i.costPerUnit)}</td>
                          <td>
                            <Badge variant={isLow ? 'red' : 'green'}>{isLow ? 'Low Stock' : 'OK'}</Badge>
                          </td>
                        </tr>
                      );
                    })}
                  </tbody>
                </table>
              </div>
            )}
          </>
        )}
      </div>
    </>
  );
}
