import React, { useEffect, useRef } from 'react';
import { View, StyleSheet } from 'react-native';
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withTiming,
  useReducedMotion,
} from 'react-native-reanimated';
import { colors, space, duration, easeOut } from '../../../design/theme';
import { Text } from '../../../components/Text';
import { Money } from '../../../components/Money';
import {
  shortMonth,
  addMonths,
  fullMonthName,
  todayLocal,
  monthKeyOf,
} from '../../../utils/dates';
import { monthDeltaPercent } from '../../../domain/spending';

export interface MonthTotalBlockProps {
  monthKey: string;
  spentTotalMinor: number;
  previousMonthTotalMinor: number;
  navDirection?: 'prev' | 'next' | 'none';
}

export function MonthTotalBlock({
  monthKey,
  spentTotalMinor,
  previousMonthTotalMinor,
  navDirection = 'none',
}: MonthTotalBlockProps) {
  const reducedMotion = useReducedMotion();
  const prevMonthKeyRef = useRef(monthKey);

  const opacity = useSharedValue(1);
  const translateX = useSharedValue(0);

  useEffect(() => {
    if (prevMonthKeyRef.current !== monthKey) {
      prevMonthKeyRef.current = monthKey;

      if (reducedMotion || navDirection === 'none') {
        opacity.value = 1;
        translateX.value = 0;
      } else {
        // Shift by at most 8px in the direction of navigation
        const initialShift = navDirection === 'next' ? 8 : -8;
        opacity.value = 0;
        translateX.value = initialShift;

        opacity.value = withTiming(1, { duration: duration.base, easing: easeOut });
        translateX.value = withTiming(0, { duration: duration.base, easing: easeOut });
      }
    }
  }, [monthKey, navDirection, reducedMotion]);

  const animatedStyle = useAnimatedStyle(() => ({
    opacity: opacity.value,
    transform: [{ translateX: translateX.value }],
  }));

  const mName = shortMonth(monthKey);
  const prevMName = shortMonth(addMonths(monthKey, -1));

  const isCurrentMonth = monthKey === monthKeyOf(todayLocal());
  const captionText = isCurrentMonth
    ? 'spent this month'
    : `spent in ${fullMonthName(monthKey)}`;

  // Delta line calculation
  const delta = monthDeltaPercent(spentTotalMinor, previousMonthTotalMinor);

  let deltaElement: React.ReactNode = null;
  if (previousMonthTotalMinor > 0 && delta !== null) {
    if (Math.abs(delta) < 1) {
      deltaElement = (
        <Text variant="caption" color="text2">
          About the same as {prevMName}
        </Text>
      );
    } else if (delta < 0) {
      deltaElement = (
        <Text variant="caption" color="text2">
          <Text variant="caption" color="positive">
            {Math.abs(delta)}%
          </Text>{' '}
          less than {prevMName}
        </Text>
      );
    } else {
      deltaElement = (
        <Text variant="caption" color="text2">
          <Text variant="caption" color="negative">
            {delta}%
          </Text>{' '}
          more than {prevMName}
        </Text>
      );
    }
  }

  return (
    <Animated.View style={[styles.container, animatedStyle]}>
      <Money
        minor={spentTotalMinor}
        size="hero"
        tone="neutral"
        hideZeroFraction={false}
      />
      <Text variant="body" color="text2" style={styles.spentCaption}>
        {captionText}
      </Text>
      {deltaElement ? <View style={styles.deltaWrapper}>{deltaElement}</View> : null}
    </Animated.View>
  );
}

const styles = StyleSheet.create({
  container: {
    paddingVertical: space.md,
  },
  spentCaption: {
    marginTop: space.xs,
  },
  deltaWrapper: {
    marginTop: space.xs,
  },
});
