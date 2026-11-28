import React, { useEffect, useRef, useCallback } from 'react';
import { View, StyleSheet } from 'react-native';
import { useRouter } from 'expo-router';
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withTiming,
  useReducedMotion,
} from 'react-native-reanimated';
import {
  colors,
  space,
  duration,
  easeOut,
  splashHold,
  componentSizes,
} from '../src/design/theme';
import { Wordmark } from '../src/components/Wordmark';
import { Text } from '../src/components/Text';
import { useAuth, AuthStatus } from '../src/auth/AuthContext';
import { useDebugFlags } from '../src/dev/debugFlags';

export default function SplashScreen() {
  const router = useRouter();
  const { status } = useAuth();
  const { isLoaded: debugFlagsLoaded } = useDebugFlags();
  const reducedMotion = useReducedMotion();
  const startTimeRef = useRef(Date.now());
  const hasNavigatedRef = useRef(false);

  // Keep latest status in ref for timeout safety net
  const statusRef = useRef<AuthStatus>(status);
  statusRef.current = status;

  const navigateToDestination = useCallback(
    (targetStatus: AuthStatus) => {
      if (hasNavigatedRef.current) return;
      hasNavigatedRef.current = true;

      if (targetStatus === 'signedIn') {
        router.replace('/(app)/(tabs)');
      } else if (targetStatus === 'needsSetup') {
        router.replace('/(auth)/setup');
      } else {
        router.replace('/(auth)/welcome');
      }
    },
    [router]
  );

  const wordmarkOpacity = useSharedValue(0);
  const wordmarkTranslateY = useSharedValue(reducedMotion ? 0 : 8);
  const lineScaleX = useSharedValue(0);
  const taglineOpacity = useSharedValue(0);

  useEffect(() => {
    // 0 ms: wordmark fades in and rises 8px to rest
    if (reducedMotion) {
      wordmarkOpacity.value = withTiming(1, { duration: duration.fast });
      wordmarkTranslateY.value = 0;
    } else {
      wordmarkOpacity.value = withTiming(1, {
        duration: duration.slow,
        easing: easeOut,
      });
      wordmarkTranslateY.value = withTiming(0, {
        duration: duration.slow,
        easing: easeOut,
      });
    }

    // 300 ms: brass line appears
    const lineTimer = setTimeout(() => {
      if (reducedMotion) {
        lineScaleX.value = 1;
      } else {
        lineScaleX.value = withTiming(1, {
          duration: duration.base,
          easing: easeOut,
        });
      }
    }, 300);

    // 600 ms: tagline fades in
    const taglineTimer = setTimeout(() => {
      taglineOpacity.value = withTiming(1, {
        duration: duration.base,
        easing: easeOut,
      });
    }, 600);

    return () => {
      clearTimeout(lineTimer);
      clearTimeout(taglineTimer);
    };
  }, [reducedMotion]);

  // Primary navigation effect: transitions when auth & debug flags are ready
  useEffect(() => {
    if (status === 'loading' || !debugFlagsLoaded) return;

    const elapsed = Date.now() - startTimeRef.current;
    const remaining = Math.max(0, splashHold - elapsed);

    const navTimer = setTimeout(() => {
      navigateToDestination(status);
    }, remaining);

    return () => clearTimeout(navTimer);
  }, [status, debugFlagsLoaded, navigateToDestination]);

  // Global safety net: if splash is still displayed after 4 seconds, force navigation
  useEffect(() => {
    const safetyNetTimer = setTimeout(() => {
      if (!hasNavigatedRef.current) {
        console.warn(
          `[Splash] Safety net triggered after 4000ms (status=${statusRef.current}, debugFlagsLoaded=${debugFlagsLoaded}). Proceeding.`
        );
        navigateToDestination(statusRef.current);
      }
    }, 4000);

    return () => clearTimeout(safetyNetTimer);
  }, [debugFlagsLoaded, navigateToDestination]);

  const animatedWordmarkStyle = useAnimatedStyle(() => ({
    opacity: wordmarkOpacity.value,
    transform: [{ translateY: wordmarkTranslateY.value }],
  }));

  const animatedLineStyle = useAnimatedStyle(() => ({
    transform: [{ scaleX: lineScaleX.value }],
  }));

  const animatedTaglineStyle = useAnimatedStyle(() => ({
    opacity: taglineOpacity.value,
  }));

  return (
    <View style={styles.container}>
      <Animated.View style={[styles.wordmarkWrapper, animatedWordmarkStyle]}>
        <Wordmark variant="display" />
      </Animated.View>

      <Animated.View style={[styles.brassLine, animatedLineStyle]} />

      <Animated.View style={[styles.taglineWrapper, animatedTaglineStyle]}>
        <Text variant="body" color="text2" style={styles.tagline}>
          A quiet ledger for your money.
        </Text>
      </Animated.View>
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: colors.bg,
    alignItems: 'center',
    justifyContent: 'center',
    paddingHorizontal: space.xl,
  },
  wordmarkWrapper: {
    alignItems: 'center',
  },
  brassLine: {
    width: space.huge,
    height: componentSizes.dividerHeight,
    backgroundColor: colors.accent,
    marginTop: space.sm,
    marginBottom: space.md,
  },
  taglineWrapper: {
    alignItems: 'center',
  },
  tagline: {
    textAlign: 'center',
  },
});
