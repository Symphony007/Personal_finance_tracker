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
  slotWidth: number;
  onPress: (index: number) => void;
  reduceMotion: boolean;
}

const TabSlot = memo(function TabSlot({
  item,
  index,
  currentIndex,
  progress,
  slotWidth,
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

  // Icon lift & pop: transform translateY and scale only
  const iconContainerAnimatedStyle = useAnimatedStyle(() => {
    'worklet';
    const p = progress.value;
    const weight = Math.max(0, Math.min(1, 1 - Math.abs(p - index)));
    return {
      transform: [
        { translateY: -componentSizes.tabIconLift * weight },
        { scale: popScale.value },
      ],
    };
  });

  // Cross-fade light icon (text2, opacity 1 - weight)
  const lightIconStyle = useAnimatedStyle(() => {
    'worklet';
    const p = progress.value;
    const weight = Math.max(0, Math.min(1, 1 - Math.abs(p - index)));
    return {
      opacity: 1 - weight,
    };
  });

  // Regular icon (text1, opacity weight)
  const regularIconStyle = useAnimatedStyle(() => {
    'worklet';
    const p = progress.value;
    const weight = Math.max(0, Math.min(1, 1 - Math.abs(p - index)));
    return {
      opacity: weight,
    };
  });

  // Label opacity & translateY: transform and opacity only
  // labelOpacity = clamp((weight - 0.4) / 0.6, 0, 1), translateY = (1 - labelOpacity) * 4
  const labelAnimatedStyle = useAnimatedStyle(() => {
    'worklet';
    const p = progress.value;
    const weight = Math.max(0, Math.min(1, 1 - Math.abs(p - index)));
    const labelOpacity = Math.max(0, Math.min(1, (weight - 0.4) / 0.6));
    const labelTranslateY = (1 - labelOpacity) * 4;
    return {
      opacity: labelOpacity,
      transform: [{ translateY: labelTranslateY }],
    };
  });

  const handlePress = useCallback(() => {
    onPress(index);
  }, [onPress, index]);

  return (
    <Pressable
      accessibilityRole="tab"
      accessibilityState={{ selected: isSelected }}
      accessibilityLabel={item.label}
      onPress={handlePress}
      style={[styles.slot, { width: slotWidth }]}
    >
      {/* Icon with lift & pop transform */}
      <Animated.View style={[styles.iconWrapper, iconContainerAnimatedStyle]}>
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

      {/* Label directly under lifted icon */}
      <Animated.View pointerEvents="none" style={[styles.labelWrapper, labelAnimatedStyle]}>
        <Text
          variant="tabLabel"
          color="text1"
          numberOfLines={1}
          maxFontSizeMultiplier={1.1}
          style={styles.labelText}
        >
          {item.label}
        </Text>
      </Animated.View>
    </Pressable>
  );
});

export const TabBar = memo(function TabBar({
  currentIndex,
  progress,
  onTabPress,
}: TabBarProps) {
  const insets = useSafeAreaInsets();
  const reduceMotion = useReducedMotion();
  const [containerWidth, setContainerWidth] = useState(328);

  const padding = space.sm; // 8px
  const innerWidth = containerWidth > 0 ? containerWidth - padding * 2 : 312;
  const slotWidth = innerWidth / 4;
  const pillWidth = Math.max(0, slotWidth - 8);

  const handleLayout = useCallback((e: LayoutChangeEvent) => {
    const w = e.nativeEvent.layout.width;
    if (w > 0) {
      setContainerWidth(w);
    }
  }, []);

  // Single highlight pill sliding behind the slots: translateX = progress * slotWidth + 4
  const highlightAnimatedStyle = useAnimatedStyle(() => {
    'worklet';
    return {
      transform: [{ translateX: progress.value * slotWidth + 4 }],
    };
  });

  return (
    <View
      pointerEvents="box-none"
      style={[
        styles.overlayContainer,
        { bottom: insets.bottom + componentSizes.tabBarBottomGap },
      ]}
    >
      <View
        onLayout={handleLayout}
        accessibilityRole="tablist"
        style={styles.bar}
      >
        {/* Top edge glass highlight line */}
        <View pointerEvents="none" style={styles.topHighlight} />

        {/* Sliding highlight pill behind the slots */}
        <Animated.View
          pointerEvents="none"
          style={[
            styles.highlightPill,
            { width: pillWidth, height: componentSizes.tabSlotHeight },
            highlightAnimatedStyle,
          ]}
        />

        {/* Four equal-width slots */}
        <View style={styles.slotsRow}>
          {TABS.map((item, index) => (
            <TabSlot
              key={item.key}
              item={item}
              index={index}
              currentIndex={currentIndex}
              progress={progress}
              slotWidth={slotWidth}
              onPress={onTabPress}
              reduceMotion={reduceMotion}
            />
          ))}
        </View>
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
    height: componentSizes.tabBarHeight, // 68
    padding: space.sm, // 8px all around
    backgroundColor: colors.glass,
    borderRadius: radius.pill,
    borderWidth: 1,
    borderColor: colors.glassBorder,
    width: 328,
    maxWidth: '92%',
    alignSelf: 'center',
    position: 'relative',
    justifyContent: 'center',
    overflow: 'hidden',
  },
  topHighlight: {
    position: 'absolute',
    top: 0,
    left: 24,
    right: 24,
    height: 1,
    backgroundColor: colors.glassHighlight,
    zIndex: 1,
  },
  highlightPill: {
    position: 'absolute',
    top: space.sm, // 8px
    left: space.sm, // 8px
    backgroundColor: colors.glassPill,
    borderRadius: radius.pill,
  },
  slotsRow: {
    flexDirection: 'row',
    alignItems: 'center',
    height: componentSizes.tabSlotHeight, // 52
    width: '100%',
  },
  slot: {
    height: componentSizes.tabSlotHeight, // 52
    borderRadius: radius.pill,
    alignItems: 'center',
    justifyContent: 'center',
    position: 'relative',
  },
  iconWrapper: {
    width: componentSizes.iconSize.tab, // 22
    height: componentSizes.iconSize.tab, // 22
    position: 'relative',
  },
  iconCenter: {
    alignItems: 'center',
    justifyContent: 'center',
  },
  labelWrapper: {
    position: 'absolute',
    bottom: 6,
    left: 0,
    right: 0,
    alignItems: 'center',
    justifyContent: 'center',
  },
  labelText: {
    textAlign: 'center',
    includeFontPadding: false,
  },
});
