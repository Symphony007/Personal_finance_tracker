import React, { useState, useEffect } from 'react';
import { View, Pressable, StyleSheet, LayoutChangeEvent, StyleProp, ViewStyle } from 'react-native';
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withSpring,
  useReducedMotion,
} from 'react-native-reanimated';
import * as Haptics from '../utils/haptics';
import {
  colors,
  radius,
  spring,
  componentSizes,
} from '../design/theme';
import { Text } from './Text';

export interface SegmentedProps {
  options: string[];
  value: string;
  onChange: (value: string) => void;
  style?: StyleProp<ViewStyle>;
}

export function Segmented({ options, value, onChange, style }: SegmentedProps) {
  const [containerWidth, setContainerWidth] = useState(0);
  const selectedIndex = Math.max(0, options.indexOf(value));
  const translateX = useSharedValue(0);
  const isInitialized = useSharedValue(false);
  const reducedMotion = useReducedMotion();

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
        if (reducedMotion) {
          translateX.value = targetX;
        } else {
          translateX.value = withSpring(targetX, spring);
        }
      }
    }
  }, [selectedIndex, itemWidth, reducedMotion]);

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

  const handleSelect = (option: string, index: number) => {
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
        {options.map((option, index) => {
          const isSelected = option === value;
          return (
            <Pressable
              key={option}
              onPress={() => handleSelect(option, index)}
              accessibilityRole="button"
              accessibilityLabel={option}
              accessibilityState={{ selected: isSelected }}
              style={styles.optionButton}
            >
              <Text
                variant="label"
                color={isSelected ? 'text1' : 'text2'}
              >
                {option}
              </Text>
            </Pressable>
          );
        })}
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
