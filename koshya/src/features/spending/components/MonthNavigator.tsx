import React from 'react';
import { View, Pressable, StyleSheet } from 'react-native';
import * as Haptics from '../../../utils/haptics';
import { colors, space, minTouch } from '../../../design/theme';
import { Text } from '../../../components/Text';
import { Chevron } from './Chevron';
import { monthLabel } from '../../../utils/dates';

export interface MonthNavigatorProps {
  monthKey: string;
  onPrev: () => void;
  onNext: () => void;
  canPrev: boolean;
  canNext: boolean;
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
        <Pressable
          onPress={handlePrev}
          disabled={!canPrev}
          accessibilityRole="button"
          accessibilityLabel="Previous month"
          accessibilityState={{ disabled: !canPrev }}
          style={({ pressed }) => [
            styles.chevronButton,
            pressed && canPrev && styles.buttonPressed,
          ]}
        >
          <Chevron
            direction="left"
            color={canPrev ? colors.text1 : colors.text3}
          />
        </Pressable>

        <Pressable
          onPress={handleNext}
          disabled={!canNext}
          accessibilityRole="button"
          accessibilityLabel="Next month"
          accessibilityState={{ disabled: !canNext }}
          style={({ pressed }) => [
            styles.chevronButton,
            pressed && canNext && styles.buttonPressed,
          ]}
        >
          <Chevron
            direction="right"
            color={canNext ? colors.text1 : colors.text3}
          />
        </Pressable>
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
