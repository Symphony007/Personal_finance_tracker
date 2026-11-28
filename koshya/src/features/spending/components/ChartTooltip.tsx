import React, { useState, useImperativeHandle, forwardRef, memo } from 'react';
import { StyleSheet, StyleProp, ViewStyle } from 'react-native';
import Animated, { AnimatedStyle } from 'react-native-reanimated';
import { colors, space, radius } from '../../../design/theme';
import { Text } from '../../../components/Text';

export const TOOLTIP_WIDTH = 104;
export const TOOLTIP_HEIGHT = 44;

export interface ChartTooltipHandle {
  setContent: (label: string, amount: string) => void;
}

export interface ChartTooltipProps {
  animatedStyle?: StyleProp<AnimatedStyle<ViewStyle>>;
  enabled: boolean;
}

/**
 * Isolated leaf component for chart scrub tooltip.
 * Keeps local state for label & amount so neither BarChart nor SpendingScreen
 * re-renders during scrubbing.
 */
export const ChartTooltip = memo(
  forwardRef<ChartTooltipHandle, ChartTooltipProps>(function ChartTooltip(
    { animatedStyle, enabled },
    ref
  ) {
    const [content, setContent] = useState<{ label: string; amount: string }>({
      label: '',
      amount: '',
    });

    useImperativeHandle(
      ref,
      () => ({
        setContent: (label: string, amount: string) => {
          setContent({ label, amount });
        },
      }),
      []
    );

    if (!enabled) {
      return null;
    }

    return (
      <Animated.View pointerEvents="none" style={[styles.tooltipBox, animatedStyle]}>
        <Text variant="caption" color="text2" style={styles.tooltipLabel}>
          {content.label}
        </Text>
        <Text variant="caption" color="text1" tabular style={styles.tooltipAmount}>
          {content.amount}
        </Text>
      </Animated.View>
    );
  })
);

const styles = StyleSheet.create({
  tooltipBox: {
    position: 'absolute',
    top: 0,
    left: 0,
    width: TOOLTIP_WIDTH,
    height: TOOLTIP_HEIGHT,
    backgroundColor: colors.surface3,
    borderWidth: 1,
    borderColor: colors.lineStrong,
    borderRadius: radius.row,
    paddingHorizontal: space.sm,
    paddingVertical: space.xs,
    justifyContent: 'center',
    alignItems: 'center',
    zIndex: 100,
  },
  tooltipLabel: {
    marginBottom: 2,
  },
  tooltipAmount: {
    fontWeight: '600',
  },
});
