/**
 * Outlier clipping logic for Koshya bar chart.
 *
 * Rules:
 * - From the non-zero bar values compute median.
 * - If there are at least 5 non-zero bars, cap = 3 * median.
 * - If max <= cap * 1.2, do not clip and scale to max as before.
 * - Otherwise scale the plot to cap and mark any bar above cap as clipped.
 * - If fewer than 5 non-zero bars, no clipping.
 */

export interface ChartScaleResult {
  isClipped: boolean;
  scaleMax: number;
  cap: number;
  clippedIndices: Set<number>;
}

export function computeOutlierCapping(values: number[]): ChartScaleResult {
  const nonZero = values.filter((v) => v > 0);
  if (nonZero.length < 5) {
    const max = Math.max(...values, 1);
    return {
      isClipped: false,
      scaleMax: max,
      cap: max,
      clippedIndices: new Set(),
    };
  }

  const sorted = [...nonZero].sort((a, b) => a - b);
  const mid = Math.floor(sorted.length / 2);
  const median =
    sorted.length % 2 === 0 ? (sorted[mid - 1] + sorted[mid]) / 2 : sorted[mid];

  const cap = 3 * median;
  const max = sorted[sorted.length - 1] ?? 1;

  if (max <= cap * 1.2) {
    return {
      isClipped: false,
      scaleMax: max,
      cap,
      clippedIndices: new Set(),
    };
  }

  const clippedIndices = new Set<number>();
  for (let i = 0; i < values.length; i++) {
    if (values[i] > cap) {
      clippedIndices.add(i);
    }
  }

  return {
    isClipped: clippedIndices.size > 0,
    scaleMax: cap,
    cap,
    clippedIndices,
  };
}
