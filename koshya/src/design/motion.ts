import { useCallback, useEffect } from 'react';
import {
  Easing,
  useSharedValue,
  useAnimatedStyle,
  withSpring,
  withTiming,
  useReducedMotion,
  WithSpringConfig,
  FadeInDown,
  ReduceMotion,
  useAnimatedReaction,
  SharedValue,
} from 'react-native-reanimated';
import { useBouncyMotion } from '../dev/flagStore';
import { usePagerProgress } from '../context/PagerProgressContext';

export const duration = { fast: 120, base: 220, slow: 360 } as const;
export const splashHold = 1400;
export const easeOut = Easing.out(Easing.cubic);
export const spring = { damping: 20, stiffness: 220, mass: 1 } as const;
export const pressScale = 0.98;
export const disabledOpacity = 0.4;

/**
 * Spring presets for bouncy motion system
 */
export const springBouncy: WithSpringConfig = {
  damping: 11,
  stiffness: 220,
  mass: 0.9,
};

export const springSnappy: WithSpringConfig = {
  damping: 16,
  stiffness: 320,
  mass: 0.8,
};

export const springSoft: WithSpringConfig = {
  damping: 18,
  stiffness: 140,
  mass: 1,
};

/**
 * Hook for bouncy press scale animation.
 * Falls back to 120ms timing when bouncyMotion flag is disabled or reduceMotion is active.
 */
export function usePressScale(targetScale: number = 0.94) {
  const scale = useSharedValue(1);
  const reducedMotion = useReducedMotion();
  const bouncyEnabled = useBouncyMotion();

  const isBouncy = bouncyEnabled && !reducedMotion;

  const handlePressIn = useCallback(() => {
    if (isBouncy) {
      scale.value = withSpring(targetScale, springSnappy);
    } else {
      scale.value = withTiming(targetScale, { duration: 120 });
    }
  }, [isBouncy, targetScale, scale]);

  const handlePressOut = useCallback(() => {
    if (isBouncy) {
      scale.value = withSpring(1, springBouncy);
    } else {
      scale.value = withTiming(1, { duration: 120 });
    }
  }, [isBouncy, scale]);

  const animatedStyle = useAnimatedStyle(() => ({
    transform: [{ scale: scale.value }],
  }));

  return {
    scale,
    animatedStyle,
    handlePressIn,
    handlePressOut,
    isBouncy,
    pressProps: {
      onPressIn: handlePressIn,
      onPressOut: handlePressOut,
    },
  };
}

/**
 * Creates spring entrance animation for Auth and Welcome wrapper views.
 * Translates up by 12px with opacity 0 -> 1, staggered up to 6 elements with springSnappy.
 */
export function createSpringEntrance(index: number = 0) {
  const delay = Math.min(index, 5) * 40;
  return FadeInDown.withInitialValues({
    transform: [{ translateY: 12 }],
    opacity: 0,
  })
    .springify()
    .damping(16)
    .stiffness(320)
    .mass(0.8)
    .delay(delay)
    .reduceMotion(ReduceMotion.System);
}

/**
 * Derived animated style for staggered entrance item at `index`.
 * p = clamp(enter * count - index * step, 0, 1)
 * translateY = (1 - p) * 14, scale = 0.98 + 0.02 * p, opacity = 0.5 + 0.5 * p.
 */
export function useEntranceStyle(
  enter: SharedValue<number>,
  index: number,
  count: number = 5,
  step: number = 0.8
) {
  return useAnimatedStyle(() => {
    'worklet';
    const rawP = enter.value * count - index * step;
    const p = Math.max(0, Math.min(1, rawP));
    return {
      opacity: 0.5 + 0.5 * p,
      transform: [
        { translateY: (1 - p) * 14 },
        { scale: 0.98 + 0.02 * p },
      ],
    };
  });
}

/**
 * Replays entrance bounce every time a tab is visited.
 * Observes the pager's progress shared value on the UI thread.
 * When weight < 0.05 (page is off-screen): resets enter shared value to 0.
 * When weight crosses above 0.5 (page becomes active): animates enter to 1 with springBouncy.
 */
export function useFocusEntrance(
  pageIndex: number,
  count: number = 5,
  step: number = 0.8
) {
  const pagerProgress = usePagerProgress();
  const fallbackProgress = useSharedValue(pageIndex);
  const activeProgress = pagerProgress ?? fallbackProgress;

  const reducedMotion = useReducedMotion();
  const bouncyEnabled = useBouncyMotion();
  const allowSpring = bouncyEnabled && !reducedMotion;

  const enter = useSharedValue(pageIndex === 0 ? 1 : 0);

  useAnimatedReaction(
    () => {
      'worklet';
      const diff = Math.abs(activeProgress.value - pageIndex);
      return Math.max(0, Math.min(1, 1 - diff));
    },
    (weight, previous) => {
      'worklet';
      if (weight < 0.05) {
        enter.value = 0;
      } else if (weight >= 0.5 && (previous === null || previous < 0.5)) {
        if (allowSpring) {
          enter.value = withSpring(1, springBouncy);
        } else {
          enter.value = 1;
        }
      }
    }
  );

  useEffect(() => {
    if (pageIndex === 0) {
      if (allowSpring) {
        enter.value = 0;
        enter.value = withSpring(1, springBouncy);
      } else {
        enter.value = 1;
      }
    }
  }, [allowSpring, pageIndex]);

  const style0 = useEntranceStyle(enter, 0, count, step);
  const style1 = useEntranceStyle(enter, 1, count, step);
  const style2 = useEntranceStyle(enter, 2, count, step);
  const style3 = useEntranceStyle(enter, 3, count, step);
  const style4 = useEntranceStyle(enter, 4, count, step);
  const style5 = useEntranceStyle(enter, 5, count, step);

  return {
    enter,
    styles: [style0, style1, style2, style3, style4, style5],
  };
}
