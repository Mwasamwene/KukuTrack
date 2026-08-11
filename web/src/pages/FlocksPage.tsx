import { useMemo, useState } from 'react';
import { api } from '../api/client';
import type { Flock } from '../api/types';
import { useApiData } from '../hooks/useApiData';
import { useFilterOptions } from '../hooks/useFilterOptions';
import { Badge, EmptyState, ErrorState, LoadingState } from '../components/ui';
import PageHeader from '../components/PageHeader';
import FilterBar, { EMPTY_FILTERS, filtersToQuery, type Filters } from '../components/FilterBar';

const numberFmt = new Intl.NumberFormat('en-US');

function statusVariant(status: string): 'green' | 'amber' | 'red' | 'default' {
  if (status === 'active') return 'green';
  if (status === 'sold') return 'amber';
  if (status === 'closed') return 'red';
  return 'default';
}

function birdAgeDays(startDate: string | null): number | null {
  if (!startDate) return null;
  const start = new Date(startDate).getTime();
  if (Number.isNaN(start)) return null;
  return Math.floor((Date.now() - start) / (1000 * 60 * 60 * 24));
}

export default function FlocksPage() {
  const { farms } = useFilterOptions();
  const [filters, setFilters] = useState<Filters>(EMPTY_FILTERS);
  const [search, setSearch] = useState('');
  const query = filtersToQuery(filters);

  const { data, loading, error } = useApiData(() => api.get<{ flocks: Flock[] }>(`/flocks${query}`), [query]);
  const flocks = useMemo(() => {
    const all = data?.flocks ?? [];
    const q = search.trim().toLowerCase();
    if (!q) return all;
    return all.filter((f) => `${f.batchNumber} ${f.farm?.name ?? ''} ${f.houseName ?? ''} ${f.birdType}`.toLowerCase().includes(q));
  }, [data, search]);

  return (
    <>
      <PageHeader title="Flocks" search={{ value: search, onChange: setSearch, placeholder: 'Search batches…' }} />

      <div className="main-content">
        <div className="filter-row">
          <FilterBar farms={farms} flocks={[]} value={filters} onChange={setFilters} fields={{ batch: false, date: false }} />
        </div>

        {loading && <LoadingState />}
        {error && <ErrorState message={error} />}

        {data &&
          (flocks.length === 0 ? (
            <EmptyState message={search ? 'No batches match your search.' : 'No flocks match this filter.'} />
          ) : (
            <div className="data-table-wrap">
              <table className="data-table">
                <thead>
                  <tr>
                    <th>Batch</th>
                    <th>Farm</th>
                    <th>Type</th>
                    <th>House</th>
                    <th className="is-numeric">Birds</th>
                    <th className="is-numeric">Age</th>
                    <th>Status</th>
                  </tr>
                </thead>
                <tbody>
                  {flocks.map((f) => {
                    const age = birdAgeDays(f.startDate);
                    return (
                      <tr key={f.id}>
                        <td>{f.batchNumber}</td>
                        <td>{f.farm?.name ?? '—'}</td>
                        <td style={{ textTransform: 'capitalize' }}>{f.birdType}</td>
                        <td>{f.houseName ?? '—'}</td>
                        <td className="is-numeric">
                          {numberFmt.format(f.currentCount)} / {numberFmt.format(f.initialCount)}
                        </td>
                        <td className="is-numeric">{age !== null ? `${age}d` : '—'}</td>
                        <td>
                          <Badge variant={statusVariant(f.status)}>{f.status}</Badge>
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          ))}
      </div>
    </>
  );
}
