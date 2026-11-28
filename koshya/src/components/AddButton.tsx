import React, { useEffect } from 'react';
import { Pressable, StyleSheet, StyleProp, ViewStyle } from 'react-native';
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withSpring,
  withTiming,
  withDelay,
  useReducedMotion,
} from 'react-native-reanimated';
import * as Haptics from '../utils/haptics';
import {
  colors,
  componentSizes,
  springBouncy,
  usePressScale,
} from '../design/theme';
import { useDebugFlags } from '../dev/debugFlags';
import { Icon } from './icons/Icon';

export interface AddButtonProps {
  onPress?: () => void;
  style?: StyleProp<ViewStyle>;
}

const AnimatedPressable = Animated.createAnimatedComponent(Pressable);

export function AddButton({ onPress, style }: AddButtonProps) {
  const { animatedStyle: pressAnimatedStyle, handlePressIn, handlePressOut, isBouncy } = usePressScale(0.94);
  const entranceScale = useSharedValue(0);
  const rotation = useSharedValue(0);
  const reducedMotion = useReducedMotion();

  let bouncyEnabled = true;
  try {
    const { flags } = useDebugFlags();
    bouncyEnabled = flags.bouncyMotion;
  } catch {
    // Default to true
  }

  const allowSpring = bouncyEnabled && !reducedMotion;

  // Pop-in on mount: scale 0 to 1 with 150ms delay
  useEffect(() => {
    if (allowSpring) {
      entranceScale.value = withDelay(150, withSpring(1, springBouncy));
    } else {
      entranceScale.value = withDelay(150, withTiming(1, { duration: 120 }));
    }
  }, [allowSpring, entranceScale]);

  const handlePress = () => {
    Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
    if (allowSpring) {
      rotation.value = withSpring(rotation.value + 90, springBouncy);
    }
    onPress?.();
  };

  const entranceAnimatedStyle = useAnimatedStyle(() => ({
    transform: [
      { scale: entranceScale.value },
      { rotate: `${rotation.value}deg` },
    ],
  }));

  return (
    <Animated.View style={entranceAnimatedStyle}>
      <AnimatedPressable
        onPress={handlePress}
        onPressIn={handlePressIn}
        onPressOut={handlePressOut}
        accessibilityRole="button"
        accessibilityLabel="Add entry"
        style={[styles.button, pressAnimatedStyle, style]}
      >
        <Icon
          name="plus"
          size={componentSizes.iconSize.add}
          color="accentText"
          weight="regular"
        />
      </AnimatedPressable>
    </Animated.View>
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
