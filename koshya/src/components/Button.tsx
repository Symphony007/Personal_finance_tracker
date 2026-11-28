import React, { useEffect } from 'react';
import { Pressable, StyleProp, ViewStyle, StyleSheet } from 'react-native';
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withTiming,
  withRepeat,
  withSequence,
  useReducedMotion,
} from 'react-native-reanimated';
import * as Haptics from '../utils/haptics';
import {
  colors,
  space,
  radius,
  duration,
  easeOut,
  pressScale,
  componentSizes,
} from '../design/theme';
import { Text } from './Text';

export type ButtonVariant = 'primary' | 'secondary' | 'ghost';

export interface ButtonProps {
  label: string;
  variant?: ButtonVariant;
  onPress?: () => void;
  disabled?: boolean;
  loading?: boolean;
  loadingLabel?: string;
  style?: StyleProp<ViewStyle>;
  accessibilityLabel?: string;
}

const AnimatedPressable = Animated.createAnimatedComponent(Pressable);

export function Button({
  label,
  variant = 'primary',
  onPress,
  disabled = false,
  loading = false,
  loadingLabel,
  style,
  accessibilityLabel,
}: ButtonProps) {
  const scale = useSharedValue(1);
  const loadingOpacity = useSharedValue(1);
  const reducedMotion = useReducedMotion();

  const isInteractive = !disabled && !loading;

  useEffect(() => {
    if (loading && !reducedMotion) {
      loadingOpacity.value = withRepeat(
        withSequence(
          withTiming(0.5, { duration: duration.base, easing: easeOut }),
          withTiming(1, { duration: duration.base, easing: easeOut })
        ),
        -1,
        true
      );
    } else {
      loadingOpacity.value = 1;
    }
  }, [loading, reducedMotion]);

  const handlePressIn = () => {
    if (!isInteractive) return;
    if (!reducedMotion) {
      scale.value = withTiming(pressScale, {
        duration: duration.fast,
        easing: easeOut,
      });
    }
  };

  const handlePressOut = () => {
    if (!isInteractive) return;
    if (!reducedMotion) {
      scale.value = withTiming(1, {
        duration: duration.fast,
        easing: easeOut,
      });
    }
  };

  const handlePress = () => {
    if (!isInteractive) return;
    Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
    onPress?.();
  };

  const animatedStyle = useAnimatedStyle(() => ({
    transform: [{ scale: scale.value }],
  }));

  const animatedLabelStyle = useAnimatedStyle(() => ({
    opacity: loadingOpacity.value,
  }));

  // A3: Disabled button is surface2 fill, text3 label across all variants
  const bgStyle = disabled
    ? { backgroundColor: colors.surface2 }
    : variant === 'primary'
    ? { backgroundColor: colors.accent }
    : variant === 'secondary'
    ? { backgroundColor: colors.surface2 }
    : { backgroundColor: colors.transparent };

  const textColor = disabled
    ? 'text3'
    : variant === 'primary'
    ? 'accentText'
    : variant === 'secondary'
    ? 'text1'
    : 'text2';

  const displayedText = loading && loadingLabel ? loadingLabel : label;

  return (
    <AnimatedPressable
      onPress={handlePress}
      onPressIn={handlePressIn}
      onPressOut={handlePressOut}
      disabled={!isInteractive}
      accessibilityRole="button"
      accessibilityLabel={accessibilityLabel ?? displayedText}
      accessibilityState={{ disabled: !isInteractive, busy: loading }}
      style={[
        styles.base,
        bgStyle,
        animatedStyle,
        style,
      ]}
    >
      <Animated.View style={animatedLabelStyle}>
        <Text variant="label" color={textColor}>
          {displayedText}
        </Text>
      </Animated.View>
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
