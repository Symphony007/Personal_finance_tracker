import React from 'react';
import {
  Pressable,
  View,
  StyleSheet,
  StyleProp,
  ViewStyle,
} from 'react-native';
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withTiming,
  useReducedMotion,
} from 'react-native-reanimated';
import * as Haptics from '../utils/haptics';
import {
  colors,
  radius,
  duration,
  easeOut,
  pressScale,
  componentSizes,
  minTouch,
} from '../design/theme';
import { Text } from './Text';

export interface AvatarProps {
  name?: string;
  size?: 'small' | 'large';
  onPress?: () => void;
  style?: StyleProp<ViewStyle>;
  accessibilityLabel?: string;
}

const AnimatedPressable = Animated.createAnimatedComponent(Pressable);

export function Avatar({
  name,
  size = 'small',
  onPress,
  style,
  accessibilityLabel,
}: AvatarProps) {
  const scale = useSharedValue(1);
  const reducedMotion = useReducedMotion();

  const isSmall = size === 'small';
  const diameter = isSmall ? componentSizes.avatarSmall : componentSizes.avatarLarge;
  const initial = (name && name.trim().length > 0 ? name.trim().charAt(0) : 'K').toUpperCase();

  const handlePressIn = () => {
    if (!onPress) return;
    if (!reducedMotion) {
      scale.value = withTiming(pressScale, {
        duration: duration.fast,
        easing: easeOut,
      });
    }
  };

  const handlePressOut = () => {
    if (!onPress) return;
    if (!reducedMotion) {
      scale.value = withTiming(1, {
        duration: duration.fast,
        easing: easeOut,
      });
    }
  };

  const handlePress = () => {
    if (!onPress) return;
    Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
    onPress();
  };

  const animatedStyle = useAnimatedStyle(() => ({
    transform: [{ scale: scale.value }],
  }));

  const hitSlop = isSmall
    ? {
        top: (minTouch - diameter) / 2,
        bottom: (minTouch - diameter) / 2,
        left: (minTouch - diameter) / 2,
        right: (minTouch - diameter) / 2,
      }
    : undefined;

  const content = (
    <View
      style={[
        styles.circle,
        {
          width: diameter,
          height: diameter,
          borderRadius: diameter / 2,
        },
        style,
      ]}
    >
      <Text
        variant={isSmall ? 'label' : 'heading'}
        color="text1"
        style={styles.initialText}
      >
        {initial}
      </Text>
    </View>
  );

  if (onPress) {
    return (
      <AnimatedPressable
        onPress={handlePress}
        onPressIn={handlePressIn}
        onPressOut={handlePressOut}
        hitSlop={hitSlop}
        accessibilityRole="button"
        accessibilityLabel={accessibilityLabel ?? `Profile, user ${initial}`}
        style={animatedStyle}
      >
        {content}
      </AnimatedPressable>
    );
  }

  return content;
}

const styles = StyleSheet.create({
  circle: {
    backgroundColor: colors.surface2,
    borderWidth: 1,
    borderColor: colors.lineStrong,
    alignItems: 'center',
    justifyContent: 'center',
  },
  initialText: {
    textAlign: 'center',
    includeFontPadding: false,
  },
});
