import { api } from '../api/client';
import type { Farm, Flock } from '../api/types';
import { useApiData } from './useApiData';

/** Loads the farms and flocks used to populate filter dropdowns. */
export function useFilterOptions() {
  const farmsResult = useApiData(() => api.get<{ farms: Farm[] }>('/farms'), []);
  const flocksResult = useApiData(() => api.get<{ flocks: Flock[] }>('/flocks'), []);

  return {
    farms: farmsResult.data?.farms ?? [],
    flocks: flocksResult.data?.flocks ?? [],
    loading: farmsResult.loading || flocksResult.loading,
  };
}
