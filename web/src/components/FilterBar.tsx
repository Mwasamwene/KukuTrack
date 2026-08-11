import type { Farm, Flock } from '../api/types';
import './FilterBar.css';

export interface Filters {
  farmId: string;
  flockId: string;
  from: string;
  to: string;
}

export const EMPTY_FILTERS: Filters = { farmId: '', flockId: '', from: '', to: '' };

/** Converts UI filter state into the query params the backend expects. */
export function filtersToQuery(filters: Filters): string {
  const params = new URLSearchParams();
  if (filters.farmId) params.set('farm', filters.farmId);
  if (filters.flockId) params.set('flock', filters.flockId);
  if (filters.from) params.set('from', `${filters.from}T00:00:00.000Z`);
  if (filters.to) params.set('to', `${filters.to}T23:59:59.999Z`);
  const qs = params.toString();
  return qs ? `?${qs}` : '';
}

interface FilterBarProps {
  farms: Farm[];
  flocks: Flock[];
  value: Filters;
  onChange: (value: Filters) => void;
  /** Which controls to show — defaults to all. Omit fields the page's API doesn't support. */
  fields?: { farm?: boolean; batch?: boolean; date?: boolean };
}

export default function FilterBar({ farms, flocks, value, onChange, fields }: FilterBarProps) {
  const showFarm = fields?.farm ?? true;
  const showBatch = fields?.batch ?? true;
  const showDate = fields?.date ?? true;
  const flockOptions = value.farmId ? flocks.filter((f) => f.farmId === Number(value.farmId)) : flocks;

  function update(patch: Partial<Filters>) {
    onChange({ ...value, ...patch });
  }

  function handleFarmChange(farmId: string) {
    // Clear the batch selection when it no longer belongs to the chosen farm.
    const stillValid = flocks.find((f) => f.id === Number(value.flockId))?.farmId === Number(farmId);
    update({ farmId, flockId: farmId && !stillValid ? '' : value.flockId });
  }

  const hasActiveFilters = value.farmId || value.flockId || value.from || value.to;

  return (
    <div className="filter-bar">
      {showFarm && (
        <div className="filter-field">
          <label>Farm</label>
          <select value={value.farmId} onChange={(e) => handleFarmChange(e.target.value)}>
            <option value="">All farms</option>
            {farms.map((f) => (
              <option key={f.id} value={f.id}>
                {f.name}
              </option>
            ))}
          </select>
        </div>
      )}

      {showBatch && (
        <div className="filter-field">
          <label>Batch</label>
          <select value={value.flockId} onChange={(e) => update({ flockId: e.target.value })}>
            <option value="">All batches</option>
            {flockOptions.map((f) => (
              <option key={f.id} value={f.id}>
                {f.batchNumber} {f.houseName ? `· ${f.houseName}` : ''}
              </option>
            ))}
          </select>
        </div>
      )}

      {showDate && (
        <>
          <div className="filter-field">
            <label>From</label>
            <input type="date" value={value.from} onChange={(e) => update({ from: e.target.value })} />
          </div>

          <div className="filter-field">
            <label>To</label>
            <input type="date" value={value.to} onChange={(e) => update({ to: e.target.value })} />
          </div>
        </>
      )}

      {hasActiveFilters && (
        <button type="button" className="filter-clear" onClick={() => onChange(EMPTY_FILTERS)}>
          Clear
        </button>
      )}
    </div>
  );
}
