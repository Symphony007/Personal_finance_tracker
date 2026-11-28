import React from 'react';
import {
  View,
  StyleSheet,
  StyleProp,
  ViewStyle,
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

export interface ScreenScaffoldProps {
  title: string;
  subtitle?: string;
  children: React.ReactNode;
  onPressAvatar?: () => void;
  style?: StyleProp<ViewStyle>;
  contentContainerStyle?: StyleProp<ViewStyle>;
}

/**
 * Hook to share collapsing header scroll behavior between ScreenScaffold (ScrollView)
 * and FlashList screens in Stage 4 without rewriting header logic.
 *
 * Stage 4 FlashList usage:
 * const { scrollHandler, compactTitleStyle, largeTitleStyle, hairlineStyle } = useCollapsingHeader();
 * <FlashList onScroll={scrollHandler} scrollEventThrottle={16} ... />
 */
export function useCollapsingHeader() {
  const scrollY = useSharedValue(0);

  const scrollHandler = useAnimatedScrollHandler({
    onScroll: (event) => {
      'worklet';
      scrollY.value = event.contentOffset.y;
    },
  });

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
}: ScreenScaffoldProps) {
  const insets = useSafeAreaInsets();
  const tabBarInset = useTabBarInset();
  const { profile } = useAuth();
  const profileSheet = useProfileSheet();

  const handleAvatarPress = onPressAvatar ?? profileSheet?.openProfile;

  const {
    scrollHandler,
    compactTitleStyle,
    largeTitleStyle,
    hairlineStyle,
  } = useCollapsingHeader();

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

      {/* 2. Scrollable content */}
      <Animated.ScrollView
        onScroll={scrollHandler}
        scrollEventThrottle={16}
        showsVerticalScrollIndicator={false}
        contentContainerStyle={[
          styles.scrollContent,
          {
            paddingBottom: tabBarInset + space.xl,
          },
          contentContainerStyle,
        ]}
      >
        {/* Large Title (Instrument Serif 32) fades 1 -> 0 over first ~48px */}
        <Animated.View style={[styles.largeTitleWrapper, largeTitleStyle]}>
          <Text variant="title" color="text1">
            {title}
          </Text>
          {subtitle ? (
            <Text variant="caption" color="text2" style={styles.subtitle}>
              {subtitle}
            </Text>
          ) : null}
        </Animated.View>

        {children}
      </Animated.ScrollView>
    </View>
  );
}

const styles = StyleSheet.create({
  root: {
    flex: 1,
    backgroundColor: colors.bg,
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
