import React from 'react';
import { View, Pressable, StyleSheet, StyleProp, ViewStyle } from 'react-native';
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
      <View style={styles.plusContainer}>
        {/* Horizontal bar: 20px wide, 2px stroke */}
        <View style={styles.plusHorizontal} />
        {/* Vertical bar: 2px wide, 20px tall */}
        <View style={styles.plusVertical} />
      </View>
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
  plusContainer: {
    width: componentSizes.addButtonPlusSize,
    height: componentSizes.addButtonPlusSize,
    alignItems: 'center',
    justifyContent: 'center',
  },
  plusHorizontal: {
    position: 'absolute',
    width: componentSizes.addButtonPlusSize,
    height: componentSizes.addButtonPlusStroke,
    backgroundColor: colors.accentText,
    borderRadius: 1,
  },
  plusVertical: {
    position: 'absolute',
    width: componentSizes.addButtonPlusStroke,
    height: componentSizes.addButtonPlusSize,
    backgroundColor: colors.accentText,
    borderRadius: 1,
  },
});
