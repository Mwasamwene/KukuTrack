export interface User {
  id: number;
  name: string;
  email: string;
  role: string;
}

export interface Farm {
  id: number;
  ownerId: number;
  name: string;
  location: string | null;
  phone: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface Flock {
  id: number;
  farmId: number;
  batchNumber: string;
  houseName: string | null;
  birdType: string;
  initialCount: number;
  currentCount: number;
  startDate: string | null;
  status: string;
  notes: string | null;
  createdAt: string;
  updatedAt: string;
  farm?: { id: number; name: string; location: string | null };
}

export interface Sale {
  id: number;
  farmId: number;
  flockId: number | null;
  product: string;
  quantity: number;
  unit: string | null;
  pricePerUnit: number;
  totalAmount: number;
  buyer: string | null;
  isCredit: boolean;
  isPaid: boolean;
  amountPaid: number;
  paymentMethod: string | null;
  dueDate: string | null;
  date: string;
  notes: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface InventoryItem {
  id: number;
  farmId: number;
  name: string;
  category: string | null;
  currentQty: number;
  unit: string | null;
  lowStockThreshold: number;
  costPerUnit: number;
  createdAt: string;
  updatedAt: string;
}

export interface StockActivity {
  id: number;
  farmId: number;
  itemId: number;
  action: 'added' | 'removed';
  quantity: number;
  totalCost: number | null;
  date: string;
  notes: string | null;
  createdAt: string;
  updatedAt: string;
  item?: { id: number; name: string; unit: string | null };
}

export interface DashboardStats {
  totalBirds: number;
  activeBatches: number;
  tasksToday: { done: number; total: number };
  eggsToday: number;
  mortality7d: number;
  lowStockCount: number;
  overdueVaccinesCount: number;
  creditBalance: number;
  farms: number;
}

export interface ProfitLoss {
  revenue: number;
  cashCollected: number;
  expenses: number;
  profit: number;
  byProduct: { product: string; amount: number }[];
  byCategory: { category: string; amount: number }[];
}

export interface Alert {
  id: number;
  farmId: number;
  ruleType: 'low_stock' | 'overdue_vaccine' | 'credit_due' | 'mortality_anomaly' | 'feed_depletion' | 'weight_deviation' | string;
  severity: 'info' | 'warning' | 'critical';
  title: string;
  body: string | null;
  entityType: string | null;
  entityId: number | null;
  status: 'open' | 'read' | 'dismissed' | 'resolved';
  createdAt: string;
  updatedAt: string;
}

export interface TeamMember {
  id: number;
  name: string;
  email: string;
  phone: string | null;
  role: 'owner' | 'manager' | 'worker';
  isOwner: boolean;
}
