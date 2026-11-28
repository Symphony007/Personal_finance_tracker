import React, { useState, useEffect, useRef, memo } from 'react';
import {
  View,
  Pressable,
  StyleSheet,
  LayoutChangeEvent,
} from 'react-native';
import { Tabs } from 'expo-router';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withSpring,
  useReducedMotion,
} from 'react-native-reanimated';
import * as Haptics from 'expo-haptics';
import {
  colors,
  gutter,
  radius,
  spring,
  componentSizes,
} from '../design/theme';
import { Text } from './Text';

export type TabBarProps = Parameters<NonNullable<React.ComponentProps<typeof Tabs>['tabBar']>>[0];

export const TabBar = memo(function TabBar({
  state,
  descriptors,
  emitter,
  navigateToTab,
}: TabBarProps) {
  const insets = useSafeAreaInsets();
  const reducedMotion = useReducedMotion();
  const [containerWidth, setContainerWidth] = useState(0);

  const selectedIndex = state.index;
  const translateX = useSharedValue(0);
  const isInitialized = useSharedValue(false);

  const padding = 4;
  const numTabs = state.routes.length;
  const innerWidth = containerWidth > 0 ? containerWidth - 2 * padding : 0;
  const itemWidth = numTabs > 0 ? innerWidth / numTabs : 0;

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
    if (!isInitialized.value && numTabs > 0) {
      const initialItemWidth = (width - 2 * padding) / numTabs;
      translateX.value = selectedIndex * initialItemWidth;
      isInitialized.value = true;
    }
  };

  const animatedIndicatorStyle = useAnimatedStyle(() => ({
    transform: [{ translateX: translateX.value }],
    width: itemWidth,
  }));

  const handleTabPress = (index: number, route: (typeof state.routes)[number]) => {
    const isFocused = state.index === index;
    if (isFocused) return; // Tapping active tab does nothing

    Haptics.selectionAsync();

    const event = emitter.emit({
      type: 'tabPress',
      target: route.key,
      canPreventDefault: true,
    });

    if (!isFocused && !event.defaultPrevented) {
      navigateToTab(route.key);
    }
  };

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
          <Animated.View style={[styles.indicator, animatedIndicatorStyle]} />
        )}

        <View style={styles.tabsRow}>
          {state.routes.map((route, index) => {
            const { options } = descriptors[route.key];
            const label =
              options.tabBarLabel !== undefined
                ? String(options.tabBarLabel)
                : options.title !== undefined
                ? options.title
                : route.name;

            const isSelected = state.index === index;

            return (
              <Pressable
                key={route.key}
                onPress={() => handleTabPress(index, route)}
                accessibilityRole="tab"
                accessibilityLabel={label}
                accessibilityState={{ selected: isSelected }}
                style={styles.tabItem}
              >
                <Text
                  variant="label"
                  color={isSelected ? 'text1' : 'text2'}
                >
                  {label}
                </Text>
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
    left: gutter,
    right: gutter,
    zIndex: 10,
    alignItems: 'center',
  },
  bar: {
    width: '100%',
    height: componentSizes.tabBarHeight,
    borderRadius: radius.pill,
    backgroundColor: colors.surface2,
    borderWidth: 1,
    borderColor: colors.lineStrong,
    padding: 4,
    justifyContent: 'center',
  },
  tabsRow: {
    flexDirection: 'row',
    flex: 1,
    zIndex: 2,
  },
  tabItem: {
    flex: 1,
    alignItems: 'center',
    justifyContent: 'center',
  },
  indicator: {
    position: 'absolute',
    top: 4,
    bottom: 4,
    left: 4,
    backgroundColor: colors.surface3,
    borderRadius: radius.pill,
    zIndex: 1,
  },
});
