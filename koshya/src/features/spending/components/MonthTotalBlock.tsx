import React, { useEffect, useRef } from 'react';
import { View, StyleSheet } from 'react-native';
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withSpring,
  withTiming,
  withDelay,
  useReducedMotion,
} from 'react-native-reanimated';
import { colors, space, springBouncy } from '../../../design/theme';
import { useDebugFlags } from '../../../dev/debugFlags';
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

  let bouncyEnabled = true;
  try {
    const { flags } = useDebugFlags();
    bouncyEnabled = flags.bouncyMotion;
  } catch {
    // Default to true
  }

  const allowSpring = bouncyEnabled && !reducedMotion;

  const totalOpacity = useSharedValue(1);
  const totalTranslateX = useSharedValue(0);

  const deltaOpacity = useSharedValue(1);
  const deltaTranslateX = useSharedValue(0);

  useEffect(() => {
    if (prevMonthKeyRef.current !== monthKey) {
      prevMonthKeyRef.current = monthKey;

      if (reducedMotion || navDirection === 'none') {
        totalOpacity.value = 1;
        totalTranslateX.value = 0;
        deltaOpacity.value = 1;
        deltaTranslateX.value = 0;
      } else {
        const initialShift = navDirection === 'next' ? 8 : -8;
        totalOpacity.value = 0;
        totalTranslateX.value = initialShift;
        deltaOpacity.value = 0;
        deltaTranslateX.value = initialShift;

        if (allowSpring) {
          totalOpacity.value = withTiming(1, { duration: 160 });
          totalTranslateX.value = withSpring(0, springBouncy);

          // Delta line staggers with 40ms delay
          deltaOpacity.value = withDelay(40, withTiming(1, { duration: 160 }));
          deltaTranslateX.value = withDelay(40, withSpring(0, springBouncy));
        } else {
          totalOpacity.value = withTiming(1, { duration: 120 });
          totalTranslateX.value = withTiming(0, { duration: 120 });
          deltaOpacity.value = withTiming(1, { duration: 120 });
          deltaTranslateX.value = withTiming(0, { duration: 120 });
        }
      }
    }
  }, [monthKey, navDirection, reducedMotion, allowSpring, totalOpacity, totalTranslateX, deltaOpacity, deltaTranslateX]);

  const totalAnimatedStyle = useAnimatedStyle(() => ({
    opacity: totalOpacity.value,
    transform: [{ translateX: totalTranslateX.value }],
  }));

  const deltaAnimatedStyle = useAnimatedStyle(() => ({
    opacity: deltaOpacity.value,
    transform: [{ translateX: deltaTranslateX.value }],
  }));

  const prevMName = shortMonth(addMonths(monthKey, -1));
  const isCurrentMonth = monthKey === monthKeyOf(todayLocal());
  const captionText = isCurrentMonth
    ? 'spent this month'
    : `spent in ${fullMonthName(monthKey)}`;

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
    <View style={styles.container}>
      <Animated.View style={totalAnimatedStyle}>
        <Money
          minor={spentTotalMinor}
          size="hero"
          tone="neutral"
          hideZeroFraction={false}
        />
        <Text variant="body" color="text2" style={styles.spentCaption}>
          {captionText}
        </Text>
      </Animated.View>

      {deltaElement ? (
        <Animated.View style={[styles.deltaWrapper, deltaAnimatedStyle]}>
          {deltaElement}
        </Animated.View>
      ) : null}
    </View>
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
