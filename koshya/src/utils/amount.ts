// '124560.5' -> 12456050
export function parseAmountToMinor(input: string): number {
  const [w = '', f = ''] = input.split('.');
  const whole = parseInt(w === '' ? '0' : w, 10);
  const frac = parseInt((f + '00').slice(0, 2), 10);
  return whole * 100 + frac;
}

// Keypad rules: max 2 decimals, no leading zeros, one dot, max 9 whole digits.
export function appendKey(current: string, key: string): string {
  if (key === 'delete') return current.slice(0, -1);
  if (key === '.') {
    if (current.includes('.')) return current;
    return current === '' ? '0.' : current + '.';
  }
  if (current.includes('.')) {
    const frac = current.split('.')[1] || '';
    return frac.length >= 2 ? current : current + key;
  }
  if (current === '0') return key === '0' ? current : key;
  if (current.length >= 9) return current;
  return current + key;
}

// Indian grouping while typing, preserving a trailing dot or partial decimals.
export function formatAmountInput(input: string): string {
  if (input === '') return '0';
  const [whole, frac] = input.split('.');
  const s = whole === '' ? '0' : whole;
  const last3 = s.slice(-3);
  const rest = s.slice(0, -3);
  const grouped = rest ? rest.replace(/\B(?=(\d{2})+(?!\d))/g, ',') + ',' + last3 : last3;
  return input.includes('.') ? `${grouped}.${frac ?? ''}` : grouped;
}
