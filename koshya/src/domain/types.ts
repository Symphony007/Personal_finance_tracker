export type Currency = 'INR' | 'USD';

export type AccountKind =
  | 'cash'
  | 'bank'
  | 'wallet'
  | 'credit_card'
  | 'loan'
  | 'brokerage';

export type Account = {
  id: string;
  name: string;
  kind: AccountKind;
  currency: Currency;
  openingMinor?: number;
  archived?: boolean;
  sortOrder?: number;
  rev?: number;
};

export type Category = {
  id: string;
  name: string;
  colorIndex: number; // index into colors.category
  kind?: 'expense' | 'income';
  isSystem?: boolean;
  sortOrder?: number;
  rev?: number;
};

export type TxType = 'expense' | 'income' | 'transfer' | 'refund';
export type TxStatus = 'pending' | 'posted';
export type CategorySource = 'user' | 'rule' | 'ai' | 'default';
export type Method = 'upi' | 'cash';

export type Transaction = {
  id: string; // UUID v7 string
  type: TxType;
  status?: TxStatus;
  amountMinor: number; // integer paise, always positive
  currency: Currency;
  occurredOn: string; // local calendar date 'YYYY-MM-DD' (not a timestamp)
  accountId: string;
  toAccountId?: string; // transfers only
  toAmountMinor?: number | null;
  fxRate?: string | null;
  categoryId: string | null; // null means Others
  refundOfId?: string | null;
  recurringId?: string | null;
  note: string | null;
  method: Method;
  categorySource?: CategorySource;
  pendingCategorisation?: boolean; // true while mock AI categorisation runs
  isDemo?: boolean;
  rev?: number;
  createdAt?: number;
  updatedAt: string; // ISO UTC, display metadata
  deletedAt: string | null; // soft delete timestamp or null
};

export type NewTransaction = {
  type: TxType;
  status?: TxStatus;
  amountMinor: number;
  currency: Currency;
  occurredOn: string; // 'YYYY-MM-DD'
  accountId: string;
  toAccountId?: string;
  toAmountMinor?: number | null;
  fxRate?: string | null;
  categoryId: string | null;
  refundOfId?: string | null;
  note: string | null;
  method: Method;
  categorySource?: CategorySource;
  pendingCategorisation?: boolean;
  isDemo?: boolean;
};

export type MonthKey = string; // 'YYYY-MM'
