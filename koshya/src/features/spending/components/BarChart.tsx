import React, { useState, useMemo, useEffect, useRef } from 'react';
import {
  View,
  StyleSheet,
  LayoutChangeEvent,
} from 'react-native';
import { Canvas, Path, Rect, Skia } from '@shopify/react-native-skia';
import { Gesture, GestureDetector } from 'react-native-gesture-handler';
import Animated, {
  useSharedValue,
  useDerivedValue,
  withTiming,
  useReducedMotion,
  runOnJS,
} from 'react-native-reanimated';
import * as Haptics from 'expo-haptics';
import {
  colors,
  space,
  componentSizes,
  duration,
  easeOut,
} from '../../../design/theme';
import { Text } from '../../../components/Text';
import { Money } from '../../../components/Money';
import { WeeklyBucket } from '../../../domain/spending';
import {
  todayLocal,
  monthKeyOf,
  daysInMonth,
  formatDayLabel,
  shortMonth,
} from '../../../utils/dates';

export interface BarChartProps {
  mode: 'daily' | 'weekly';
  monthKey: string;
  dailyAmounts: number[];
  weeklyBuckets: WeeklyBucket[];
  selectedIndex: number | null;
  onSelectIndex: (index: number | null) => void;
  monthTotalMinor: number;
}

export function BarChart({
  mode,
  monthKey,
  dailyAmounts,
  weeklyBuckets,
  selectedIndex,
  onSelectIndex,
  monthTotalMinor,
}: BarChartProps) {
  const [canvasWidth, setCanvasWidth] = useState(0);
  const reducedMotion = useReducedMotion();

  const progress = useSharedValue(0);
  const selectedIndexShared = useSharedValue<number>(selectedIndex ?? -1);

  // Sync selectedIndexShared when prop changes externally (e.g. cleared by filter)
  useEffect(() => {
    selectedIndexShared.value = selectedIndex ?? -1;
  }, [selectedIndex]);

  // Animate draw-in on mount and whenever month or mode changes
  useEffect(() => {
    progress.value = 0;
    if (reducedMotion) {
      progress.value = withTiming(1, { duration: duration.fast });
    } else {
      progress.value = withTiming(1, { duration: duration.slow, easing: easeOut });
    }
  }, [monthKey, mode, reducedMotion]);

  const onLayout = (e: LayoutChangeEvent) => {
    setCanvasWidth(e.nativeEvent.layout.width);
  };

  const isDaily = mode === 'daily';
  const today = todayLocal();
  const isCurrentMonth = monthKey === monthKeyOf(today);
  const todayDay = isCurrentMonth ? parseInt(today.split('-')[2], 10) : 31;
  const numDays = daysInMonth(monthKey);

  // Compute bar data & geometry
  const chartHeight = componentSizes.chartHeight;
  const plotHeight = chartHeight * 0.9;
  const barGap = componentSizes.chartBarGap;
  const barRadius = componentSizes.chartBarRadius;

  const { items, maxAmount, daysElapsed } = useMemo(() => {
    if (isDaily) {
      const amounts = dailyAmounts.slice(0, numDays);
      let max = 0;
      for (let i = 0; i < amounts.length; i++) {
        if (!isCurrentMonth || i + 1 <= todayDay) {
          if (amounts[i] > max) max = amounts[i];
        }
      }
      const elapsed = isCurrentMonth ? Math.min(todayDay, numDays) : numDays;
      return {
        items: amounts.map((amt, idx) => ({
          label: String(idx + 1),
          amount: amt,
          isFuture: isCurrentMonth && idx + 1 > todayDay,
          isStub: (!isCurrentMonth || idx + 1 <= todayDay) && amt === 0,
        })),
        maxAmount: Math.max(max, 1),
        daysElapsed: Math.max(elapsed, 1),
      };
    } else {
      let max = 0;
      for (const b of weeklyBuckets) {
        if (b.total > max) max = b.total;
      }
      return {
        items: weeklyBuckets.map((b) => ({
          label: b.label,
          amount: b.total,
          isFuture: false,
          isStub: b.total === 0,
        })),
        maxAmount: Math.max(max, 1),
        daysElapsed: isCurrentMonth ? Math.min(todayDay, numDays) : numDays,
      };
    }
  }, [isDaily, dailyAmounts, weeklyBuckets, numDays, isCurrentMonth, todayDay]);

  const numBars = items.length;
  const slotWidth = canvasWidth > 0 && numBars > 0 ? canvasWidth / numBars : 0;
  const barWidth = Math.max(2, slotWidth - barGap);

  // Precomputed geometry for Skia draw
  const barGeometries = useMemo(() => {
    if (canvasWidth === 0 || numBars === 0) return [];
    return items.map((item, idx) => {
      const x = idx * slotWidth + barGap / 2;
      const heightRatio = item.isFuture ? 0 : item.isStub ? 0 : item.amount / maxAmount;
      const targetHeight = Math.max(item.isStub ? 2 : 0, heightRatio * plotHeight);
      return {
        index: idx,
        x,
        width: barWidth,
        targetHeight,
        isStub: item.isStub,
        isFuture: item.isFuture,
      };
    });
  }, [items, canvasWidth, numBars, slotWidth, barWidth, maxAmount, plotHeight, barGap]);

  // Unselected bars Path (GPU accelerated, animated on UI thread)
  const unselectedPath = useDerivedValue(() => {
    const N = barGeometries.length;
    if (N === 0) return Skia.Path.Make();

    const builder = Skia.PathBuilder.Make();
    const p = progress.value;
    const currentSel = selectedIndexShared.value;

    for (let i = 0; i < N; i++) {
      if (i === currentSel) continue;
      const bar = barGeometries[i];
      if (bar.isFuture) continue;

      let barProgress = p;
      if (!reducedMotion) {
        const start = (i / N) * 0.4;
        barProgress = Math.min(Math.max((p - start) / 0.6, 0), 1);
      }

      const h = bar.isStub ? 2 : Math.max(2, bar.targetHeight * barProgress);
      const y = chartHeight - h;
      const r = Math.min(barRadius, h / 2);
      builder.addRRect(Skia.RRectXY(Skia.XYWHRect(bar.x, y, bar.width, h), r, r));
    }
    return builder.build();
  }, [barGeometries, reducedMotion]);

  // Selected bar Path (plain white, NOT brass)
  const selectedPath = useDerivedValue(() => {
    const currentSel = selectedIndexShared.value;
    if (currentSel < 0 || currentSel >= barGeometries.length) return Skia.Path.Make();

    const bar = barGeometries[currentSel];
    if (bar.isFuture) return Skia.Path.Make();

    const builder = Skia.PathBuilder.Make();
    const h = bar.isStub ? 2 : Math.max(2, bar.targetHeight * progress.value);
    const y = chartHeight - h;
    const r = Math.min(barRadius, h / 2);
    builder.addRRect(Skia.RRectXY(Skia.XYWHRect(bar.x, y, bar.width, h), r, r));
    return builder.build();
  }, [barGeometries]);

  // Worklet touch handler
  const handleTouch = (touchX: number, isTap: boolean) => {
    'worklet';
    if (slotWidth <= 0 || numBars === 0) return;
    const idx = Math.floor(touchX / slotWidth);

    if (idx >= 0 && idx < numBars && !barGeometries[idx]?.isFuture) {
      if (isTap && selectedIndexShared.value === idx) {
        // Tapping active bar clears selection
        selectedIndexShared.value = -1;
        runOnJS(notifySelectionChange)(null);
      } else if (selectedIndexShared.value !== idx) {
        selectedIndexShared.value = idx;
        runOnJS(notifySelectionChange)(idx);
      }
    } else if (isTap) {
      // Tap on empty space or future day clears selection
      if (selectedIndexShared.value !== -1) {
        selectedIndexShared.value = -1;
        runOnJS(notifySelectionChange)(null);
      }
    }
  };

  const notifySelectionChange = (newIdx: number | null) => {
    Haptics.selectionAsync();
    onSelectIndex(newIdx);
  };

  const panGesture = Gesture.Pan()
    .onBegin((e) => {
      'worklet';
      handleTouch(e.x, false);
    })
    .onUpdate((e) => {
      'worklet';
      handleTouch(e.x, false);
    });

  const tapGesture = Gesture.Tap().onEnd((e) => {
    'worklet';
    handleTouch(e.x, true);
  });

  const gesture = Gesture.Exclusive(panGesture, tapGesture);

  // Readout display data
  let readoutLabel = 'Daily average';
  let readoutAmountMinor = Math.round(monthTotalMinor / daysElapsed);

  if (monthTotalMinor === 0) {
    readoutLabel = 'No spending recorded';
    readoutAmountMinor = 0;
  } else if (selectedIndex !== null && selectedIndex >= 0 && selectedIndex < items.length) {
    if (isDaily) {
      const dayNum = selectedIndex + 1;
      const dayStr = String(dayNum).padStart(2, '0');
      const dateStr = `${monthKey}-${dayStr}`;
      readoutLabel = formatDayLabel(dateStr);
      readoutAmountMinor = dailyAmounts[selectedIndex] ?? 0;
    } else {
      const bucket = weeklyBuckets[selectedIndex];
      if (bucket) {
        readoutLabel = `${bucket.startDay}-${bucket.endDay} ${shortMonth(monthKey)}`;
        readoutAmountMinor = bucket.total;
      }
    }
  }

  // Accessibility summary
  const accessibleSummary = useMemo(() => {
    return `${isDaily ? 'Daily' : 'Weekly'} spending chart for ${monthKey}. Total spent ₹${Math.round(
      monthTotalMinor / 100
    )}. Swipe up or down to inspect intervals.`;
  }, [isDaily, monthKey, monthTotalMinor]);

  const handleAccessibilityAction = (event: { nativeEvent: { actionName: string } }) => {
    if (numBars === 0) return;
    const current = selectedIndex ?? 0;
    if (event.nativeEvent.actionName === 'increment') {
      const next = Math.min(numBars - 1, current + 1);
      onSelectIndex(next);
      Haptics.selectionAsync();
    } else if (event.nativeEvent.actionName === 'decrement') {
      const prev = Math.max(0, current - 1);
      onSelectIndex(prev);
      Haptics.selectionAsync();
    }
  };

  return (
    <View style={styles.container}>
      {/* Readout line above chart */}
      <View style={styles.readoutRow}>
        <Text variant="label" color="text2">
          {readoutLabel}
        </Text>
        {monthTotalMinor > 0 ? (
          <Money minor={readoutAmountMinor} size="body" tone="neutral" />
        ) : null}
      </View>

      {/* Chart Canvas & Touch Interaction */}
      <View
        onLayout={onLayout}
        accessible
        accessibilityRole="adjustable"
        accessibilityLabel={accessibleSummary}
        accessibilityActions={[
          { name: 'increment', label: 'Next interval' },
          { name: 'decrement', label: 'Previous interval' },
        ]}
        onAccessibilityAction={handleAccessibilityAction}
        style={styles.chartWrapper}
      >
        <GestureDetector gesture={gesture}>
          <View style={{ width: '100%', height: chartHeight }}>
            {canvasWidth > 0 && (
              <Canvas style={{ width: canvasWidth, height: chartHeight }}>
                {/* 1px Baseline */}
                <Rect
                  x={0}
                  y={chartHeight - 1}
                  width={canvasWidth}
                  height={1}
                  color={colors.chartBaseline}
                />
                {/* Staggered unselected bars */}
                <Path path={unselectedPath} color={colors.chartBar} />
                {/* Highlighted selected bar (white) */}
                <Path path={selectedPath} color={colors.chartBarSelected} />
              </Canvas>
            )}
          </View>
        </GestureDetector>

        {/* X-axis labels below baseline */}
        <View style={styles.xLabelsRow}>
          {isDaily
            ? [1, 8, 15, 22, 29].map((day) => {
                if (day > numDays) return null;
                const left = (day - 0.5) * slotWidth - 10;
                return (
                  <View key={day} style={[styles.xLabelDaily, { left }]}>
                    <Text variant="caption" color="text3">
                      {day}
                    </Text>
                  </View>
                );
              })
            : weeklyBuckets.map((bucket, idx) => {
                const center = (idx + 0.5) * slotWidth - 18;
                return (
                  <View key={bucket.label} style={[styles.xLabelWeekly, { left: center }]}>
                    <Text variant="caption" color="text3">
                      {bucket.label}
                    </Text>
                  </View>
                );
              })}
        </View>
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    marginVertical: space.md,
  },
  readoutRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: space.sm,
    minHeight: 24,
  },
  chartWrapper: {
    width: '100%',
  },
  xLabelsRow: {
    height: componentSizes.chartLabelHeight,
    width: '100%',
    position: 'relative',
    marginTop: space.xs,
  },
  xLabelDaily: {
    position: 'absolute',
    width: 20,
    alignItems: 'center',
  },
  xLabelWeekly: {
    position: 'absolute',
    width: 36,
    alignItems: 'center',
  },
});
