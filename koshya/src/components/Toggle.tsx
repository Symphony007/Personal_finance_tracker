import React, { useEffect } from 'react';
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
  useReducedMotion,
} from 'react-native-reanimated';
import * as Haptics from '../utils/haptics';
import {
  colors,
  radius,
  duration,
  easeOut,
  spring,
  componentSizes,
  minTouch,
} from '../design/theme';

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

  // Travel distance: track width (44) - 2 * padding (3) - thumb diameter (20) = 18px
  const travelDistance = componentSizes.toggleTrackWidth - componentSizes.toggleTrackHeight;

  const translateX = useSharedValue(value ? travelDistance : 0);
  const activeTrackOpacity = useSharedValue(value ? 1 : 0);

  useEffect(() => {
    const targetX = value ? travelDistance : 0;
    const targetOpacity = value ? 1 : 0;

    if (reducedMotion) {
      translateX.value = targetX;
      activeTrackOpacity.value = targetOpacity;
    } else {
      translateX.value = withSpring(targetX, spring);
      activeTrackOpacity.value = withTiming(targetOpacity, {
        duration: duration.fast,
        easing: easeOut,
      });
    }
  }, [value, reducedMotion]);

  const handlePress = () => {
    Haptics.selectionAsync();
    onValueChange(!value);
  };

  const animatedThumbStyle = useAnimatedStyle(() => ({
    transform: [{ translateX: translateX.value }],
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

        {/* Sliding thumb */}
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
