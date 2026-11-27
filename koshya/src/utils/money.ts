export type MoneyParts = { negative: boolean; symbol: string; whole: string; fraction: string };

export function splitMoney(minor: number, currency: 'INR' | 'USD' = 'INR'): MoneyParts {
  const negative = minor < 0;
  const abs = Math.abs(Math.trunc(minor));
  const major = Math.floor(abs / 100);
  const fraction = String(abs % 100).padStart(2, '0');
  const s = String(major);
  let whole: string;
  if (currency === 'INR') {
    const last3 = s.slice(-3);
    const rest = s.slice(0, -3);
    whole = rest ? rest.replace(/\B(?=(\d{2})+(?!\d))/g, ',') + ',' + last3 : last3;
  } else {
    whole = s.replace(/\B(?=(\d{3})+(?!\d))/g, ',');
  }
  return { negative, symbol: currency === 'INR' ? '₹' : '$', whole, fraction };
}

export function formatMoney(minor: number, currency: 'INR' | 'USD' = 'INR', showFraction = true): string {
  const p = splitMoney(minor, currency);
  return `${p.negative ? '-' : ''}${p.symbol}${p.whole}${showFraction ? '.' + p.fraction : ''}`;
}
