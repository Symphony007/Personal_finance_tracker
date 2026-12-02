import Decimal from 'decimal.js';

// Configure high precision for exact quantities, unit prices, and FX rates
Decimal.set({
  precision: 38,
  rounding: Decimal.ROUND_HALF_EVEN,
});

export { Decimal };

/**
 * Validates that a string represents a finite decimal number (no NaN/Infinity/whitespace).
 */
export function isValidDecimalString(value: string): boolean {
  if (typeof value !== 'string') return false;
  const trimmed = value.trim();
  if (trimmed.length === 0 || trimmed !== value) return false;
  return /^-?\d+(?:\.\d+)?$/.test(trimmed);
}

/**
 * Validates a strictly positive (> 0) decimal string.
 */
export function isPositiveDecimalString(value: string): boolean {
  if (!isValidDecimalString(value)) return false;
  return new Decimal(value).gt(0);
}

/**
 * Multiplies two exact decimal strings without using JS floats.
 */
export function mulDecimalStrings(a: string, b: string): string {
  return new Decimal(a).mul(new Decimal(b)).toFixed();
}

/**
 * Divides two exact decimal strings without using JS floats.
 */
export function divDecimalStrings(a: string, b: string, scale = 18): string {
  const denom = new Decimal(b);
  if (denom.isZero()) {
    throw new Error('Division by zero in decimal math');
  }
  return new Decimal(a).div(denom).toDecimalPlaces(scale, Decimal.ROUND_HALF_EVEN).toFixed();
}

/**
 * Converts a decimal major amount string (e.g. "123.45") to integer minor units (12345)
 * using exact Decimal math (no JS floats).
 */
export function decimalMajorToMinor(majorStr: string, minorScale = 2): number {
  if (!isValidDecimalString(majorStr)) {
    throw new Error(`Invalid decimal money string: "${majorStr}"`);
  }
  const factor = new Decimal(10).pow(minorScale);
  const scaled = new Decimal(majorStr).mul(factor).toDecimalPlaces(0, Decimal.ROUND_HALF_EVEN);
  if (!scaled.isInteger()) {
    throw new Error(`Amount "${majorStr}" cannot convert cleanly to integer minor units`);
  }
  const num = scaled.toNumber();
  if (!Number.isSafeInteger(num)) {
    throw new Error(`Amount "${majorStr}" overflows safe integer minor units`);
  }
  return num;
}

/**
 * Distributes an integer minor-unit total by percentage weights using Decimal math
 * and largest-remainder rounding so the parts sum to `totalMinor` exactly.
 */
export function distributeMinorByPercentages(
  totalMinor: number,
  weights: Array<string | number>
): number[] {
  if (!Number.isInteger(totalMinor) || totalMinor < 0) {
    throw new Error(`totalMinor must be a non-negative integer, got ${totalMinor}`);
  }
  if (weights.length === 0) return [];
  const decWeights = weights.map((w) => new Decimal(w));
  const weightSum = decWeights.reduce((acc, w) => acc.plus(w), new Decimal(0));
  if (weightSum.lte(0)) {
    return weights.map(() => 0);
  }

  const totalDec = new Decimal(totalMinor);
  const exactShares = decWeights.map((w) => totalDec.mul(w).div(weightSum));
  const floors = exactShares.map((s) => s.floor().toNumber());
  let remainder = totalMinor - floors.reduce((a, b) => a + b, 0);

  const remainders = exactShares
    .map((s, idx) => ({ idx, frac: s.minus(floors[idx]) }))
    .sort((a, b) => b.frac.cmp(a.frac));

  for (let i = 0; i < remainder; i++) {
    floors[remainders[i].idx] += 1;
  }
  return floors;
}
