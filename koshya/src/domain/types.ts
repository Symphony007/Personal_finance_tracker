export type Currency = 'INR' | 'USD';
export type Account = { id: string; name: string; kind: 'bank' | 'cash'; currency: Currency };
export type Category = { id: string; name: string; colorIndex: number }; // index into colors.category
export type TxType = 'expense' | 'income' | 'transfer';
export type Method = 'upi' | 'cash';

export type Transaction = {
  id: string; // UUID-like string
  type: TxType;
  amountMinor: number; // integer paise, always positive
  currency: Currency;
  occurredOn: string; // local calendar date 'YYYY-MM-DD' (not a timestamp)
  accountId: string;
  toAccountId?: string; // transfers only
  categoryId: string | null; // null means Others
  note: string | null;
  method: Method;
  updatedAt: string; // ISO UTC, unused for now
};

export type MonthKey = string; // 'YYYY-MM'
