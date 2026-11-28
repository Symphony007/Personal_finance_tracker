import React, { memo } from 'react';
import { View, Pressable, StyleSheet } from 'react-native';
import Animated, {
  useAnimatedStyle,
  SharedValue,
} from 'react-native-reanimated';
import {
  colors,
  space,
  gutter,
  radius,
  componentSizes,
  useTabBarInset,
} from '../design/theme';
import { Text } from './Text';

export interface ToastProps {
  message: string;
  actionLabel?: string;
  onAction?: () => void;
  translateY: SharedValue<number>;
  opacity: SharedValue<number>;
  visible: boolean;
}

export const Toast = memo(function Toast({
  message,
  actionLabel,
  onAction,
  translateY,
  opacity,
  visible,
}: ToastProps) {
  const tabBarInset = useTabBarInset();

  const animatedStyle = useAnimatedStyle(() => {
    return {
      opacity: opacity.value,
      transform: [{ translateY: translateY.value }],
    };
  });

  if (!visible) {
    return null;
  }

  return (
    <Animated.View
      pointerEvents={visible ? 'box-none' : 'none'}
      style={[
        styles.container,
        {
          bottom: tabBarInset + space.sm,
        },
        animatedStyle,
      ]}
    >
      <View style={styles.bar}>
        <Text variant="label" color="text1" numberOfLines={2} style={styles.messageText}>
          {message}
        </Text>

        {actionLabel && onAction && (
          <Pressable
            onPress={onAction}
            accessibilityRole="button"
            accessibilityLabel={actionLabel}
            style={styles.actionPressable}
          >
            <Text variant="label" color="text1" style={styles.actionText}>
              {actionLabel}
            </Text>
          </Pressable>
        )}
      </View>
    </Animated.View>
  );
});

const styles = StyleSheet.create({
  container: {
    position: 'absolute',
    left: gutter,
    right: gutter + componentSizes.addButtonSize + space.md,
    zIndex: 20,
  },
  bar: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    backgroundColor: colors.surface3,
    borderWidth: 1,
    borderColor: colors.lineStrong,
    borderRadius: radius.row,
    paddingLeft: space.md,
    paddingRight: space.xs,
    paddingVertical: space.xs,
    minHeight: 48,
  },
  messageText: {
    flex: 1,
    marginRight: space.xs,
  },
  actionPressable: {
    minHeight: 48,
    minWidth: 48,
    paddingHorizontal: space.sm,
    alignItems: 'center',
    justifyContent: 'center',
  },
  actionText: {
    fontWeight: '700',
  },
});
