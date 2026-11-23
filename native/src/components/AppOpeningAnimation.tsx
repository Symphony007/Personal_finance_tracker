/**
 * AppOpeningAnimation component:
 * Ultra-smooth, hardware-accelerated app launch animation.
 * Features:
 * - Seamless handoff from native splash (zero flash)
 * - Glowing geometric brand emblem with soft ambient aura
 * - Silky spring scaling and typography reveal
 * - Damped curtain unveil into the main application
 * - Automatically unmounts after completion (zero residual memory / CPU usage)
 * - Fast tap-to-skip support
 */

import React, { useEffect, useState, useCallback } from 'react'
import { StyleSheet, View, Text, Pressable, Dimensions } from 'react-native'
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withTiming,
  withSpring,
  withDelay,
  withSequence,
  runOnJS,
  Easing,
} from 'react-native-reanimated'
import * as SplashScreen from 'expo-splash-screen'
import * as Haptics from 'expo-haptics'
import Svg, { Path, Circle, Defs, LinearGradient, Stop } from 'react-native-svg'
import { TOKENS } from '../theme/tokens'

const { width: SCREEN_WIDTH, height: SCREEN_HEIGHT } = Dimensions.get('window')

interface AppOpeningAnimationProps {
  isReady: boolean
  children: React.ReactNode
}

const LOGO_SPRING = {
  damping: 15,
  stiffness: 150,
  mass: 0.8,
}

const APP_ENTRANCE_SPRING = {
  damping: 22,
  stiffness: 220,
  mass: 0.85,
}

export function AppOpeningAnimation({ isReady, children }: AppOpeningAnimationProps) {
  const [isFinished, setIsFinished] = useState(false)

  // Animation shared values
  const logoScale = useSharedValue(0.78)
  const logoOpacity = useSharedValue(0)
  const textTranslateY = useSharedValue(14)
  const textOpacity = useSharedValue(0)
  const auraScale = useSharedValue(0.75)
  const auraOpacity = useSharedValue(0)
  const overlayOpacity = useSharedValue(1)
  const appScale = useSharedValue(0.97)
  const appTranslateY = useSharedValue(10)
  const appOpacity = useSharedValue(0.6)

  const finishAnimation = useCallback(() => {
    setIsFinished(true)
  }, [])

  // Absolute safety timeout: Ensure the launch animation ALWAYS completes
  // even if Reanimated UI thread frames drop or callbacks are missed
  useEffect(() => {
    const safetyTimer = setTimeout(() => {
      setIsFinished(true)
    }, 1100)
    return () => clearTimeout(safetyTimer)
  }, [])

  useEffect(() => {
    if (!isReady) return

    // 1. Immediately hide native splash now that our seamless dark canvas is ready
    SplashScreen.hideAsync().catch(() => {})

    // Optional subtle haptic pulse on cold boot
    try {
      Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light).catch(() => {})
    } catch {}

    // 2. Logo & Emblem Entrance (0ms -> 380ms)
    logoScale.value = withSpring(1, LOGO_SPRING)
    logoOpacity.value = withTiming(1, { duration: 320, easing: Easing.out(Easing.cubic) })

    // Glow aura breathe
    auraScale.value = withSequence(
      withTiming(1.3, { duration: 420, easing: Easing.out(Easing.quad) }),
      withTiming(1.15, { duration: 250, easing: Easing.inOut(Easing.quad) })
    )
    auraOpacity.value = withSequence(
      withTiming(0.4, { duration: 350 }),
      withTiming(0.2, { duration: 300 })
    )

    // Typography slide up
    textTranslateY.value = withDelay(100, withSpring(0, LOGO_SPRING))
    textOpacity.value = withDelay(100, withTiming(1, { duration: 300 }))

    // 3. Luxurious Curtain Unveil (starts at ~650ms)
    logoScale.value = withDelay(
      620,
      withTiming(1.18, { duration: 320, easing: Easing.bezier(0.16, 1, 0.3, 1) })
    )
    logoOpacity.value = withDelay(620, withTiming(0, { duration: 260 }))
    textOpacity.value = withDelay(620, withTiming(0, { duration: 220 }))
    auraOpacity.value = withDelay(620, withTiming(0, { duration: 240 }))

    // App screen settles into full focus
    appScale.value = withDelay(620, withSpring(1, APP_ENTRANCE_SPRING))
    appTranslateY.value = withDelay(620, withSpring(0, APP_ENTRANCE_SPRING))
    appOpacity.value = withDelay(620, withTiming(1, { duration: 340 }))

    // Backdrop fades away completely
    overlayOpacity.value = withDelay(
      640,
      withTiming(0, { duration: 340, easing: Easing.out(Easing.quad) }, () => {
        runOnJS(finishAnimation)()
      })
    )

    // Fallback unmount trigger
    const unmountTimer = setTimeout(() => {
      finishAnimation()
    }, 980)

    return () => clearTimeout(unmountTimer)
  }, [isReady, finishAnimation])

  // Fast skip if tapped during opening
  const handleQuickSkip = () => {
    if (isFinished) return
    overlayOpacity.value = withTiming(0, { duration: 180 }, () => {
      runOnJS(finishAnimation)()
    })
    appScale.value = withTiming(1, { duration: 180 })
    appTranslateY.value = withTiming(0, { duration: 180 })
    appOpacity.value = withTiming(1, { duration: 180 })
  }

  const logoAnimatedStyle = useAnimatedStyle(() => ({
    transform: [{ scale: logoScale.value }],
    opacity: logoOpacity.value,
  }))

  const textAnimatedStyle = useAnimatedStyle(() => ({
    transform: [{ translateY: textTranslateY.value }],
    opacity: textOpacity.value,
  }))

  const auraAnimatedStyle = useAnimatedStyle(() => ({
    transform: [{ scale: auraScale.value }],
    opacity: auraOpacity.value,
  }))

  const overlayAnimatedStyle = useAnimatedStyle(() => ({
    opacity: overlayOpacity.value,
  }))

  const appAnimatedStyle = useAnimatedStyle(() => ({
    flex: 1,
    opacity: appOpacity.value,
    transform: [
      { scale: appScale.value },
      { translateY: appTranslateY.value },
    ],
  }))

  if (isFinished) {
    return <View style={styles.root}>{children}</View>
  }

  return (
    <View style={styles.root}>
      {/* Underlying App Screen with Spring Entrance */}
      <Animated.View style={appAnimatedStyle}>
        {children}
      </Animated.View>

      {/* Launch Overlay (Unmounts permanently once animation completes) */}
      {!isFinished && (
        <Animated.View
          style={[styles.overlay, overlayAnimatedStyle]}
          pointerEvents={isFinished ? 'none' : 'auto'}
        >
          <Pressable style={styles.contentCenter} onPress={handleQuickSkip}>
            {/* Ambient Radial Glow Aura */}
            <Animated.View style={[styles.aura, auraAnimatedStyle]} />

            {/* Glowing Brand Squircle Emblem */}
            <Animated.View style={[styles.emblemContainer, logoAnimatedStyle]}>
              <Svg width={44} height={44} viewBox="0 0 44 44" fill="none">
                <Defs>
                  <LinearGradient
                    id="limeGrad"
                    x1="4"
                    y1="4"
                    x2="40"
                    y2="40"
                    gradientUnits="userSpaceOnUse"
                  >
                    <Stop stopColor="#d4ff59" />
                    <Stop offset="1" stopColor="#9be524" />
                  </LinearGradient>
                  <LinearGradient
                    id="whiteGrad"
                    x1="4"
                    y1="4"
                    x2="40"
                    y2="40"
                    gradientUnits="userSpaceOnUse"
                  >
                    <Stop stopColor="#FFFFFF" />
                    <Stop offset="1" stopColor="#A1A1A6" />
                  </LinearGradient>
                </Defs>

                {/* Upper Arc in Metallic White */}
                <Path
                  d="M12 22C12 15.3726 17.3726 10 24 10C27.8 10 31.2 11.8 33.2 14.5"
                  stroke="url(#whiteGrad)"
                  strokeWidth="3.2"
                  strokeLinecap="round"
                />

                {/* Lower Sweeping Arc in Radiant Lime */}
                <Path
                  d="M32 22C32 28.6274 26.6274 34 20 34C16.2 34 12.8 32.2 10.8 29.5"
                  stroke="url(#limeGrad)"
                  strokeWidth="3.2"
                  strokeLinecap="round"
                />

                {/* Central Sparkling Node */}
                <Circle cx="22" cy="22" r="3.2" fill="#d4ff59" />

                {/* Ascending Trajectory Spark Arrow */}
                <Path
                  d="M27 12L33.5 14L32 20.5"
                  stroke="url(#limeGrad)"
                  strokeWidth="2.8"
                  strokeLinecap="round"
                  strokeLinejoin="round"
                />
              </Svg>
            </Animated.View>

            {/* Brand Title and Tagline */}
            <Animated.View style={[styles.textBlock, textAnimatedStyle]}>
              <Text style={styles.brandTitle}>KOSHYA</Text>
              <Text style={styles.brandSubtitle}>PERSONAL WEALTH</Text>
            </Animated.View>
          </Pressable>
        </Animated.View>
      )}
    </View>
  )
}

const styles = StyleSheet.create({
  root: {
    flex: 1,
    backgroundColor: TOKENS.colors.canvas,
  },
  overlay: {
    ...StyleSheet.absoluteFill,
    backgroundColor: TOKENS.colors.canvas,
    alignItems: 'center',
    justifyContent: 'center',
    zIndex: 99999,
  },
  contentCenter: {
    alignItems: 'center',
    justifyContent: 'center',
    width: '100%',
    height: '100%',
  },
  aura: {
    position: 'absolute',
    width: 150,
    height: 150,
    borderRadius: 75,
    backgroundColor: 'rgba(200, 245, 66, 0.22)',
  },
  emblemContainer: {
    width: 82,
    height: 82,
    borderRadius: 26,
    backgroundColor: '#16181a',
    borderWidth: 1.2,
    borderColor: 'rgba(255, 255, 255, 0.12)',
    alignItems: 'center',
    justifyContent: 'center',
    shadowColor: '#000',
    shadowOffset: { width: 0, height: 12 },
    shadowOpacity: 0.55,
    shadowRadius: 20,
    elevation: 12,
  },
  textBlock: {
    alignItems: 'center',
    marginTop: 22,
  },
  brandTitle: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 22,
    letterSpacing: 7,
    color: '#EDEDEC',
  },
  brandSubtitle: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 10.5,
    letterSpacing: 3.5,
    color: TOKENS.colors.textSubtle,
    marginTop: 6,
  },
})
