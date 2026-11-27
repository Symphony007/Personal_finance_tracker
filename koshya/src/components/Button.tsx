import React from 'react';
import { Pressable, StyleProp, ViewStyle, StyleSheet } from 'react-native';
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withTiming,
  useReducedMotion,
} from 'react-native-reanimated';
import * as Haptics from 'expo-haptics';
import {
  colors,
  space,
  radius,
  type,
  duration,
  easeOut,
  pressScale,
  disabledOpacity,
  componentSizes,
} from '../design/theme';
import { Text } from './Text';

export type ButtonVariant = 'primary' | 'secondary' | 'ghost';

export interface ButtonProps {
  label: string;
  variant?: ButtonVariant;
  onPress?: () => void;
  disabled?: boolean;
  style?: StyleProp<ViewStyle>;
  accessibilityLabel?: string;
}

const AnimatedPressable = Animated.createAnimatedComponent(Pressable);

export function Button({
  label,
  variant = 'primary',
  onPress,
  disabled = false,
  style,
  accessibilityLabel,
}: ButtonProps) {
  const scale = useSharedValue(1);
  const reducedMotion = useReducedMotion();

  const handlePressIn = () => {
    if (disabled) return;
    if (!reducedMotion) {
      scale.value = withTiming(pressScale, {
        duration: duration.fast,
        easing: easeOut,
      });
    }
  };

  const handlePressOut = () => {
    if (disabled) return;
    if (!reducedMotion) {
      scale.value = withTiming(1, {
        duration: duration.fast,
        easing: easeOut,
      });
    }
  };

  const handlePress = () => {
    if (disabled) return;
    Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
    onPress?.();
  };

  const animatedStyle = useAnimatedStyle(() => ({
    transform: [{ scale: scale.value }],
  }));

  const bgStyle =
    variant === 'primary'
      ? { backgroundColor: colors.accent }
      : variant === 'secondary'
      ? { backgroundColor: colors.surface2 }
      : { backgroundColor: colors.transparent };

  const textColor =
    variant === 'primary' ? 'accentText' : variant === 'secondary' ? 'text1' : 'text2';

  return (
    <AnimatedPressable
      onPress={handlePress}
      onPressIn={handlePressIn}
      onPressOut={handlePressOut}
      disabled={disabled}
      accessibilityRole="button"
      accessibilityLabel={accessibilityLabel ?? label}
      accessibilityState={{ disabled }}
      style={[
        styles.base,
        bgStyle,
        disabled && { opacity: disabledOpacity },
        animatedStyle,
        style,
      ]}
    >
      <Text variant="label" color={textColor}>
        {label}
      </Text>
    </AnimatedPressable>
  );
}

const styles = StyleSheet.create({
  base: {
    height: componentSizes.buttonHeight,
    borderRadius: radius.row,
    alignItems: 'center',
    justifyContent: 'center',
    paddingHorizontal: space.lg,
  },
});
