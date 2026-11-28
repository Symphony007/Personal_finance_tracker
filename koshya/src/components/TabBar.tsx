import React, { memo, useState, useRef, useEffect, useCallback } from 'react';
import {
  View,
  Pressable,
  StyleSheet,
  LayoutChangeEvent,
} from 'react-native';
import Animated, {
  SharedValue,
  useAnimatedStyle,
  useSharedValue,
  withSequence,
  withTiming,
  useReducedMotion,
} from 'react-native-reanimated';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import { colors, radius, componentSizes, space } from '@/design/theme';
import { Icon, IconName } from './icons/Icon';
import { Text } from './Text';

export interface TabBarProps {
  currentIndex: number;
  progress: SharedValue<number>;
  onTabPress: (index: number) => void;
}

interface TabItemConfig {
  key: string;
  label: string;
  icon: IconName;
}

const TABS: TabItemConfig[] = [
  { key: 'home', label: 'Home', icon: 'house' },
  { key: 'spending', label: 'Spending', icon: 'chart-bar' },
  { key: 'portfolio', label: 'Portfolio', icon: 'chart-pie-slice' },
  { key: 'insights', label: 'Insights', icon: 'sparkle' },
];

interface TabSlotProps {
  item: TabItemConfig;
  index: number;
  currentIndex: number;
  progress: SharedValue<number>;
  measuredLabelWidth: number;
  onPress: (index: number) => void;
  reduceMotion: boolean;
}

const TabSlot = memo(function TabSlot({
  item,
  index,
  currentIndex,
  progress,
  measuredLabelWidth,
  onPress,
  reduceMotion,
}: TabSlotProps) {
  const isSelected = currentIndex === index;
  const popScale = useSharedValue(1);
  const wasActiveRef = useRef(isSelected);

  useEffect(() => {
    if (isSelected && !wasActiveRef.current) {
      if (!reduceMotion) {
        // Selection bounce pop: scale 1 -> 0.85 -> 1.12 -> 1
        popScale.value = withSequence(
          withTiming(0.85, { duration: 70 }),
          withTiming(1.12, { duration: 110 }),
          withTiming(1.0, { duration: 90 })
        );
      }
    }
    wasActiveRef.current = isSelected;
  }, [isSelected, reduceMotion, popScale]);

  // Active slot width = compact width (56) + label width + gap (6)
  const activeWidth = componentSizes.tabSlotCompact + measuredLabelWidth + 6;

  // Animated slot width (documented exception: width animation on tab slots)
  const slotAnimatedStyle = useAnimatedStyle(() => {
    'worklet';
    const p = progress.value;
    const weight = Math.max(0, Math.min(1, 1 - Math.abs(p - index)));
    const width = componentSizes.tabSlotCompact + (activeWidth - componentSizes.tabSlotCompact) * weight;
    return {
      width,
    };
  }, [activeWidth, index]);

  // Animated active pill background (surface3, radius.pill, opacity = weight_i)
  const pillAnimatedStyle = useAnimatedStyle(() => {
    'worklet';
    const p = progress.value;
    const weight = Math.max(0, Math.min(1, 1 - Math.abs(p - index)));
    return {
      opacity: weight,
    };
  }, [index]);

  // Animated label width and opacity
  // labelProgress_i = clamp((weight_i - 0.35) / 0.65, 0, 1)
  const labelAnimatedStyle = useAnimatedStyle(() => {
    'worklet';
    const p = progress.value;
    const weight = Math.max(0, Math.min(1, 1 - Math.abs(p - index)));
    const labelProgress = Math.max(0, Math.min(1, (weight - 0.35) / 0.65));
    return {
      width: measuredLabelWidth * labelProgress,
      opacity: labelProgress,
    };
  }, [measuredLabelWidth, index]);

  // Cross-fade light icon (text2, opacity 1 - weight_i)
  const lightIconStyle = useAnimatedStyle(() => {
    'worklet';
    const p = progress.value;
    const weight = Math.max(0, Math.min(1, 1 - Math.abs(p - index)));
    return {
      opacity: 1 - weight,
    };
  }, [index]);

  // Regular icon (text1, opacity weight_i)
  const regularIconStyle = useAnimatedStyle(() => {
    'worklet';
    const p = progress.value;
    const weight = Math.max(0, Math.min(1, 1 - Math.abs(p - index)));
    return {
      opacity: weight,
    };
  }, [index]);

  const iconPopStyle = useAnimatedStyle(() => {
    return {
      transform: [{ scale: popScale.value }],
    };
  });

  const handlePress = useCallback(() => {
    onPress(index);
  }, [onPress, index]);

  return (
    <Animated.View style={[styles.slot, slotAnimatedStyle]}>
      {/* Active pill background */}
      <Animated.View
        pointerEvents="none"
        style={[StyleSheet.absoluteFill, styles.activePill, pillAnimatedStyle]}
      />

      <Pressable
        accessibilityRole="tab"
        accessibilityState={{ selected: isSelected }}
        accessibilityLabel={item.label}
        onPress={handlePress}
        style={styles.pressableSlot}
      >
        <Animated.View style={[styles.iconWrapper, iconPopStyle]}>
          {/* Light inactive icon (text2) */}
          <Animated.View style={[StyleSheet.absoluteFill, styles.iconCenter, lightIconStyle]}>
            <Icon
              name={item.icon}
              size={componentSizes.iconSize.tab}
              color="text2"
              weight="light"
            />
          </Animated.View>

          {/* Regular active icon (text1) */}
          <Animated.View style={[StyleSheet.absoluteFill, styles.iconCenter, regularIconStyle]}>
            <Icon
              name={item.icon}
              size={componentSizes.iconSize.tab}
              color="text1"
              weight="regular"
            />
          </Animated.View>
        </Animated.View>

        {/* Expanding label container */}
        <Animated.View style={[styles.labelContainer, labelAnimatedStyle]}>
          <Text
            variant="label"
            color="text1"
            numberOfLines={1}
            style={styles.labelText}
          >
            {item.label}
          </Text>
        </Animated.View>
      </Pressable>
    </Animated.View>
  );
});

export const TabBar = memo(function TabBar({
  currentIndex,
  progress,
  onTabPress,
}: TabBarProps) {
  const insets = useSafeAreaInsets();
  const reduceMotion = useReducedMotion();

  // Initial estimate to avoid layout flicker before onLayout
  const [labelWidths, setLabelWidths] = useState<Record<number, number>>({
    0: 40, // Home
    1: 64, // Spending
    2: 64, // Portfolio
    3: 56, // Insights
  });

  const handleLabelLayout = useCallback((index: number, e: LayoutChangeEvent) => {
    const width = Math.ceil(e.nativeEvent.layout.width);
    if (width > 0) {
      setLabelWidths((prev) => {
        if (prev[index] === width) return prev;
        return { ...prev, [index]: width };
      });
    }
  }, []);

  return (
    <View
      pointerEvents="box-none"
      style={[
        styles.overlayContainer,
        { bottom: insets.bottom + componentSizes.tabBarBottomGap },
      ]}
    >
      {/* Hidden offscreen row to accurately measure label widths */}
      <View aria-hidden style={styles.measureContainer} pointerEvents="none">
        {TABS.map((item, index) => (
          <Text
            key={`measure-${item.key}`}
            variant="label"
            onLayout={(e) => handleLabelLayout(index, e)}
          >
            {item.label}
          </Text>
        ))}
      </View>

      <View accessibilityRole="tablist" style={styles.bar}>
        {TABS.map((item, index) => (
          <TabSlot
            key={item.key}
            item={item}
            index={index}
            currentIndex={currentIndex}
            progress={progress}
            measuredLabelWidth={labelWidths[index] ?? 60}
            onPress={onTabPress}
            reduceMotion={reduceMotion}
          />
        ))}
      </View>
    </View>
  );
});

const styles = StyleSheet.create({
  overlayContainer: {
    position: 'absolute',
    left: 0,
    right: 0,
    alignItems: 'center',
    zIndex: 20,
  },
  bar: {
    height: componentSizes.tabBarHeight,
    padding: space.sm, // 8px padding all around
    backgroundColor: colors.surface2,
    borderRadius: radius.pill,
    borderWidth: 1,
    borderColor: colors.lineStrong,
    flexDirection: 'row',
    alignItems: 'center',
    alignSelf: 'center',
  },
  slot: {
    height: componentSizes.tabSlotHeight, // 48
    borderRadius: radius.pill,
    overflow: 'hidden',
    position: 'relative',
    justifyContent: 'center',
  },
  pressableSlot: {
    flex: 1,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'center',
  },
  activePill: {
    backgroundColor: colors.surface3,
    borderRadius: radius.pill,
  },
  iconWrapper: {
    width: componentSizes.iconSize.tab,
    height: componentSizes.iconSize.tab,
    position: 'relative',
  },
  iconCenter: {
    alignItems: 'center',
    justifyContent: 'center',
  },
  labelContainer: {
    overflow: 'hidden',
    justifyContent: 'center',
  },
  labelText: {
    marginLeft: 6,
  },
  measureContainer: {
    position: 'absolute',
    opacity: 0,
    top: -9999,
    left: -9999,
  },
});
