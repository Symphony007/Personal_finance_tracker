import React, { useState, useMemo } from 'react';
import { View, Pressable, StyleSheet } from 'react-native';
import Animated from 'react-native-reanimated';
import * as Haptics from '../utils/haptics';
import {
  colors,
  space,
  radius,
  componentSizes,
  usePressScale,
} from '../design/theme';
import { Text } from './Text';
import { Icon } from './icons/Icon';
import {
  monthKeyOf,
  todayLocal,
  addMonths,
  daysInMonth,
  monthLabel,
  compareMonthKeys,
} from '../utils/dates';

export interface CalendarPickerProps {
  selectedDate: string; // 'YYYY-MM-DD'
  onSelectDate: (date: string) => void;
}

const WEEKDAYS = ['S', 'M', 'T', 'W', 'T', 'F', 'S'] as const;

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

export function CalendarPicker({ selectedDate, onSelectDate }: CalendarPickerProps) {
  const today = todayLocal();
  const currentMonthKey = monthKeyOf(today);
  const earliestMonthKey = addMonths(currentMonthKey, -24); // 24 months back max

  const [calendarMonth, setCalendarMonth] = useState<string>(() => monthKeyOf(selectedDate));

  const canPrev = compareMonthKeys(calendarMonth, earliestMonthKey) > 0;
  const canNext = compareMonthKeys(calendarMonth, currentMonthKey) < 0;

  const handlePrev = () => {
    if (!canPrev) return;
    Haptics.selectionAsync();
    setCalendarMonth((prev) => addMonths(prev, -1));
  };

  const handleNext = () => {
    if (!canNext) return;
    Haptics.selectionAsync();
    setCalendarMonth((prev) => addMonths(prev, 1));
  };

  const handleSelect = (dateStr: string) => {
    Haptics.selectionAsync();
    onSelectDate(dateStr);
  };

  const handleSelectToday = () => {
    setCalendarMonth(currentMonthKey);
    handleSelect(today);
  };

  const handleSelectYesterday = () => {
    const [y, m, d] = today.split('-').map(Number);
    const yest = new Date(y, m - 1, d - 1);
    const yestStr = `${yest.getFullYear()}-${String(yest.getMonth() + 1).padStart(2, '0')}-${String(yest.getDate()).padStart(2, '0')}`;
    setCalendarMonth(monthKeyOf(yestStr));
    handleSelect(yestStr);
  };

  const gridDays = useMemo(() => {
    const [yearStr, monthStr] = calendarMonth.split('-');
    const y = parseInt(yearStr, 10);
    const m = parseInt(monthStr, 10);
    const firstDayOfWeek = new Date(y, m - 1, 1).getDay(); // 0 is Sunday
    const numDays = daysInMonth(calendarMonth);

    const cells: (number | null)[] = [];
    for (let i = 0; i < firstDayOfWeek; i++) {
      cells.push(null);
    }
    for (let d = 1; d <= numDays; d++) {
      cells.push(d);
    }
    while (cells.length < 42) {
      cells.push(null);
    }
    return cells;
  }, [calendarMonth]);

  return (
    <View style={styles.container}>
      {/* Quick Action Buttons */}
      <View style={styles.quickActionsRow}>
        <Pressable
          onPress={handleSelectToday}
          style={({ pressed }) => [styles.quickAction, pressed && styles.quickActionPressed]}
          accessibilityRole="button"
          accessibilityLabel="Select today"
        >
          <Text variant="label" color="text1">
            Today
          </Text>
        </Pressable>
        <Pressable
          onPress={handleSelectYesterday}
          style={({ pressed }) => [styles.quickAction, pressed && styles.quickActionPressed]}
          accessibilityRole="button"
          accessibilityLabel="Select yesterday"
        >
          <Text variant="label" color="text2">
            Yesterday
          </Text>
        </Pressable>
      </View>

      {/* Month Header */}
      <View style={styles.monthHeader}>
        <Text variant="heading" color="text1" style={styles.monthTitle}>
          {monthLabel(calendarMonth)}
        </Text>
        <View style={styles.chevronsRow}>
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

      {/* Weekday Row */}
      <View style={styles.weekdayRow}>
        {WEEKDAYS.map((day, idx) => (
          <View key={idx} style={styles.weekdayCell}>
            <Text variant="caption" color="text3">
              {day}
            </Text>
          </View>
        ))}
      </View>

      {/* 6-Row Day Grid */}
      <View style={styles.grid}>
        {gridDays.map((dayNum, idx) => {
          if (dayNum === null) {
            return <View key={idx} style={styles.dayCell} />;
          }

          const dayStr = String(dayNum).padStart(2, '0');
          const dateStr = `${calendarMonth}-${dayStr}`;
          const isFuture = dateStr > today;
          const isSelected = dateStr === selectedDate;
          const isToday = dateStr === today;

          return (
            <View key={idx} style={styles.dayCell}>
              <Pressable
                onPress={() => !isFuture && handleSelect(dateStr)}
                disabled={isFuture}
                style={[
                  styles.dayButton,
                  isSelected && styles.dayButtonSelected,
                  isToday && !isSelected && styles.dayButtonToday,
                ]}
                accessibilityRole="button"
                accessibilityLabel={`${dayNum} ${monthLabel(calendarMonth)}`}
              >
                <Text
                  variant="body"
                  color={isFuture ? 'text3' : isSelected ? 'text1' : 'text1'}
                  tabular
                >
                  {dayNum}
                </Text>
              </Pressable>
            </View>
          );
        })}
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    width: '100%',
    paddingVertical: space.xs,
  },
  quickActionsRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: space.sm,
    marginBottom: space.xs,
  },
  quickAction: {
    paddingHorizontal: space.md,
    paddingVertical: space.xs,
    borderRadius: radius.pill,
    backgroundColor: colors.surface2,
  },
  quickActionPressed: {
    opacity: 0.7,
  },
  monthHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: space.xs,
  },
  monthTitle: {
    flex: 1,
  },
  chevronsRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: space.xs,
  },
  chevronButton: {
    width: 36,
    height: 36,
    alignItems: 'center',
    justifyContent: 'center',
    borderRadius: radius.pill,
  },
  weekdayRow: {
    flexDirection: 'row',
    marginBottom: space.xs,
  },
  weekdayCell: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    height: 24,
  },
  grid: {
    flexDirection: 'row',
    flexWrap: 'wrap',
  },
  dayCell: {
    width: '14.2857%', // 100% / 7
    height: 32,
    alignItems: 'center',
    justifyContent: 'center',
    marginVertical: 1,
  },
  dayButton: {
    width: 30,
    height: 30,
    borderRadius: radius.pill,
    alignItems: 'center',
    justifyContent: 'center',
  },
  dayButtonSelected: {
    backgroundColor: colors.surface3,
  },
  dayButtonToday: {
    borderWidth: 1,
    borderColor: colors.text1,
  },
});
