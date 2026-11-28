import React, { useState, useMemo, useEffect, useRef, useCallback } from 'react';
import {
  View,
  StyleSheet,
  LayoutChangeEvent,
} from 'react-native';
import { Canvas, Rect, RoundedRect, Group } from '@shopify/react-native-skia';
import { Gesture, GestureDetector } from 'react-native-gesture-handler';
import Animated, {
  useSharedValue,
  useDerivedValue,
  useAnimatedStyle,
  withTiming,
  withSpring,
  withDelay,
  useReducedMotion,
  runOnJS,
  useAnimatedReaction,
} from 'react-native-reanimated';
import * as Haptics from '../../../utils/haptics';
import { useDebugFlags } from '../../../dev/debugFlags';
import { breadcrumb } from '../../../dev/breadcrumbs';
import { usePagerProgress } from '../../../context/PagerProgressContext';
import {
  colors,
  space,
  radius,
  componentSizes,
  duration,
  easeOut,
  springBouncy,
  springSnappy,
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
import { formatMoney } from '../../../utils/money';
import { computeOutlierCapping } from '../../../utils/chartScaling';
import { useRenderLoopDetector } from '../../../utils/devUtils';
import { usePagerLock } from '../../../context/PagerLockContext';
import {
  ChartTooltip,
  ChartTooltipHandle,
  TOOLTIP_WIDTH,
  TOOLTIP_HEIGHT,
} from './ChartTooltip';

export interface BarChartProps {
  mode: 'daily' | 'weekly';
  monthKey: string;
  dailyAmounts: number[];
  weeklyBuckets: WeeklyBucket[];
  selectedIndex: number | null;
  onSelectIndex: (index: number | null) => void;
  monthTotalMinor: number;
  isFocused?: boolean;
  onScrubStart?: () => void;
  onScrubEnd?: () => void;
}

export function BarChart({
  mode,
  monthKey,
  dailyAmounts,
  weeklyBuckets,
  selectedIndex,
  onSelectIndex,
  monthTotalMinor,
  isFocused = true,
  onScrubStart,
  onScrubEnd,
}: BarChartProps) {
  useRenderLoopDetector('BarChart');
  const { lock, unlock } = usePagerLock();
  const { flags } = useDebugFlags();

  const [canvasWidth, setCanvasWidth] = useState(0);
  const reducedMotion = useReducedMotion();

  const progress = useSharedValue(0);
  const selectedIndexShared = useSharedValue<number>(
    selectedIndex !== null && selectedIndex !== undefined && selectedIndex >= 0 ? selectedIndex : -1
  );
  const scrubIndexShared = useSharedValue<number>(-1);
  const tooltipOpacity = useSharedValue<number>(0);
  const tooltipScale = useSharedValue<number>(0.85);
  const lastHapticIndex = useSharedValue<number>(-1);

  const dayLabelsShared = useSharedValue<string[]>([]);
  const amountTextsShared = useSharedValue<string[]>([]);
  const tooltipUpdateCountShared = useSharedValue<number>(0);
  const scrubTooltipEnabled = useSharedValue<boolean>(flags.scrubTooltip);
  const scrubHapticsEnabled = useSharedValue<boolean>(flags.scrubHaptics);

  const tooltipRef = useRef<ChartTooltipHandle>(null);

  useEffect(() => {
    scrubTooltipEnabled.value = flags.scrubTooltip;
    scrubHapticsEnabled.value = flags.scrubHaptics;
  }, [flags.scrubTooltip, flags.scrubHaptics]);

  const hasAnimatedRef = useRef<Record<string, boolean>>({});

  // Safety unlock on unmount
  useEffect(() => {
    return () => {
      unlock();
      onScrubEnd?.();
    };
  }, [unlock, onScrubEnd]);

  // Sync selectedIndexShared when prop changes externally or on month/mode change
  useEffect(() => {
    const validIdx =
      selectedIndex !== null && selectedIndex !== undefined && selectedIndex >= 0
        ? selectedIndex
        : -1;
    selectedIndexShared.value = validIdx;
    scrubIndexShared.value = -1;
    tooltipOpacity.value = 0;
  }, [selectedIndex, monthKey, mode]);

  const pagerProgress = usePagerProgress();
  const fallbackPagerProgress = useSharedValue(1);
  const activePagerProgress = pagerProgress ?? fallbackPagerProgress;

  // Replay bar grow animation every time Spending tab is focused
  useAnimatedReaction(
    () => {
      'worklet';
      const diff = Math.abs(activePagerProgress.value - 1);
      return Math.max(0, Math.min(1, 1 - diff));
    },
    (weight, previous) => {
      'worklet';
      if (!flags.barAnimation) {
        progress.value = 1;
        return;
      }
      if (weight < 0.05) {
        progress.value = 0;
      } else if (weight >= 0.5 && (previous === null || previous < 0.5)) {
        const allowSpring = flags.bouncyMotion && !reducedMotion;
        if (allowSpring) {
          progress.value = withSpring(1, springBouncy);
        } else {
          progress.value = withTiming(1, { duration: 120 });
        }
      }
    }
  );

  // Animate draw-in whenever month or mode changes while focused
  useEffect(() => {
    if (!flags.barAnimation) {
      progress.value = 1;
      return;
    }

    if (!isFocused) {
      return;
    }

    progress.value = 0;
    const allowSpring = flags.bouncyMotion && !reducedMotion;
    if (allowSpring) {
      progress.value = withSpring(1, springBouncy);
    } else {
      progress.value = withTiming(1, { duration: 120 });
    }
  }, [isFocused, monthKey, mode, reducedMotion, flags.barAnimation, flags.bouncyMotion]);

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

  const { items, maxAmount, daysElapsed, isAnyClipped } = useMemo(() => {
    if (isDaily) {
      const amounts = dailyAmounts.slice(0, numDays);
      const activeAmounts: number[] = [];
      for (let i = 0; i < amounts.length; i++) {
        if (!isCurrentMonth || i + 1 <= todayDay) {
          activeAmounts.push(amounts[i]);
        }
      }
      const capping = computeOutlierCapping(activeAmounts);
      const elapsed = isCurrentMonth ? Math.min(todayDay, numDays) : numDays;

      const barItems = amounts.map((amt, idx) => {
        const isFuture = isCurrentMonth && idx + 1 > todayDay;
        const isStub = (!isCurrentMonth || idx + 1 <= todayDay) && amt === 0;
        const isClipped = capping.isClipped && !isFuture && amt > capping.cap;
        const isToday = isCurrentMonth && idx + 1 === todayDay;
        return {
          label: String(idx + 1),
          amount: amt,
          isFuture,
          isStub,
          isClipped,
          isToday,
        };
      });

      return {
        items: barItems,
        maxAmount: capping.scaleMax,
        daysElapsed: Math.max(elapsed, 1),
        isAnyClipped: capping.isClipped,
      };
    } else {
      const totals = weeklyBuckets.map((b) => b.total);
      const capping = computeOutlierCapping(totals);

      const barItems = weeklyBuckets.map((b) => {
        const isStub = b.total === 0;
        const isClipped = capping.isClipped && b.total > capping.cap;
        const isToday = isCurrentMonth && todayDay >= b.startDay && todayDay <= b.endDay;
        return {
          label: b.label,
          amount: b.total,
          isFuture: false,
          isStub,
          isClipped,
          isToday,
        };
      });

      return {
        items: barItems,
        maxAmount: capping.scaleMax,
        daysElapsed: isCurrentMonth ? Math.min(todayDay, numDays) : numDays,
        isAnyClipped: capping.isClipped,
      };
    }
  }, [isDaily, dailyAmounts, weeklyBuckets, numDays, isCurrentMonth, todayDay]);

  const numBars = items.length;
  const slotWidth = canvasWidth > 0 && numBars > 0 ? canvasWidth / numBars : 0;
  const barWidth = Math.max(2, slotWidth - barGap);

  // Precompute geometry for Skia draw
  const barGeometries = useMemo(() => {
    if (canvasWidth === 0 || numBars === 0) return [];
    return items.map((item, idx) => {
      const x = idx * slotWidth + barGap / 2;
      const heightRatio = item.isFuture
        ? 0
        : item.isStub
        ? 0
        : item.isClipped
        ? 1
        : item.amount / maxAmount;
      const targetHeight = Math.max(item.isStub ? 2 : 0, heightRatio * plotHeight);
      const h = Math.max(2, targetHeight);
      const y = chartHeight - h;
      const r = Math.min(barRadius, h / 2);
      return {
        index: idx,
        x,
        y,
        width: barWidth,
        height: h,
        radius: r,
        isStub: item.isStub,
        isFuture: item.isFuture,
        isClipped: item.isClipped,
        isToday: item.isToday,
      };
    });
  }, [items, canvasWidth, numBars, slotWidth, barWidth, maxAmount, plotHeight, barGap, barRadius, chartHeight]);

  // Precompute labels, amount strings and maxValidIndex once per data/mode change
  const { precomputedDayLabels, precomputedAmountTexts, maxValidIndex } = useMemo(() => {
    const dayLabels: string[] = [];
    const amountTexts: string[] = [];
    let maxValid = 0;

    if (isDaily) {
      for (let i = 0; i < numBars; i++) {
        const dayNum = i + 1;
        const dayStr = String(dayNum).padStart(2, '0');
        const dateStr = `${monthKey}-${dayStr}`;
        dayLabels.push(formatDayLabel(dateStr));
        const amt = dailyAmounts[i] ?? 0;
        amountTexts.push(formatMoney(amt, 'INR', false));
        if (!isCurrentMonth || dayNum <= todayDay) {
          maxValid = i;
        }
      }
    } else {
      for (let i = 0; i < weeklyBuckets.length; i++) {
        const b = weeklyBuckets[i];
        dayLabels.push(`${b.startDay}-${b.endDay} ${shortMonth(monthKey)}`);
        amountTexts.push(formatMoney(b.total, 'INR', false));
        maxValid = i;
      }
    }

    return {
      precomputedDayLabels: dayLabels,
      precomputedAmountTexts: amountTexts,
      maxValidIndex: maxValid,
    };
  }, [isDaily, numBars, monthKey, dailyAmounts, weeklyBuckets, isCurrentMonth, todayDay]);

  useEffect(() => {
    dayLabelsShared.value = precomputedDayLabels;
    amountTextsShared.value = precomputedAmountTexts;
  }, [precomputedDayLabels, precomputedAmountTexts]);

  // Transform for grow-in from baseline (no dependencies array)
  const transform = useDerivedValue(() => [
    { scaleY: progress.value },
  ]);

  // Derived values for UI-thread highlighted bar during scrub
  const selectedBarX = useDerivedValue(() => {
    const idx = scrubIndexShared.value >= 0 ? scrubIndexShared.value : selectedIndexShared.value;
    if (idx >= 0 && idx < barGeometries.length && !barGeometries[idx]?.isFuture) {
      return barGeometries[idx].x;
    }
    return 0;
  });

  const selectedBarY = useDerivedValue(() => {
    const idx = scrubIndexShared.value >= 0 ? scrubIndexShared.value : selectedIndexShared.value;
    if (idx >= 0 && idx < barGeometries.length && !barGeometries[idx]?.isFuture) {
      return barGeometries[idx].y;
    }
    return 0;
  });

  const selectedBarWidth = useDerivedValue(() => {
    const idx = scrubIndexShared.value >= 0 ? scrubIndexShared.value : selectedIndexShared.value;
    if (idx >= 0 && idx < barGeometries.length && !barGeometries[idx]?.isFuture) {
      return barGeometries[idx].width;
    }
    return 0;
  });

  const selectedBarHeight = useDerivedValue(() => {
    const idx = scrubIndexShared.value >= 0 ? scrubIndexShared.value : selectedIndexShared.value;
    if (idx >= 0 && idx < barGeometries.length && !barGeometries[idx]?.isFuture) {
      return barGeometries[idx].height;
    }
    return 0;
  });

  const selectedBarRadius = useDerivedValue(() => {
    const idx = scrubIndexShared.value >= 0 ? scrubIndexShared.value : selectedIndexShared.value;
    if (idx >= 0 && idx < barGeometries.length && !barGeometries[idx]?.isFuture) {
      return barGeometries[idx].radius;
    }
    return 0;
  });

  const selectedBarOpacity = useDerivedValue(() => {
    const scrubIdx = scrubIndexShared.value;
    const selectedIdx = selectedIndexShared.value;
    const activeIdx = scrubIdx >= 0 ? scrubIdx : selectedIdx;
    if (activeIdx < 0 || activeIdx >= barGeometries.length) {
      return 0;
    }
    if (barGeometries[activeIdx]?.isFuture) {
      return 0;
    }
    return 1;
  });

  // Derived values for 2px break cut across clipped bar during scrub
  const activeBreakX = useDerivedValue(() => selectedBarX.value - 0.5);
  const activeBreakY = useDerivedValue(() => selectedBarY.value + 6);
  const activeBreakWidth = useDerivedValue(() => selectedBarWidth.value + 1);
  const activeBreakOpacity = useDerivedValue(() => {
    const scrubIdx = scrubIndexShared.value;
    const selectedIdx = selectedIndexShared.value;
    const activeIdx = scrubIdx >= 0 ? scrubIdx : selectedIdx;
    if (
      activeIdx >= 0 &&
      activeIdx < barGeometries.length &&
      barGeometries[activeIdx]?.isClipped
    ) {
      return 1;
    }
    return 0;
  });

  // Animated styles and props for Tooltip
  const tooltipAnimatedStyle = useAnimatedStyle(() => {
    const idx = scrubIndexShared.value;
    let tx = 0;
    let ty = 0;

    if (idx >= 0 && idx < barGeometries.length && !barGeometries[idx]?.isFuture) {
      const bar = barGeometries[idx];
      const xCenter = bar.x + bar.width / 2;
      const rawX = xCenter - TOOLTIP_WIDTH / 2;
      tx = Math.max(0, Math.min(canvasWidth - TOOLTIP_WIDTH, rawX));
      ty = Math.max(0, bar.y - TOOLTIP_HEIGHT - 8);
    }

    return {
      opacity: tooltipOpacity.value,
      transform: [
        { translateX: tx },
        { translateY: ty },
        { scale: tooltipScale.value },
      ],
    };
  });

  const updateTooltipContent = useCallback(
    (idx: number) => {
      try {
        breadcrumb('before tooltip text update');
        if (!flags.scrubTooltipText || idx < 0 || idx >= numBars) {
          tooltipRef.current?.setContent('', '');
          breadcrumb('after tooltip text update');
          return;
        }
        const label = precomputedDayLabels[idx] ?? '';
        const amount = precomputedAmountTexts[idx] ?? '';
        tooltipRef.current?.setContent(label, amount);
        breadcrumb('after tooltip text update');
      } catch (err) {
        console.warn('[BarChart] Error updating tooltip content:', err);
      }
    },
    [flags.scrubTooltipText, numBars, precomputedDayLabels, precomputedAmountTexts]
  );

  const triggerHaptic = useCallback(() => {
    try {
      breadcrumb('before haptics');
      Haptics.selectionAsync().catch(() => {});
      breadcrumb('after haptics');
    } catch (err) {
      console.warn('[BarChart] Error triggering haptic:', err);
    }
  }, []);

  const handleScrubStart = useCallback(() => {
    try {
      breadcrumb('before gesture activation');
      if (flags.scrubPagerLock) {
        breadcrumb('before pager lock');
        lock();
        breadcrumb('after pager lock');
      }
      if (flags.scrubListLock) {
        breadcrumb('before list scroll lock');
        onScrubStart?.();
        breadcrumb('after list scroll lock');
      }
      if (flags.scrubHaptics) {
        breadcrumb('before haptics');
        Haptics.selectionAsync().catch(() => {});
        breadcrumb('after haptics');
      }
      breadcrumb('after gesture activation');
    } catch (err) {
      console.warn('[BarChart] Error in handleScrubStart:', err);
    }
  }, [flags.scrubPagerLock, flags.scrubListLock, flags.scrubHaptics, lock, onScrubStart]);

  const handleScrubEnd = useCallback(
    (commitIdx: number) => {
      try {
        breadcrumb('before scrub end');
        if (flags.scrubPagerLock) {
          breadcrumb('before pager unlock');
          unlock();
          breadcrumb('after pager unlock');
        }
        if (flags.scrubListLock) {
          breadcrumb('before list unlock');
          onScrubEnd?.();
          breadcrumb('after list unlock');
        }
        breadcrumb('before commitSelection');
        if (commitIdx >= 0) {
          selectedIndexShared.value = commitIdx;
          onSelectIndex(commitIdx);
        } else {
          selectedIndexShared.value = -1;
          onSelectIndex(null);
        }
        breadcrumb('after commitSelection');
        breadcrumb('after scrub end');
      } catch (err) {
        console.warn('[BarChart] Error in handleScrubEnd:', err);
      }
    },
    [flags.scrubPagerLock, flags.scrubListLock, unlock, onScrubEnd, onSelectIndex, selectedIndexShared]
  );

  const ensureUnlocked = useCallback(() => {
    try {
      if (flags.scrubPagerLock) {
        breadcrumb('before pager unlock');
        unlock();
        breadcrumb('after pager unlock');
      }
    } catch (err) {
      console.warn('[BarChart] Error unlocking pager:', err);
    }
    try {
      if (flags.scrubListLock) {
        breadcrumb('before list unlock');
        onScrubEnd?.();
        breadcrumb('after list unlock');
      }
    } catch (err) {
      console.warn('[BarChart] Error unlocking list:', err);
    }
  }, [flags.scrubPagerLock, flags.scrubListLock, unlock, onScrubEnd]);

  // Safety unlock on unmount
  useEffect(() => {
    return () => {
      ensureUnlocked();
    };
  }, [ensureUnlocked]);

  const updateScrubTouch = (touchX: number) => {
    'worklet';
    if (slotWidth <= 0 || numBars === 0) return;
    const rawIdx = Math.floor(touchX / slotWidth);

    let targetIdx = rawIdx;
    if (rawIdx >= numBars) {
      targetIdx = maxValidIndex;
    } else if (rawIdx < 0) {
      targetIdx = 0;
    }

    if (targetIdx >= 0 && targetIdx < numBars && !barGeometries[targetIdx]?.isFuture) {
      if (scrubIndexShared.value !== targetIdx) {
        runOnJS(breadcrumb)('before bar highlight update');
        scrubIndexShared.value = targetIdx;
        runOnJS(breadcrumb)('after bar highlight update');

        // Bridged setter only called when index changes (max ~10/sec)
        runOnJS(updateTooltipContent)(targetIdx);

        if (scrubHapticsEnabled.value && lastHapticIndex.value !== targetIdx) {
          lastHapticIndex.value = targetIdx;
          runOnJS(triggerHaptic)();
        }
      }
      if (scrubTooltipEnabled.value) {
        runOnJS(breadcrumb)('before tooltip show');
        tooltipOpacity.value = withTiming(1, { duration: duration.fast });
        tooltipScale.value = withSpring(1, springSnappy);
        runOnJS(breadcrumb)('after tooltip show');
      }
    } else {
      scrubIndexShared.value = -1;
      runOnJS(breadcrumb)('before tooltip hide');
      tooltipOpacity.value = withTiming(0, { duration: duration.fast });
      tooltipScale.value = 0.85;
      runOnJS(breadcrumb)('after tooltip hide');
      runOnJS(updateTooltipContent)(-1);
    }
  };

  const panGesture = Gesture.Pan()
    .enabled(flags.scrubEnabled)
    .activateAfterLongPress(150)
    .onStart((e) => {
      'worklet';
      tooltipScale.value = 0.85;
      runOnJS(handleScrubStart)();
      updateScrubTouch(e.x);
    })
    .onUpdate((e) => {
      'worklet';
      updateScrubTouch(e.x);
    })
    .onEnd(() => {
      'worklet';
      runOnJS(breadcrumb)('before tooltip hide');
      tooltipOpacity.value = withDelay(600, withTiming(0, { duration: duration.fast }));
      tooltipScale.value = withDelay(600, withTiming(0.85, { duration: duration.fast }));
      runOnJS(breadcrumb)('after tooltip hide');
      runOnJS(handleScrubEnd)(scrubIndexShared.value);
    })
    .onFinalize((success) => {
      'worklet';
      if (!success) {
        runOnJS(breadcrumb)('before tooltip hide');
        tooltipOpacity.value = withTiming(0, { duration: duration.fast });
        tooltipScale.value = 0.85;
        runOnJS(breadcrumb)('after tooltip hide');
        runOnJS(handleScrubEnd)(-1);
      }
      runOnJS(ensureUnlocked)();
    });

  const notifySelectionChange = useCallback(
    (newIdx: number | null) => {
      try {
        if (flags.scrubHaptics) {
          breadcrumb('before haptics');
          Haptics.selectionAsync().catch(() => {});
          breadcrumb('after haptics');
        }
        breadcrumb('before commitSelection');
        onSelectIndex(newIdx);
        breadcrumb('after commitSelection');
      } catch (err) {
        console.warn('[BarChart] Error in notifySelectionChange:', err);
      }
    },
    [flags.scrubHaptics, onSelectIndex]
  );

  const tapGesture = Gesture.Tap().onEnd((e) => {
    'worklet';
    if (slotWidth <= 0 || numBars === 0) return;
    const idx = Math.floor(e.x / slotWidth);
    if (idx >= 0 && idx < numBars && !barGeometries[idx]?.isFuture) {
      if (selectedIndexShared.value === idx) {
        selectedIndexShared.value = -1;
        runOnJS(notifySelectionChange)(null);
      } else {
        selectedIndexShared.value = idx;
        runOnJS(notifySelectionChange)(idx);
      }
    } else {
      if (selectedIndexShared.value !== -1) {
        selectedIndexShared.value = -1;
        runOnJS(notifySelectionChange)(null);
      }
    }
  });

  const gesture = Gesture.Race(panGesture, tapGesture);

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
            {canvasWidth > 0 &&
              (flags.skiaChart ? (
                <Canvas style={{ width: canvasWidth, height: chartHeight }}>
                  {/* 1px Baseline */}
                  <Rect
                    x={0}
                    y={chartHeight - 1}
                    width={canvasWidth}
                    height={1}
                    color={colors.chartBaseline}
                  />
                  {/* GPU-accelerated group scaling from baseline */}
                  <Group origin={{ x: 0, y: chartHeight }} transform={transform}>
                    {barGeometries.map((bar) => {
                      if (bar.isFuture) return null;
                      const isSelected =
                        selectedIndex !== null &&
                        selectedIndex >= 0 &&
                        selectedIndex === bar.index;
                      const barColor = isSelected
                        ? colors.chartBarSelected
                        : bar.isToday
                        ? colors.accent
                        : colors.chartBar;
                      return (
                        <React.Fragment key={bar.index}>
                          <RoundedRect
                            x={bar.x}
                            y={bar.y}
                            width={bar.width}
                            height={bar.height}
                            r={bar.radius}
                            color={barColor}
                          />
                          {bar.isClipped && (
                            <Rect
                              x={bar.x - 0.5}
                              y={bar.y + 6}
                              width={bar.width + 1}
                              height={2}
                              color={colors.bg}
                            />
                          )}
                        </React.Fragment>
                      );
                    })}
                    {/* UI-thread active bar highlight during scrub */}
                    <Group opacity={selectedBarOpacity}>
                      <RoundedRect
                        x={selectedBarX}
                        y={selectedBarY}
                        width={selectedBarWidth}
                        height={selectedBarHeight}
                        r={selectedBarRadius}
                        color={colors.chartBarSelected}
                      />
                      <Group opacity={activeBreakOpacity}>
                        <Rect
                          x={activeBreakX}
                          y={activeBreakY}
                          width={activeBreakWidth}
                          height={2}
                          color={colors.bg}
                        />
                      </Group>
                    </Group>
                  </Group>
                </Canvas>
              ) : (
                <View style={{ width: canvasWidth, height: chartHeight }} />
              ))}

            {/* Floating tooltip following scrub finger */}
            <ChartTooltip
              ref={tooltipRef}
              animatedStyle={tooltipAnimatedStyle}
              enabled={flags.scrubTooltip}
            />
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

        {/* Caption when any bar is clipped */}
        {isAnyClipped && (
          <View style={styles.clippedCaptionWrapper}>
            <Text variant="caption" color="text3">
              Tallest bars are shortened
            </Text>
          </View>
        )}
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
  clippedCaptionWrapper: {
    alignItems: 'center',
    marginTop: space.xs,
  },
});
