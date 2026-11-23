/**
 * Tabs layout with CustomTabBar, smart FAB routing,
 * horizontal swipe motion to switch tabs (left/right),
 * and buttery smooth spring slide scene transitions.
 * Fully preloaded with lazy: false & freezeOnBlur: true for instant 0ms switching.
 */

import React, { useRef, useCallback, useMemo } from 'react'
import { View, StyleSheet, Dimensions } from 'react-native'
import { Tabs, usePathname, useRouter } from 'expo-router'
import { GestureDetector, Gesture } from 'react-native-gesture-handler'
import { runOnJS } from 'react-native-reanimated'
import * as Haptics from 'expo-haptics'
import type { BottomTabNavigationOptions } from '@react-navigation/bottom-tabs'
import { CustomTabBar } from '../../src/components/CustomTabBar'
import { useSheets } from '../../src/components/SheetContext'
import { TOKENS } from '../../src/theme/tokens'

type SceneInterpolator = NonNullable<BottomTabNavigationOptions['sceneStyleInterpolator']>

const TAB_ROUTES = [
  '/',
  '/(tabs)/spending',
  '/(tabs)/portfolio',
  '/(tabs)/insights',
] as const

const screenWidth = Dimensions.get('window').width

/**
 * Snappy, smooth sliding transition interpolator for tab scenes.
 * Slides and subtly cross-fades content proportionally to tab direction.
 */
const forSmoothSlide: SceneInterpolator = ({ current }) => ({
  sceneStyle: {
    opacity: current.progress.interpolate({
      inputRange: [-1, -0.3, 0, 0.3, 1],
      outputRange: [0, 0.75, 1, 0.75, 0],
    }),
    transform: [
      {
        translateX: current.progress.interpolate({
          inputRange: [-1, 0, 1],
          outputRange: [-screenWidth * 0.25, 0, screenWidth * 0.25],
        }),
      },
    ],
  },
})

const smoothSpringSpec = {
  animation: 'spring' as const,
  config: {
    stiffness: 1100,
    damping: 65,
    mass: 0.8,
    overshootClamping: true,
    restDisplacementThreshold: 0.01,
    restSpeedThreshold: 0.01,
  },
}

export default function TabsLayout() {
  const pathname = usePathname()
  const router = useRouter()
  const { openAddExpense, openAddAsset } = useSheets()

  const isNavigatingRef = useRef(false)

  const getCurrentIndex = useCallback((path: string): number => {
    if (path.includes('insights')) return 3
    if (path.includes('portfolio')) return 2
    if (path.includes('spending')) return 1
    return 0
  }, [])

  const currentIndex = getCurrentIndex(pathname)
  const currentIndexRef = useRef(currentIndex)
  currentIndexRef.current = currentIndex

  const handleFabPress = () => {
    if (pathname.includes('portfolio')) {
      openAddAsset()
    } else {
      openAddExpense()
    }
  }

  const navigateToTab = useCallback(
    (index: number) => {
      if (isNavigatingRef.current) return
      if (index >= 0 && index < TAB_ROUTES.length) {
        isNavigatingRef.current = true
        try {
          Haptics.selectionAsync()
        } catch {
          // Safe fallback if haptics unavailable
        }
        router.navigate(TAB_ROUTES[index])
        setTimeout(() => {
          isNavigatingRef.current = false
        }, 160)
      }
    },
    [router]
  )

  const handleSwipeLeft = useCallback(() => {
    // Swiping left moves to the next tab to the right
    const current = currentIndexRef.current
    if (current < TAB_ROUTES.length - 1) {
      navigateToTab(current + 1)
    }
  }, [navigateToTab])

  const handleSwipeRight = useCallback(() => {
    // Swiping right moves to the previous tab to the left
    const current = currentIndexRef.current
    if (current > 0) {
      navigateToTab(current - 1)
    }
  }, [navigateToTab])

  const panGesture = useMemo(
    () =>
      Gesture.Pan()
        .activeOffsetX([-15, 15])
        .failOffsetY([-25, 25])
        .onEnd((event) => {
          'worklet'
          if (event.translationX < -30 || event.velocityX < -300) {
            runOnJS(handleSwipeLeft)()
          } else if (event.translationX > 30 || event.velocityX > 300) {
            runOnJS(handleSwipeRight)()
          }
        }),
    [handleSwipeLeft, handleSwipeRight]
  )

  return (
    <GestureDetector gesture={panGesture}>
      <View style={styles.container}>
        <Tabs
          tabBar={(props) => <CustomTabBar {...props} onFabPress={handleFabPress} />}
          screenOptions={{
            headerShown: false,
            lazy: false,
            freezeOnBlur: true,
            animation: 'shift',
            sceneStyleInterpolator: forSmoothSlide,
            transitionSpec: smoothSpringSpec,
            sceneStyle: { backgroundColor: TOKENS.colors.canvas },
          }}
        >
          <Tabs.Screen name="index" options={{ title: 'Home' }} />
          <Tabs.Screen name="spending" options={{ title: 'Spending' }} />
          <Tabs.Screen name="portfolio" options={{ title: 'Portfolio' }} />
          <Tabs.Screen name="insights" options={{ title: 'Insights' }} />
        </Tabs>
      </View>
    </GestureDetector>
  )
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: TOKENS.colors.canvas,
  },
})
