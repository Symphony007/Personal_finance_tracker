import React, { useEffect, useState } from 'react';
import {
  View,
  Pressable,
  StyleSheet,
  Dimensions,
  BackHandler,
} from 'react-native';
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withTiming,
  withSpring,
  runOnJS,
  useReducedMotion,
} from 'react-native-reanimated';
import { Gesture, GestureDetector } from 'react-native-gesture-handler';
import { useSafeAreaInsets } from 'react-native-safe-area-context';
import {
  colors,
  space,
  radius,
  duration,
  easeOut,
  spring,
  componentSizes,
  gestureThresholds,
  minTouch,
} from '../design/theme';

export interface SheetProps {
  visible: boolean;
  onClose: () => void;
  header?: React.ReactNode;
  children: React.ReactNode;
}

const SCREEN_HEIGHT = Dimensions.get('window').height;

export function Sheet({ visible, onClose, header, children }: SheetProps) {
  const [mounted, setMounted] = useState(visible);
  const translateY = useSharedValue(SCREEN_HEIGHT);
  const backdropOpacity = useSharedValue(0);
  const reducedMotion = useReducedMotion();
  const insets = useSafeAreaInsets();

  useEffect(() => {
    if (!visible) return;
    const onBackPress = () => {
      onClose();
      return true;
    };
    const subscription = BackHandler.addEventListener(
      'hardwareBackPress',
      onBackPress
    );
    return () => subscription.remove();
  }, [visible, onClose]);

  useEffect(() => {
    if (visible) {
      setMounted(true);
      if (reducedMotion) {
        translateY.value = 0;
        backdropOpacity.value = 1;
      } else {
        backdropOpacity.value = withTiming(1, {
          duration: duration.base,
          easing: easeOut,
        });
        translateY.value = withSpring(0, spring);
      }
    } else if (mounted) {
      const onFinished = () => {
        setMounted(false);
      };
      if (reducedMotion) {
        translateY.value = SCREEN_HEIGHT;
        backdropOpacity.value = 0;
        setMounted(false);
      } else {
        backdropOpacity.value = withTiming(0, {
          duration: duration.fast,
          easing: easeOut,
        });
        translateY.value = withTiming(
          SCREEN_HEIGHT,
          {
            duration: duration.base,
            easing: easeOut,
          },
          (finished) => {
            if (finished) {
              runOnJS(onFinished)();
            }
          }
        );
      }
    }
  }, [visible, reducedMotion]);

  const handleClose = () => {
    onClose();
  };

  const panGesture = Gesture.Pan()
    .onUpdate((e) => {
      'worklet';
      if (e.translationY > 0) {
        translateY.value = e.translationY;
      }
    })
    .onEnd((e) => {
      'worklet';
      if (
        e.translationY > gestureThresholds.sheetDismissDistance ||
        e.velocityY > gestureThresholds.sheetDismissVelocity
      ) {
        translateY.value = withTiming(
          SCREEN_HEIGHT,
          {
            duration: duration.fast,
            easing: easeOut,
          },
          (finished) => {
            if (finished) {
              runOnJS(handleClose)();
            }
          }
        );
        backdropOpacity.value = withTiming(0, {
          duration: duration.fast,
          easing: easeOut,
        });
      } else {
        translateY.value = withSpring(0, spring);
      }
    });

  const animatedBackdropStyle = useAnimatedStyle(() => ({
    opacity: backdropOpacity.value,
  }));

  const animatedPanelStyle = useAnimatedStyle(() => ({
    transform: [{ translateY: translateY.value }],
  }));

  if (!mounted) {
    return null;
  }

  return (
    <View style={StyleSheet.absoluteFill} pointerEvents="box-none">
      <Animated.View style={[styles.backdrop, animatedBackdropStyle]}>
        <Pressable
          style={StyleSheet.absoluteFill}
          onPress={onClose}
          accessibilityRole="button"
          accessibilityLabel="Close sheet"
        />
      </Animated.View>

      <Animated.View
        style={[
          styles.panel,
          {
            maxHeight: SCREEN_HEIGHT * componentSizes.sheetMaxHeightRatio,
            paddingBottom: Math.max(insets.bottom, space.lg),
          },
          animatedPanelStyle,
        ]}
      >
        <GestureDetector gesture={panGesture}>
          <View style={styles.dragZone}>
            <View style={styles.handleContainer}>
              <View style={styles.handle} />
            </View>
            {header}
          </View>
        </GestureDetector>
        {children}
      </Animated.View>
    </View>
  );
}

const styles = StyleSheet.create({
  backdrop: {
    position: 'absolute',
    top: 0,
    bottom: 0,
    left: 0,
    right: 0,
    backgroundColor: colors.backdrop,
  },
  panel: {
    position: 'absolute',
    bottom: 0,
    left: 0,
    right: 0,
    backgroundColor: colors.surface2,
    borderTopLeftRadius: radius.sheet,
    borderTopRightRadius: radius.sheet,
    paddingTop: space.sm,
    overflow: 'hidden',
  },
  dragZone: {
    width: '100%',
  },
  handleContainer: {
    width: '100%',
    alignItems: 'center',
    paddingVertical: space.sm,
    minHeight: minTouch / 2,
  },
  handle: {
    width: componentSizes.sheetHandleWidth,
    height: componentSizes.sheetHandleHeight,
    borderRadius: radius.pill,
    backgroundColor: colors.lineStrong,
  },
});
