import React, { useState, memo } from 'react';
import {
  View,
  Pressable,
  StyleSheet,
  LayoutChangeEvent,
  Animated,
} from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import {
  colors,
  gutter,
  radius,
  componentSizes,
} from '../design/theme';
import { Text } from './Text';

export interface TabBarProps {
  currentIndex: number;
  position: Animated.AnimatedInterpolation<number>;
  onTabPress: (index: number) => void;
  tabs?: string[];
}

const DEFAULT_TABS = ['Home', 'Spending', 'Portfolio', 'Insights'];

export const TabBar = memo(function TabBar({
  currentIndex,
  position,
  onTabPress,
  tabs = DEFAULT_TABS,
}: TabBarProps) {
  const insets = useSafeAreaInsets();
  const [containerWidth, setContainerWidth] = useState(0);

  const numTabs = tabs.length;
  const padding = 4;
  const innerWidth = containerWidth > 0 ? containerWidth - 2 * padding : 0;
  const itemWidth = numTabs > 0 ? innerWidth / numTabs : 0;

  const onLayout = (e: LayoutChangeEvent) => {
    setContainerWidth(e.nativeEvent.layout.width);
  };

  const inputRange = tabs.map((_, i) => i);
  const outputRange = tabs.map((_, i) => i * itemWidth);

  const translateX = itemWidth > 0 && inputRange.length > 1
    ? position.interpolate({
        inputRange,
        outputRange,
        extrapolate: 'clamp',
      })
    : 0;

  return (
    <View
      pointerEvents="box-none"
      style={[
        styles.overlayContainer,
        { bottom: insets.bottom + componentSizes.tabBarBottomGap },
      ]}
    >
      <View
        onLayout={onLayout}
        accessibilityRole="tablist"
        style={styles.bar}
      >
        {containerWidth > 0 && itemWidth > 0 && (
          <Animated.View
            style={[
              styles.indicator,
              {
                width: itemWidth,
                transform: [{ translateX }],
              },
            ]}
          />
        )}

        <View style={styles.tabsRow}>
          {tabs.map((label, index) => {
            const isFocused = currentIndex === index;

            const activeOpacity = position.interpolate({
              inputRange: [index - 1, index, index + 1],
              outputRange: [0, 1, 0],
              extrapolate: 'clamp',
            });

            const inactiveOpacity = position.interpolate({
              inputRange: [index - 1, index, index + 1],
              outputRange: [1, 0, 1],
              extrapolate: 'clamp',
            });

            return (
              <Pressable
                key={label}
                accessibilityRole="tab"
                accessibilityState={{ selected: isFocused }}
                accessibilityLabel={label}
                onPress={() => {
                  if (currentIndex !== index) {
                    onTabPress(index);
                  }
                }}
                style={styles.tabItem}
              >
                {/* Inactive label (text2) */}
                <Animated.View style={{ opacity: inactiveOpacity }}>
                  <Text variant="label" color="text2">
                    {label}
                  </Text>
                </Animated.View>

                {/* Active label (text1) stacked on top */}
                <Animated.View
                  pointerEvents="none"
                  style={[StyleSheet.absoluteFill, styles.stackedLabel, { opacity: activeOpacity }]}
                >
                  <Text variant="label" color="text1">
                    {label}
                  </Text>
                </Animated.View>
              </Pressable>
            );
          })}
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
    height: componentSizes.tabBarHeight,
    padding: 4,
    backgroundColor: colors.surface2,
    borderRadius: radius.pill,
    borderWidth: 1,
    borderColor: colors.lineStrong,
    marginHorizontal: gutter,
    width: 320,
    maxWidth: '92%',
    position: 'relative',
  },
  indicator: {
    position: 'absolute',
    top: 4,
    left: 4,
    bottom: 4,
    backgroundColor: colors.surface3,
    borderRadius: radius.pill,
  },
  tabsRow: {
    flex: 1,
    flexDirection: 'row',
  },
  tabItem: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
    position: 'relative',
  },
  stackedLabel: {
    alignItems: 'center',
    justifyContent: 'center',
  },
});
