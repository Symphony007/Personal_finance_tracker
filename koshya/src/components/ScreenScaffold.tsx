import React, { useCallback } from 'react';
import {
  View,
  StyleSheet,
  StyleProp,
  ViewStyle,
  NativeSyntheticEvent,
  NativeScrollEvent,
} from 'react-native';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  useAnimatedScrollHandler,
  interpolate,
  Extrapolation,
} from 'react-native-reanimated';
import {
  colors,
  gutter,
  space,
  componentSizes,
  useTabBarInset,
} from '../design/theme';
import { Text } from './Text';
import { Avatar } from './Avatar';
import { useAuth } from '../auth/AuthContext';
import { useProfileSheet } from './ProfileSheetContext';
import { useDebugFlags } from '../dev/debugFlags';

export interface ScreenScaffoldProps {
  title: string;
  subtitle?: string;
  children?: React.ReactNode;
  onPressAvatar?: () => void;
  style?: StyleProp<ViewStyle>;
  contentContainerStyle?: StyleProp<ViewStyle>;
  titleEntranceStyle?: any;
  renderScroll?: (props: {
    scrollHandler: (event: any) => void;
    onScrollJS: (event: NativeSyntheticEvent<NativeScrollEvent>) => void;
    largeTitle: React.ReactNode;
    contentPaddingBottom: number;
  }) => React.ReactNode;
}

/**
 * Hook to share collapsing header scroll behavior between ScreenScaffold (ScrollView)
 * and FlashList screens without rewriting header logic.
 *
 * NOTE: Never pass a useAnimatedScrollHandler result to a non-Reanimated component.
 * - Use scrollHandler for Reanimated components (e.g. Animated.ScrollView).
 * - Use onScrollJS for non-Reanimated components (e.g. FlashList, FlatList).
 */
export function useCollapsingHeader() {
  const { flags } = useDebugFlags();
  const scrollY = useSharedValue(0);

  // Never pass a useAnimatedScrollHandler result to a non-Reanimated component.
  const scrollHandler = useAnimatedScrollHandler({
    onScroll: (event) => {
      'worklet';
      if (!flags.headerCollapse) return;
      scrollY.value = event.contentOffset.y;
    },
  });

  const onScrollJS = useCallback(
    (event: NativeSyntheticEvent<NativeScrollEvent>) => {
      if (!flags.headerCollapse) return;
      scrollY.value = event.nativeEvent.contentOffset.y;
    },
    [scrollY, flags.headerCollapse],
  );

  const compactTitleStyle = useAnimatedStyle(() => ({
    opacity: interpolate(scrollY.value, [20, 48], [0, 1], Extrapolation.CLAMP),
  }));

  const largeTitleStyle = useAnimatedStyle(() => ({
    opacity: interpolate(scrollY.value, [0, 48], [1, 0], Extrapolation.CLAMP),
  }));

  const hairlineStyle = useAnimatedStyle(() => ({
    opacity: interpolate(scrollY.value, [0, 16], [0, 1], Extrapolation.CLAMP),
  }));

  return {
    scrollY,
    scrollHandler,
    onScrollJS,
    compactTitleStyle,
    largeTitleStyle,
    hairlineStyle,
  };
}

export function ScreenScaffold({
  title,
  subtitle,
  children,
  onPressAvatar,
  style,
  contentContainerStyle,
  titleEntranceStyle,
  renderScroll,
}: ScreenScaffoldProps) {
  const insets = useSafeAreaInsets();
  const tabBarInset = useTabBarInset();
  const { profile } = useAuth();
  const profileSheet = useProfileSheet();

  const handleAvatarPress = onPressAvatar ?? profileSheet?.openProfile;

  const {
    scrollHandler,
    onScrollJS,
    compactTitleStyle,
    largeTitleStyle,
    hairlineStyle,
  } = useCollapsingHeader();

  const largeTitle = (
    <Animated.View style={[styles.largeTitleWrapper, largeTitleStyle, titleEntranceStyle]}>
      <Text variant="pageTitle" color="text1">
        {title}
      </Text>
      {subtitle ? (
        <Text variant="caption" color="text2" style={styles.subtitle}>
          {subtitle}
        </Text>
      ) : null}
    </Animated.View>
  );

  const contentPaddingBottom = tabBarInset + space.xl;

  return (
    <View style={[styles.root, { paddingTop: insets.top }, style]}>
      {/* 1. Fixed header row */}
      <View style={styles.fixedHeader}>
        <View style={styles.fixedHeaderLeft}>
          <Animated.View style={compactTitleStyle}>
            <Text variant="heading" color="text1" numberOfLines={1}>
              {title}
            </Text>
          </Animated.View>
        </View>

        <Avatar
          name={profile?.name}
          size="small"
          onPress={handleAvatarPress}
          accessibilityLabel="Open profile and settings"
        />

        {/* Bottom hairline cross-fades opacity as user scrolls past 0 */}
        <Animated.View style={[styles.hairline, hairlineStyle]} />
      </View>

      {/* 2. Scrollable content: custom scroller (e.g. FlashList) or default ScrollView */}
      {renderScroll ? (
        <View style={styles.scrollWrapper}>
          {renderScroll({
            scrollHandler,
            onScrollJS,
            largeTitle,
            contentPaddingBottom,
          })}
        </View>
      ) : (
        <Animated.ScrollView
          onScroll={scrollHandler}
          scrollEventThrottle={16}
          showsVerticalScrollIndicator={false}
          contentContainerStyle={[
            styles.scrollContent,
            {
              paddingBottom: contentPaddingBottom,
            },
            contentContainerStyle,
          ]}
        >
          {largeTitle}
          {children}
        </Animated.ScrollView>
      )}

      {/* A1: Opaque cover anchored behind system navigation bar for 3-button mode */}
      {insets.bottom > 0 && (
        <View
          pointerEvents="none"
          style={[styles.bottomCover, { height: insets.bottom }]}
        />
      )}
    </View>
  );
}

const styles = StyleSheet.create({
  root: {
    flex: 1,
    backgroundColor: colors.bg,
  },
  scrollWrapper: {
    flex: 1,
  },
  bottomCover: {
    position: 'absolute',
    bottom: 0,
    left: 0,
    right: 0,
    backgroundColor: colors.bg,
    zIndex: 1,
  },
  fixedHeader: {
    height: componentSizes.headerHeight,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: gutter,
    backgroundColor: colors.bg,
    zIndex: 10,
  },
  fixedHeaderLeft: {
    flex: 1,
    marginRight: space.md,
  },
  hairline: {
    position: 'absolute',
    bottom: 0,
    left: 0,
    right: 0,
    height: componentSizes.dividerHeight,
    backgroundColor: colors.line,
  },
  scrollContent: {
    paddingHorizontal: gutter,
    paddingTop: space.sm,
  },
  largeTitleWrapper: {
    paddingBottom: space.lg,
  },
  subtitle: {
    marginTop: space.xs,
  },
});
