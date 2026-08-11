import { createContext, useContext } from 'react';

export const MobileNavContext = createContext<{ toggle: () => void } | null>(null);

export function useMobileNav() {
  const ctx = useContext(MobileNavContext);
  if (!ctx) throw new Error('useMobileNav must be used within MobileNavContext.Provider');
  return ctx;
}
