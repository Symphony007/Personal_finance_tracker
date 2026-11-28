import { useRef } from 'react';

/**
 * Dev-only helper to detect runaway render loops (> 30 renders / second).
 */
export function useRenderLoopDetector(componentName: string) {
  if (!__DEV__) return;
  const countRef = useRef(0);
  const startTimeRef = useRef(Date.now());

  countRef.current += 1;
  const now = Date.now();
  if (now - startTimeRef.current >= 1000) {
    if (countRef.current > 30) {
      console.warn(
        `[RenderLoopDetector] ${componentName} rendered ${countRef.current} times in the last second!`
      );
    }
    countRef.current = 0;
    startTimeRef.current = now;
  }
}
