import React, { useEffect, useState, memo } from 'react';
import {
  View,
  Pressable,
  StyleSheet,
  Dimensions,
  BackHandler,
  StyleProp,
  ViewStyle,
} from 'react-native';
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withTiming,
  withSpring,
  withDelay,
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
  springSoft,
  componentSizes,
  gestureThresholds,
} from '../design/theme';
import { useDebugFlags } from '../dev/debugFlags';

export interface SheetProps {
  visible: boolean;
  onClose: () => void;
  header?: React.ReactNode;
  children: React.ReactNode;
  maxHeightRatio?: number;
  disableStagger?: boolean;
  contentStyle?: StyleProp<ViewStyle>;
}

const SCREEN_HEIGHT = Dimensions.get('window').height;

interface StaggerChildProps {
  children: React.ReactNode;
  index: number;
  visible: boolean;
  allowSpring: boolean;
}

const StaggerChild = memo(function StaggerChild({
  children,
  index,
  visible,
  allowSpring,
}: StaggerChildProps) {
  const childTranslateY = useSharedValue(allowSpring && index < 5 ? 12 : 0);
  const childOpacity = useSharedValue(allowSpring && index < 5 ? 0 : 1);

  useEffect(() => {
    if (visible && allowSpring && index < 5) {
      const delay = index * 40;
      childTranslateY.value = withDelay(delay, withSpring(0, springSoft));
      childOpacity.value = withDelay(delay, withTiming(1, { duration: 160 }));
    } else {
      childTranslateY.value = 0;
      childOpacity.value = 1;
    }
  }, [visible, allowSpring, index, childTranslateY, childOpacity]);

  const animatedStyle = useAnimatedStyle(() => ({
    transform: [{ translateY: childTranslateY.value }],
    opacity: childOpacity.value,
  }));

  return <Animated.View style={animatedStyle}>{children}</Animated.View>;
});

export function Sheet({
  visible,
  onClose,
  header,
  children,
  maxHeightRatio,
  disableStagger = false,
  contentStyle,
}: SheetProps) {
  const [mounted, setMounted] = useState(visible);
  const translateY = useSharedValue(SCREEN_HEIGHT);
  const backdropOpacity = useSharedValue(0);
  const reducedMotion = useReducedMotion();
  const insets = useSafeAreaInsets();

  let bouncyEnabled = true;
  try {
    const { flags } = useDebugFlags();
    bouncyEnabled = flags.bouncyMotion;
  } catch {
    // Default to true
  }

  const allowSpring = bouncyEnabled && !reducedMotion;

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
        if (allowSpring) {
          translateY.value = withSpring(0, springSoft);
        } else {
          translateY.value = withTiming(0, { duration: 120 });
        }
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
  }, [visible, reducedMotion, allowSpring, mounted, translateY, backdropOpacity]);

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
        if (allowSpring) {
          translateY.value = withSpring(0, springSoft);
        } else {
          translateY.value = withTiming(0, { duration: 120 });
        }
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

  const childArray = React.Children.toArray(children);

  return (
    <View style={[StyleSheet.absoluteFill, styles.sheetContainer]} pointerEvents="box-none">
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
            maxHeight: SCREEN_HEIGHT * (maxHeightRatio ?? componentSizes.sheetMaxHeightRatio),
            paddingBottom: Math.max(insets.bottom, space.md),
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

        <View style={[styles.content, contentStyle]}>
          {disableStagger
            ? children
            : childArray.map((child, idx) => (
                <StaggerChild
                  key={idx}
                  index={idx}
                  visible={visible}
                  allowSpring={allowSpring}
                >
                  {child}
                </StaggerChild>
              ))}
        </View>
      </Animated.View>
    </View>
  );
}

const styles = StyleSheet.create({
  sheetContainer: {
    ...StyleSheet.absoluteFill,
    zIndex: 100,
    elevation: 100,
  },
  backdrop: {
    ...StyleSheet.absoluteFill,
    backgroundColor: colors.backdrop,
  },
  panel: {
    position: 'absolute',
    bottom: 0,
    left: 0,
    right: 0,
    backgroundColor: colors.surface1,
    borderTopLeftRadius: radius.sheet,
    borderTopRightRadius: radius.sheet,
    borderWidth: 1,
    borderColor: colors.lineStrong,
    borderBottomWidth: 0,
    overflow: 'hidden',
  },
  dragZone: {
    width: '100%',
  },
  handleContainer: {
    width: '100%',
    height: 24,
    alignItems: 'center',
    justifyContent: 'center',
  },
  handle: {
    width: componentSizes.sheetHandleWidth,
    height: componentSizes.sheetHandleHeight,
    borderRadius: radius.pill,
    backgroundColor: colors.lineStrong,
  },
  content: {
    paddingHorizontal: space.lg,
    paddingTop: space.xs,
  },
});
