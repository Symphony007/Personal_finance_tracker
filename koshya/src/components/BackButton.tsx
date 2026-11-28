import React from 'react';
import { Pressable, StyleSheet, StyleProp, ViewStyle } from 'react-native';
import Animated from 'react-native-reanimated';
import { useRouter } from 'expo-router';
import * as Haptics from '@/utils/haptics';
import { colors, componentSizes, usePressScale } from '@/design/theme';
import { Icon } from './icons/Icon';

export interface BackButtonProps {
  onPress?: () => void;
  style?: StyleProp<ViewStyle>;
}

const AnimatedPressable = Animated.createAnimatedComponent(Pressable);

export function BackButton({ onPress, style }: BackButtonProps) {
  const router = useRouter();
  const { animatedStyle, handlePressIn, handlePressOut } = usePressScale(0.94);

  const handlePress = () => {
    Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
    if (onPress) {
      onPress();
    } else {
      router.back();
    }
  };

  return (
    <AnimatedPressable
      onPress={handlePress}
      onPressIn={handlePressIn}
      onPressOut={handlePressOut}
      hitSlop={8}
      accessibilityRole="button"
      accessibilityLabel="Go back"
      style={[styles.button, animatedStyle, style]}
    >
      <Icon
        name="caret-left"
        size={componentSizes.iconSize.control}
        color="text1"
        weight="regular"
      />
    </AnimatedPressable>
  );
}

const styles = StyleSheet.create({
  button: {
    width: 40,
    height: 40,
    borderRadius: 20,
    backgroundColor: colors.surface2,
    borderWidth: 1,
    borderColor: colors.line,
    alignItems: 'center',
    justifyContent: 'center',
  },
});
