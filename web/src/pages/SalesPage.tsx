import { useMemo, useState } from 'react';
import { Wallet } from 'lucide-react';
import { api } from '../api/client';
import type { Sale } from '../api/types';
import { useApiData } from '../hooks/useApiData';
import { useFilterOptions } from '../hooks/useFilterOptions';
import { Badge, EmptyState, ErrorState, LoadingState, StatCard } from '../components/ui';
import PageHeader from '../components/PageHeader';
import FilterBar, { EMPTY_FILTERS, filtersToQuery, type Filters } from '../components/FilterBar';

const currencyFmt = new Intl.NumberFormat('en-US', { style: 'currency', currency: 'TZS', maximumFractionDigits: 0 });
const numberFmt = new Intl.NumberFormat('en-US');
const dateFmt = new Intl.DateTimeFormat('en-US', { day: '2-digit', month: 'short', year: 'numeric' });

export default function SalesPage() {
  const { farms, flocks } = useFilterOptions();
  const [filters, setFilters] = useState<Filters>(EMPTY_FILTERS);
  const [search, setSearch] = useState('');
  const query = filtersToQuery(filters);

  const { data, loading, error } = useApiData(() => api.get<{ sales: Sale[] }>(`/sales${query}`), [query]);
  const allSales = useMemo(
    () => (data?.sales ?? []).slice().sort((a, b) => new Date(b.date).getTime() - new Date(a.date).getTime()),
    [data]
  );
  const sales = useMemo(() => {
    const q = search.trim().toLowerCase();
    if (!q) return allSales;
    return allSales.filter((s) => `${s.product} ${s.buyer ?? ''}`.toLowerCase().includes(q));
  }, [allSales, search]);

  const totals = useMemo(() => {
    const revenue = allSales.reduce((sum, s) => sum + s.totalAmount, 0);
    const collected = allSales.reduce((sum, s) => sum + s.amountPaid, 0);
    const outstanding = allSales.filter((s) => s.isCredit && !s.isPaid).reduce((sum, s) => sum + (s.totalAmount - s.amountPaid), 0);
    return { revenue, collected, outstanding };
  }, [allSales]);

  return (
    <>
      <PageHeader title="Sales" search={{ value: search, onChange: setSearch, placeholder: 'Search sales…' }} />

      <div className="main-content">
        <div className="filter-row">
          <FilterBar farms={farms} flocks={flocks} value={filters} onChange={setFilters} />
        </div>

        {loading && <LoadingState />}
        {error && <ErrorState message={error} />}

        {data && (
          <>
            <div className="stat-grid">
              <StatCard label="Total Revenue" value={currencyFmt.format(totals.revenue)} icon={Wallet} />
              <StatCard label="Cash Collected" value={currencyFmt.format(totals.collected)} icon={Wallet} />
              <StatCard
                label="Outstanding Credit"
                value={currencyFmt.format(totals.outstanding)}
                icon={Wallet}
                tone={totals.outstanding > 0 ? 'warning' : 'default'}
              />
            </div>

            {sales.length === 0 ? (
              <EmptyState message={search ? 'No sales match your search.' : 'No sales match these filters.'} />
            ) : (
              <div className="data-table-wrap">
                <table className="data-table">
                  <thead>
                    <tr>
                      <th>Date</th>
                      <th>Product</th>
                      <th className="is-numeric">Qty</th>
                      <th className="is-numeric">Price/unit</th>
                      <th className="is-numeric">Total</th>
                      <th>Buyer</th>
                      <th>Payment</th>
                    </tr>
                  </thead>
                  <tbody>
                    {sales.map((s) => (
                      <tr key={s.id}>
                        <td>{dateFmt.format(new Date(s.date))}</td>
                        <td style={{ textTransform: 'capitalize' }}>{s.product}</td>
                        <td className="is-numeric">
                          {numberFmt.format(s.quantity)} {s.unit ?? ''}
                        </td>
                        <td className="is-numeric">{currencyFmt.format(s.pricePerUnit)}</td>
                        <td className="is-numeric">{currencyFmt.format(s.totalAmount)}</td>
                        <td>{s.buyer ?? '—'}</td>
                        <td>
                          {s.isCredit ? (
                            <Badge variant={s.isPaid ? 'green' : 'amber'}>{s.isPaid ? 'Credit · Paid' : 'Credit · Owing'}</Badge>
                          ) : (
                            <Badge variant="green">{s.paymentMethod ?? 'Paid'}</Badge>
                          )}
                        </td>
                      </tr>
                    ))}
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
