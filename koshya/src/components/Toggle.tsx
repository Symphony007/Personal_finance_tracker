import React, { useEffect, useRef } from 'react';
import {
  Pressable,
  View,
  StyleSheet,
} from 'react-native';
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withTiming,
  withSpring,
  withSequence,
  useReducedMotion,
} from 'react-native-reanimated';
import * as Haptics from '../utils/haptics';
import {
  colors,
  radius,
  duration,
  easeOut,
  springSnappy,
  springBouncy,
  componentSizes,
  minTouch,
} from '../design/theme';
import { useDebugFlags } from '../dev/debugFlags';

export interface ToggleProps {
  value: boolean;
  onValueChange: (val: boolean) => void;
  accessibilityLabel?: string;
}

export function Toggle({
  value,
  onValueChange,
  accessibilityLabel,
}: ToggleProps) {
  const reducedMotion = useReducedMotion();
  const isFirstRender = useRef(true);

  let bouncyEnabled = true;
  try {
    const { flags } = useDebugFlags();
    bouncyEnabled = flags.bouncyMotion;
  } catch {
    // Default to true
  }

  const allowSpring = bouncyEnabled && !reducedMotion;

  // Travel distance: track width (44) - 2 * padding (3) - thumb diameter (20) = 18px
  const travelDistance = componentSizes.toggleTrackWidth - componentSizes.toggleTrackHeight;

  const translateX = useSharedValue(value ? travelDistance : 0);
  const scaleX = useSharedValue(1);
  const activeTrackOpacity = useSharedValue(value ? 1 : 0);

  useEffect(() => {
    const targetX = value ? travelDistance : 0;
    const targetOpacity = value ? 1 : 0;

    if (isFirstRender.current) {
      isFirstRender.current = false;
      translateX.value = targetX;
      scaleX.value = 1;
      activeTrackOpacity.value = targetOpacity;
      return;
    }

    if (!allowSpring) {
      translateX.value = withTiming(targetX, { duration: 120 });
      scaleX.value = 1;
      activeTrackOpacity.value = withTiming(targetOpacity, { duration: 120 });
    } else {
      translateX.value = withSpring(targetX, springSnappy);
      // Thumb stretches while in motion: 1 -> 1.2 -> 1
      scaleX.value = withSequence(
        withTiming(1.2, { duration: 60 }),
        withSpring(1.0, springBouncy)
      );
      activeTrackOpacity.value = withTiming(targetOpacity, {
        duration: duration.fast,
        easing: easeOut,
      });
    }
  }, [value, allowSpring, travelDistance, translateX, scaleX, activeTrackOpacity]);

  const handlePress = () => {
    Haptics.selectionAsync();
    onValueChange(!value);
  };

  const animatedThumbStyle = useAnimatedStyle(() => ({
    transform: [
      { translateX: translateX.value },
      { scaleX: scaleX.value },
    ],
  }));

  const animatedActiveTrackStyle = useAnimatedStyle(() => ({
    opacity: activeTrackOpacity.value,
  }));

  return (
    <Pressable
      onPress={handlePress}
      accessibilityRole="switch"
      accessibilityState={{ checked: value }}
      accessibilityLabel={accessibilityLabel}
      style={styles.touchTarget}
    >
      <View style={styles.trackBase}>
        {/* Active track layer that cross-fades opacity (no color animation) */}
        <Animated.View style={[styles.trackActive, animatedActiveTrackStyle]} />

        {/* Sliding & stretching thumb */}
        <Animated.View style={[styles.thumb, animatedThumbStyle]} />
      </View>
    </Pressable>
  );
}

const styles = StyleSheet.create({
  touchTarget: {
    minWidth: minTouch,
    minHeight: minTouch,
    alignItems: 'center',
    justifyContent: 'center',
  },
  trackBase: {
    width: componentSizes.toggleTrackWidth,
    height: componentSizes.toggleTrackHeight,
    borderRadius: radius.pill,
    backgroundColor: colors.surface3,
    justifyContent: 'center',
    overflow: 'hidden',
  },
  trackActive: {
    ...StyleSheet.absoluteFill,
    backgroundColor: colors.accent,
  },
  thumb: {
    position: 'absolute',
    left: (componentSizes.toggleTrackHeight - componentSizes.toggleThumb) / 2, // 3px
    width: componentSizes.toggleThumb,
    height: componentSizes.toggleThumb,
    borderRadius: radius.pill,
    backgroundColor: colors.text1,
  },
});
