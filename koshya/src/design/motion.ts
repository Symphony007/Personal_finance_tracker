import { useCallback } from 'react';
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
} from 'react-native-reanimated';
import { useDebugFlags } from '../dev/debugFlags';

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

  let bouncyEnabled = true;
  try {
    const { flags } = useDebugFlags();
    bouncyEnabled = flags.bouncyMotion;
  } catch {
    // If used outside DebugFlagsProvider, default to true
  }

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
