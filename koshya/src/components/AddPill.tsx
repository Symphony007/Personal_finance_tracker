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
  space,
  radius,
  duration,
  easeOut,
  pressScale,
  componentSizes,
} from '../design/theme';
import { Text } from './Text';

export interface AddPillProps {
  onPress?: () => void;
  style?: StyleProp<ViewStyle>;
}

const AnimatedPressable = Animated.createAnimatedComponent(Pressable);

export function AddPill({ onPress, style }: AddPillProps) {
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
      accessibilityLabel="Add"
      style={[styles.pill, animatedStyle, style]}
    >
      <View style={styles.plusContainer}>
        {/* Horizontal bar */}
        <View style={styles.plusHorizontal} />
        {/* Vertical bar */}
        <View style={styles.plusVertical} />
      </View>
      <Text variant="label" color="accentText" style={styles.label}>
        Add
      </Text>
    </AnimatedPressable>
  );
}

const styles = StyleSheet.create({
  pill: {
    height: componentSizes.addPillHeight,
    borderRadius: radius.pill,
    backgroundColor: colors.accent,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
    paddingHorizontal: space.lg,
  },
  plusContainer: {
    width: componentSizes.addPillPlusWidth,
    height: componentSizes.addPillPlusWidth,
    alignItems: 'center',
    justifyContent: 'center',
    marginRight: space.xs,
  },
  plusHorizontal: {
    position: 'absolute',
    width: componentSizes.addPillPlusWidth,
    height: componentSizes.addPillPlusHeight,
    backgroundColor: colors.accentText,
    borderRadius: 1,
  },
  plusVertical: {
    position: 'absolute',
    width: componentSizes.addPillPlusHeight,
    height: componentSizes.addPillPlusWidth,
    backgroundColor: colors.accentText,
    borderRadius: 1,
  },
  label: {
    marginLeft: space.xs,
  },
});
