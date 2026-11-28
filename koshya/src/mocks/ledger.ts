export interface LedgerRowData {
  label: string;
  amountMinor: number;
  signed?: boolean;
}

export const LEDGER_MOCK_ROWS: LedgerRowData[] = [
  { label: 'Groceries', amountMinor: 124000 },
  { label: 'Swiggy', amountMinor: 48500 },
  { label: 'Metro card', amountMinor: 30000 },
  { label: 'Rent', amountMinor: 1800000 },
  { label: 'Salary', amountMinor: 15000000, signed: true },
  { label: 'Netflix', amountMinor: 64900 },
  { label: 'Electricity', amountMinor: 182000 },
  { label: 'Uber', amountMinor: 21200 },
];

export const LEDGER_ROW_OPACITIES = [0.10, 0.16, 0.24, 0.34, 0.46, 0.60, 0.78, 1.0] as const;
