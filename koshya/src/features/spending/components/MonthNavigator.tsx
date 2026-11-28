import React from 'react';
import { View, Pressable, StyleSheet } from 'react-native';
import Animated from 'react-native-reanimated';
import * as Haptics from '../../../utils/haptics';
import { colors, space, minTouch, componentSizes, usePressScale } from '../../../design/theme';
import { Text } from '../../../components/Text';
import { Icon } from '../../../components/icons/Icon';
import { monthLabel } from '../../../utils/dates';

export interface MonthNavigatorProps {
  monthKey: string;
  onPrev: () => void;
  onNext: () => void;
  canPrev: boolean;
  canNext: boolean;
}

const AnimatedPressable = Animated.createAnimatedComponent(Pressable);

function ChevronButton({
  icon,
  onPress,
  disabled,
  accessibilityLabel,
}: {
  icon: 'caret-left' | 'caret-right';
  onPress: () => void;
  disabled: boolean;
  accessibilityLabel: string;
}) {
  const { animatedStyle, handlePressIn, handlePressOut } = usePressScale(0.92);

  return (
    <AnimatedPressable
      onPress={onPress}
      onPressIn={!disabled ? handlePressIn : undefined}
      onPressOut={!disabled ? handlePressOut : undefined}
      disabled={disabled}
      accessibilityRole="button"
      accessibilityLabel={accessibilityLabel}
      accessibilityState={{ disabled }}
      style={[styles.chevronButton, animatedStyle]}
    >
      <Icon
        name={icon}
        size={componentSizes.iconSize.control}
        color={disabled ? 'text3' : 'text1'}
        weight="regular"
      />
    </AnimatedPressable>
  );
}

export function MonthNavigator({
  monthKey,
  onPrev,
  onNext,
  canPrev,
  canNext,
}: MonthNavigatorProps) {
  const handlePrev = () => {
    if (!canPrev) return;
    Haptics.selectionAsync();
    onPrev();
  };

  const handleNext = () => {
    if (!canNext) return;
    Haptics.selectionAsync();
    onNext();
  };

  const label = monthLabel(monthKey);

  return (
    <View style={styles.container}>
      <Text variant="heading" color="text1" numberOfLines={1} style={styles.monthLabel}>
        {label}
      </Text>

      <View style={styles.buttonsRow}>
        <ChevronButton
          icon="caret-left"
          onPress={handlePrev}
          disabled={!canPrev}
          accessibilityLabel="Previous month"
        />

        <ChevronButton
          icon="caret-right"
          onPress={handleNext}
          disabled={!canNext}
          accessibilityLabel="Next month"
        />
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: space.sm,
  },
  monthLabel: {
    flex: 1,
  },
  buttonsRow: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  chevronButton: {
    width: minTouch,
    height: minTouch,
    alignItems: 'center',
    justifyContent: 'center',
  },
  buttonPressed: {
    opacity: 0.5,
  },
});
