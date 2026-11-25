/**
 * Root Application Layout.
 * Loads Geist fonts, handles Android BackHandler, and provides global providers.
 */

import React, { useEffect } from 'react'
import { StyleSheet, BackHandler } from 'react-native'
import { StatusBar } from 'expo-status-bar'
import { Stack, useRouter, usePathname } from 'expo-router'
import { useFonts } from 'expo-font'
import * as SplashScreen from 'expo-splash-screen'
import { SafeAreaProvider } from 'react-native-safe-area-context'
import { GestureHandlerRootView } from 'react-native-gesture-handler'
import { DataProviderWrapper } from '../src/data/context'
import { ToastProvider } from '../src/components/Toast'
import { TOKENS } from '../src/theme/tokens'

import { SheetProvider } from '../src/components/SheetContext'
import { AppOpeningAnimation } from '../src/components/AppOpeningAnimation'
import { BalanceMaskProvider } from '../src/context/BalanceMaskContext'

export default function RootLayout() {
  const router = useRouter()
  const pathname = usePathname()

  const [fontsLoaded] = useFonts({
    'Geist-Regular': require('../assets/fonts/Geist-Regular.otf'),
    'Geist-Medium': require('../assets/fonts/Geist-Medium.otf'),
    'Geist-SemiBold': require('../assets/fonts/Geist-SemiBold.otf'),
  })

  // Unconditionally dismiss any native splash screen as soon as React mounts
  useEffect(() => {
    SplashScreen.hideAsync().catch(() => {})
  }, [fontsLoaded])

  // Android Back Button handling:
  // Only exit app if at root (Home), otherwise pop back
  useEffect(() => {
    const onBackPress = () => {
      if (pathname === '/' || pathname === '/index') {
        return false // Allow default OS behavior (exit app)
      }
      router.back()
      return true
    }

    const subscription = BackHandler.addEventListener('hardwareBackPress', onBackPress)
    return () => subscription.remove()
  }, [pathname, router])

  return (
    <GestureHandlerRootView style={styles.container}>
      <SafeAreaProvider>
        <DataProviderWrapper>
          <ToastProvider>
            <BalanceMaskProvider>
              <SheetProvider>
                <StatusBar style="light" />
                <AppOpeningAnimation isReady={fontsLoaded}>
                  <Stack
                    screenOptions={{
                      headerShown: false,
                      contentStyle: { backgroundColor: TOKENS.colors.canvas },
                      animation: 'fade',
                    }}
                  >
                    <Stack.Screen name="(tabs)" options={{ headerShown: false }} />
                    <Stack.Screen
                      name="profile"
                      options={{
                        headerShown: false,
                        animation: 'slide_from_right',
                      }}
                    />
                  </Stack>
                </AppOpeningAnimation>
              </SheetProvider>
            </BalanceMaskProvider>
          </ToastProvider>
        </DataProviderWrapper>
      </SafeAreaProvider>
    </GestureHandlerRootView>
  )
}

const styles = StyleSheet.create({
  container: {
    flex: 1,
    backgroundColor: TOKENS.colors.canvas,
  },
})
