import React, { useState, useEffect, memo } from 'react';
import { View, Pressable, StyleSheet, LayoutChangeEvent, StyleProp, ViewStyle } from 'react-native';
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withSpring,
  withTiming,
  withSequence,
  useReducedMotion,
} from 'react-native-reanimated';
import * as Haptics from '../utils/haptics';
import {
  colors,
  radius,
  springSnappy,
  componentSizes,
} from '../design/theme';
import { useDebugFlags } from '../dev/debugFlags';
import { Text } from './Text';

export interface SegmentedProps {
  options: string[];
  value: string;
  onChange: (value: string) => void;
  style?: StyleProp<ViewStyle>;
}

interface SegmentLabelProps {
  option: string;
  isSelected: boolean;
  onPress: () => void;
  allowSpring: boolean;
}

const SegmentLabel = memo(function SegmentLabel({
  option,
  isSelected,
  onPress,
  allowSpring,
}: SegmentLabelProps) {
  const popScale = useSharedValue(1);

  useEffect(() => {
    if (isSelected && allowSpring) {
      popScale.value = withSequence(
        withTiming(1.08, { duration: 80 }),
        withTiming(1.0, { duration: 100 })
      );
    } else {
      popScale.value = 1;
    }
  }, [isSelected, allowSpring, popScale]);

  const animatedStyle = useAnimatedStyle(() => ({
    transform: [{ scale: popScale.value }],
  }));

  return (
    <Pressable
      onPress={onPress}
      accessibilityRole="button"
      accessibilityLabel={option}
      accessibilityState={{ selected: isSelected }}
      style={styles.optionButton}
    >
      <Animated.View style={animatedStyle}>
        <Text
          variant="label"
          color={isSelected ? 'text1' : 'text2'}
        >
          {option}
        </Text>
      </Animated.View>
    </Pressable>
  );
});

export function Segmented({ options, value, onChange, style }: SegmentedProps) {
  const [containerWidth, setContainerWidth] = useState(0);
  const selectedIndex = Math.max(0, options.indexOf(value));
  const translateX = useSharedValue(0);
  const isInitialized = useSharedValue(false);
  const reducedMotion = useReducedMotion();

  let bouncyEnabled = true;
  try {
    const { flags } = useDebugFlags();
    bouncyEnabled = flags.bouncyMotion;
  } catch {
    // Default to true
  }

  const allowSpring = bouncyEnabled && !reducedMotion;

  const padding = componentSizes.segmentedPadding;
  const innerWidth = containerWidth > 0 ? containerWidth - 2 * padding : 0;
  const itemWidth = options.length > 0 ? innerWidth / options.length : 0;

  useEffect(() => {
    if (itemWidth > 0) {
      const targetX = selectedIndex * itemWidth;
      if (!isInitialized.value) {
        translateX.value = targetX;
        isInitialized.value = true;
      } else {
        if (allowSpring) {
          translateX.value = withSpring(targetX, springSnappy);
        } else {
          translateX.value = withTiming(targetX, { duration: 120 });
        }
      }
    }
  }, [selectedIndex, itemWidth, allowSpring, translateX, isInitialized]);

  const onLayout = (e: LayoutChangeEvent) => {
    const width = e.nativeEvent.layout.width;
    setContainerWidth(width);
    if (!isInitialized.value && options.length > 0) {
      const initialItemWidth = (width - 2 * padding) / options.length;
      translateX.value = selectedIndex * initialItemWidth;
      isInitialized.value = true;
    }
  };

  const animatedIndicatorStyle = useAnimatedStyle(() => ({
    transform: [{ translateX: translateX.value }],
    width: itemWidth,
  }));

  const handleSelect = (option: string) => {
    if (option === value) return;
    Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
    onChange(option);
  };

  return (
    <View onLayout={onLayout} style={[styles.container, style]}>
      {containerWidth > 0 && itemWidth > 0 && (
        <Animated.View style={[styles.indicator, animatedIndicatorStyle]} />
      )}
      <View style={styles.optionsRow}>
        {options.map((option) => (
          <SegmentLabel
            key={option}
            option={option}
            isSelected={option === value}
            onPress={() => handleSelect(option)}
            allowSpring={allowSpring}
          />
        ))}
      </View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    height: componentSizes.segmentedHeight,
    borderRadius: radius.pill,
    backgroundColor: colors.surface2,
    padding: componentSizes.segmentedPadding,
    justifyContent: 'center',
  },
  optionsRow: {
    flexDirection: 'row',
    flex: 1,
    zIndex: 2,
  },
  optionButton: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
  },
  indicator: {
    position: 'absolute',
    top: componentSizes.segmentedPadding,
    bottom: componentSizes.segmentedPadding,
    left: componentSizes.segmentedPadding,
    backgroundColor: colors.surface3,
    borderRadius: radius.pill,
    zIndex: 1,
  },
});
