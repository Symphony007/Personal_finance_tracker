import React from 'react';
import { Pressable, StyleSheet, StyleProp, ViewStyle } from 'react-native';
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withTiming,
  useReducedMotion,
} from 'react-native-reanimated';
import * as Haptics from '../utils/haptics';
import {
  colors,
  duration,
  easeOut,
  pressScale,
  componentSizes,
} from '../design/theme';
import { Icon } from './icons/Icon';

export interface AddButtonProps {
  onPress?: () => void;
  style?: StyleProp<ViewStyle>;
}

const AnimatedPressable = Animated.createAnimatedComponent(Pressable);

export function AddButton({ onPress, style }: AddButtonProps) {
  const scale = useSharedValue(1);
  const reducedMotion = useReducedMotion();

  const handlePressIn = () => {
    if (!reducedMotion) {
      scale.value = withTiming(pressScale, {
        duration: duration.fast,
        easing: easeOut,
      });
    }
  };

  const handlePressOut = () => {
    if (!reducedMotion) {
      scale.value = withTiming(1, {
        duration: duration.fast,
        easing: easeOut,
      });
    }
  };

  const handlePress = () => {
    Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
    onPress?.();
  };

  const animatedStyle = useAnimatedStyle(() => ({
    transform: [{ scale: scale.value }],
  }));

  return (
    <AnimatedPressable
      onPress={handlePress}
      onPressIn={handlePressIn}
      onPressOut={handlePressOut}
      accessibilityRole="button"
      accessibilityLabel="Add entry"
      style={[styles.button, animatedStyle, style]}
    >
      <Icon
        name="plus"
        size={componentSizes.iconSize.add}
        color="accentText"
        weight="regular"
      />
    </AnimatedPressable>
  );
}

const styles = StyleSheet.create({
  button: {
    width: componentSizes.addButtonSize,
    height: componentSizes.addButtonSize,
    borderRadius: componentSizes.addButtonSize / 2, // 28
    backgroundColor: colors.accent,
    alignItems: 'center',
    justifyContent: 'center',
  },
});
