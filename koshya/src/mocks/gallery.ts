import { colors } from '../design/theme';

export interface ChartBarData {
  id: string;
  dayLabel: string;
  amountMinor: number;
  heightRatio: number; // 0 to 1
}

export const CHART_SAMPLE_DATA: ChartBarData[] = [
  { id: '1', dayLabel: '15', amountMinor: 245000, heightRatio: 0.45 },
  { id: '2', dayLabel: '16', amountMinor: 120000, heightRatio: 0.22 },
  { id: '3', dayLabel: '17', amountMinor: 480000, heightRatio: 0.88 },
  { id: '4', dayLabel: '18', amountMinor: 95000, heightRatio: 0.18 },
  { id: '5', dayLabel: '19', amountMinor: 310000, heightRatio: 0.58 },
  { id: '6', dayLabel: '20', amountMinor: 540000, heightRatio: 1.0 },
  { id: '7', dayLabel: '21', amountMinor: 180000, heightRatio: 0.33 },
  { id: '8', dayLabel: '22', amountMinor: 220000, heightRatio: 0.41 },
  { id: '9', dayLabel: '23', amountMinor: 75000, heightRatio: 0.14 },
  { id: '10', dayLabel: '24', amountMinor: 390000, heightRatio: 0.72 },
  { id: '11', dayLabel: '25', amountMinor: 145000, heightRatio: 0.27 },
  { id: '12', dayLabel: '26', amountMinor: 420000, heightRatio: 0.78 },
  { id: '13', dayLabel: '27', amountMinor: 290000, heightRatio: 0.54 },
  { id: '14', dayLabel: '28', amountMinor: 360000, heightRatio: 0.67 },
];

export interface GalleryListItem {
  id: string;
  isHeader: boolean;
  title: string;
  subtitle?: string;
  amountMinor?: number;
  tone?: 'neutral' | 'positive' | 'negative';
  leadingDotColor?: string;
}

const MERCHANTS = [
  { title: 'Swiggy', subtitle: 'Food & Dining • UPI', amount: 48500, tone: 'neutral' as const, dot: colors.category[0] },
  { title: 'Uber Premier', subtitle: 'Transport • UPI', amount: 34000, tone: 'neutral' as const, dot: colors.category[1] },
  { title: 'Salary Credit', subtitle: 'HDFC Bank • Income', amount: 15000000, tone: 'positive' as const, dot: colors.category[2] },
  { title: 'Zepto Grocery', subtitle: 'Groceries • UPI', amount: 62000, tone: 'neutral' as const, dot: colors.category[3] },
  { title: 'Blue Tokai Coffee', subtitle: 'Cafes • Cash', amount: 28000, tone: 'neutral' as const, dot: colors.category[4] },
  { title: 'Amazon Shopping', subtitle: 'Shopping • Credit Card', amount: 249900, tone: 'neutral' as const, dot: colors.category[5] },
  { title: 'Electricity Bill', subtitle: 'Utilities • Auto-debit', amount: 185000, tone: 'negative' as const, dot: colors.category[6] },
  { title: 'Mutual Fund SIP', subtitle: 'Investments • Bank', amount: 2500000, tone: 'neutral' as const, dot: colors.category[7] },
  { title: 'Freelance Design', subtitle: 'Consulting • Bank Transfer', amount: 4500000, tone: 'positive' as const, dot: colors.category[0] },
  { title: 'Apollo Pharmacy', subtitle: 'Health • UPI', amount: 56000, tone: 'neutral' as const, dot: colors.category[1] },
];

export function generateGalleryListItems(totalCount = 300): GalleryListItem[] {
  const items: GalleryListItem[] = [];
  let dayIndex = 1;
  let itemsSinceHeader = 0;

  for (let i = 0; i < totalCount; i++) {
    if (i === 0 || itemsSinceHeader >= 8) {
      items.push({
        id: `header-${dayIndex}`,
        isHeader: true,
        title: dayIndex === 1 ? 'Today, 28 Nov' : dayIndex === 2 ? 'Yesterday, 27 Nov' : `${29 - dayIndex} November`,
      });
      dayIndex++;
      itemsSinceHeader = 0;
    }

    const template = MERCHANTS[i % MERCHANTS.length];
    items.push({
      id: `item-${i}`,
      isHeader: false,
      title: template.title,
      subtitle: template.subtitle,
      amountMinor: template.amount + (i % 5) * 1000,
      tone: template.tone,
      leadingDotColor: template.dot,
    });
    itemsSinceHeader++;
  }

  return items;
}

export const MONEY_TEST_CASES = [
  { minor: 0, expected: '₹0.00' },
  { minor: 5, expected: '₹0.05' },
  { minor: 99, expected: '₹0.99' },
  { minor: 100, expected: '₹1.00' },
  { minor: 123456, expected: '₹1,234.56' },
  { minor: 12456050, expected: '₹1,24,560.50' },
  { minor: 1234567890, expected: '₹1,23,45,678.90' },
  { minor: -45000, expected: '-₹450.00' },
];

export const TABULAR_AMOUNTS = [
  500,        // ₹5.00
  45000,      // ₹450.00
  123456,     // ₹1,234.56
  8420000,    // ₹84,200.00
  12456050,   // ₹1,24,560.50
  1234567890, // ₹1,23,45,678.90
];
