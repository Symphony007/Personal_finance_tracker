import React, { useState, useEffect, useMemo } from 'react';
import {
  View,
  StyleSheet,
  LayoutChangeEvent,
  Pressable,
  GestureResponderEvent,
} from 'react-native';
import { useRouter } from 'expo-router';
import { Canvas, Rect, Group } from '@shopify/react-native-skia';
import {
  useSharedValue,
  useDerivedValue,
  withTiming,
  useReducedMotion,
} from 'react-native-reanimated';
import * as Haptics from '../../src/utils/haptics';
import {
  colors,
  space,
  radius,
  duration,
  easeOut,
} from '../../src/design/theme';
import { Screen } from '../../src/components/Screen';
import { Text } from '../../src/components/Text';
import { Button } from '../../src/components/Button';
import { Money } from '../../src/components/Money';
import { CHART_SAMPLE_DATA } from '../../src/mocks/gallery';
import { computeOutlierCapping } from '../../src/utils/chartScaling';

const CANVAS_HEIGHT = 200;
const MAX_BAR_HEIGHT = 160;

export default function ChartGallery() {
  const router = useRouter();
  const [selectedIndex, setSelectedIndex] = useState(5); // Default to a peak day
  const [canvasWidth, setCanvasWidth] = useState(0);

  const progress = useSharedValue(0);
  const reducedMotion = useReducedMotion();

  useEffect(() => {
    if (reducedMotion) {
      progress.value = 1;
    } else {
      progress.value = withTiming(1, {
        duration: duration.slow,
        easing: easeOut,
      });
    }
  }, [reducedMotion]);

  const onLayout = (e: LayoutChangeEvent) => {
    setCanvasWidth(e.nativeEvent.layout.width);
  };

  const handleTouch = (e: GestureResponderEvent) => {
    if (canvasWidth === 0) return;
    const x = e.nativeEvent.locationX;
    const slotWidth = canvasWidth / CHART_SAMPLE_DATA.length;
    const clickedIndex = Math.floor(x / slotWidth);
    if (
      clickedIndex >= 0 &&
      clickedIndex < CHART_SAMPLE_DATA.length &&
      clickedIndex !== selectedIndex
    ) {
      Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
      setSelectedIndex(clickedIndex);
    }
  };

  // Group transform for grow-in animation from baseline
  const transform = useDerivedValue(() => [
    { scaleY: progress.value },
  ]);

  const selectedItem = CHART_SAMPLE_DATA[selectedIndex] ?? CHART_SAMPLE_DATA[0];

  const devChecks = useMemo(() => {
    // 1. Even data: no clipping
    const evenData = [1000, 1200, 1100, 1300, 1150, 1250];
    const r1 = computeOutlierCapping(evenData);
    const pass1 = !r1.isClipped;

    // 2. 1 huge bar: clipping
    const outlierData = [1000, 1200, 1100, 1300, 1150, 20000];
    const r2 = computeOutlierCapping(outlierData);
    const pass2 = r2.isClipped && r2.clippedIndices.has(5);

    // 3. Fewer than 5 non-zero bars: no clipping
    const fewBars = [1000, 20000, 0, 0, 0];
    const r3 = computeOutlierCapping(fewBars);
    const pass3 = !r3.isClipped;

    return [
      { id: '1', title: 'Even data', result: pass1 ? 'PASS (no clipping)' : 'FAIL', pass: pass1 },
      { id: '2', title: '1 huge bar', result: pass2 ? `PASS (clipped at ₹${r2.cap})` : 'FAIL', pass: pass2 },
      { id: '3', title: '< 5 non-zero bars', result: pass3 ? 'PASS (no clipping)' : 'FAIL', pass: pass3 },
    ];
  }, []);

  const slotWidth = canvasWidth > 0 ? canvasWidth / CHART_SAMPLE_DATA.length : 0;
  const barWidth = Math.max(8, slotWidth * 0.6);
  const barOffset = (slotWidth - barWidth) / 2;

  return (
    <Screen scroll>
      <View style={styles.topNav}>
        <Button
          variant="ghost"
          label="Back"
          onPress={() => router.back()}
          style={styles.backButton}
        />
      </View>

      <View style={styles.header}>
        <Text variant="title">Chart (Skia)</Text>
        <Text variant="body" color="text2" style={styles.subtitle}>
          14-day spending bar chart smoke test with GPU-accelerated Skia
        </Text>
      </View>

      <View style={styles.chartContainer} onLayout={onLayout}>
        <Pressable onPress={handleTouch} style={styles.canvasTouchArea}>
          {canvasWidth > 0 && (
            <Canvas style={{ width: canvasWidth, height: CANVAS_HEIGHT }}>
              <Group origin={{ x: 0, y: CANVAS_HEIGHT }} transform={transform}>
                {CHART_SAMPLE_DATA.map((item, index) => {
                  const barHeight = item.heightRatio * MAX_BAR_HEIGHT;
                  const x = index * slotWidth + barOffset;
                  const y = CANVAS_HEIGHT - barHeight;
                  const isSelected = index === selectedIndex;
                  const barColor = isSelected
                    ? colors.accent
                    : colors.category[0];

                  return (
                    <Rect
                      key={item.id}
                      x={x}
                      y={y}
                      width={barWidth}
                      height={barHeight}
                      color={barColor}
                    />
                  );
                })}
              </Group>
            </Canvas>
          )}
        </Pressable>

        {/* X-axis labels */}
        <View style={styles.labelRow}>
          {CHART_SAMPLE_DATA.map((item, index) => (
            <Text
              key={item.id}
              variant="caption"
              color={index === selectedIndex ? 'text1' : 'text3'}
              style={{ width: slotWidth, textAlign: 'center' }}
            >
              {item.dayLabel}
            </Text>
          ))}
        </View>
      </View>

      {/* Selected Item Detail */}
      <View style={styles.detailCard}>
        <Text variant="caption" color="text2">
          {`Selected: Day ${selectedItem.dayLabel} November`}
        </Text>
        <View style={styles.amountRow}>
          <Money minor={selectedItem.amountMinor} size="heading" />
          <Text variant="caption" color="text3">
            {selectedIndex === 5 ? '(Peak Day)' : ''}
          </Text>
        </View>
      </View>

      <View style={styles.infoBox}>
        <Text variant="caption" color="text2">
          Tap any bar to inspect amount. On mount, bars animate up using Reanimated
          shared value. Zero frame allocations during touch selection.
        </Text>
      </View>

      {/* Dev-check for Outlier Clipping */}
      <View style={styles.devCheckCard}>
        <Text variant="heading" color="text1" style={styles.devCheckTitle}>
          Dev Checks: Outlier Clipping
        </Text>
        {devChecks.map((chk: { id: string; title: string; result: string; pass: boolean }) => (
          <View key={chk.id} style={styles.devCheckRow}>
            <Text variant="body" color="text2">
              {chk.title}
            </Text>
            <Text variant="label" color={chk.pass ? 'positive' : 'negative'}>
              {chk.result}
            </Text>
          </View>
        ))}
      </View>
    </Screen>
  );
}

const styles = StyleSheet.create({
  topNav: {
    paddingTop: space.sm,
    paddingBottom: space.xs,
  },
  backButton: {
    alignSelf: 'flex-start',
    paddingHorizontal: 0,
  },
  header: {
    paddingBottom: space.lg,
  },
  subtitle: {
    marginTop: space.xs,
  },
  chartContainer: {
    height: CANVAS_HEIGHT + 24,
    backgroundColor: colors.surface1,
    borderRadius: radius.row,
    paddingTop: space.md,
    marginTop: space.md,
    overflow: 'hidden',
  },
  canvasTouchArea: {
    width: '100%',
    height: CANVAS_HEIGHT,
  },
  labelRow: {
    flexDirection: 'row',
    marginTop: space.xs,
    paddingHorizontal: 0,
  },
  detailCard: {
    marginTop: space.lg,
    padding: space.lg,
    backgroundColor: colors.surface2,
    borderRadius: radius.row,
    gap: space.xs,
  },
  amountRow: {
    flexDirection: 'row',
    alignItems: 'baseline',
    gap: space.sm,
  },
  infoBox: {
    marginTop: space.xl,
    padding: space.md,
    backgroundColor: colors.surface1,
    borderRadius: radius.row,
  },
  devCheckCard: {
    marginTop: space.lg,
    marginBottom: space.xl,
    padding: space.lg,
    backgroundColor: colors.surface2,
    borderRadius: radius.row,
  },
  devCheckTitle: {
    marginBottom: space.sm,
  },
  devCheckRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    alignItems: 'center',
    paddingVertical: space.xs,
  },
});
