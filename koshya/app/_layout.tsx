import React, { useEffect, useState } from 'react';
import { useFonts } from 'expo-font';
import { InstrumentSerif_400Regular } from '@expo-google-fonts/instrument-serif';
import {
  Geist_300Light,
  Geist_400Regular,
  Geist_500Medium,
} from '@expo-google-fonts/geist';
import * as SplashScreen from 'expo-splash-screen';
import { GestureHandlerRootView } from 'react-native-gesture-handler';
import { SafeAreaProvider } from 'react-native-safe-area-context';
import { StatusBar } from 'expo-status-bar';
import { Stack } from 'expo-router';
import { AuthProvider } from '../src/auth/AuthContext';
import { DebugFlagsProvider } from '../src/dev/debugFlags';
import { DatabaseRecoveryScreen } from '../src/components/DatabaseRecoveryScreen';
import {
  DbBootState,
  getBootState,
  initializeDatabase,
  subscribeBootState,
} from '../src/db/databaseService';
import { colors } from '../src/design/theme';

SplashScreen.preventAutoHideAsync();

export default function RootLayout() {
  const [fontsLoaded, fontError] = useFonts({
    InstrumentSerif_400Regular,
    Geist_300Light,
    Geist_400Regular,
    Geist_500Medium,
  });
  const [dbState, setDbState] = useState<DbBootState>(() => {
    const current = getBootState();
    return current.status === 'uninitialized' ? initializeDatabase() : current;
  });

  useEffect(() => {
    const unsub = subscribeBootState(() => {
      setDbState(getBootState());
    });
    if (getBootState().status === 'uninitialized') {
      setDbState(initializeDatabase());
    }
    return unsub;
  }, []);

  useEffect(() => {
    if (fontsLoaded || fontError) {
      SplashScreen.hideAsync().catch(() => {});
    }
  }, [fontsLoaded, fontError]);

  if (!fontsLoaded && !fontError) {
    return null;
  }

  if (dbState.status !== 'ready') {
    return (
      <GestureHandlerRootView style={{ flex: 1, backgroundColor: colors.bg }}>
        <SafeAreaProvider>
          <StatusBar style="light" />
          <DatabaseRecoveryScreen
            bootState={dbState}
            onRetry={() => setDbState(initializeDatabase())}
          />
        </SafeAreaProvider>
      </GestureHandlerRootView>
    );
  }

  return (
    <GestureHandlerRootView style={{ flex: 1, backgroundColor: colors.bg }}>
      <SafeAreaProvider>
        <AuthProvider>
          <DebugFlagsProvider>
            <StatusBar style="light" />
            <Stack
              screenOptions={{
                headerShown: false,
                contentStyle: { backgroundColor: colors.bg },
                animation: 'fade',
              }}
            />
          </DebugFlagsProvider>
        </AuthProvider>
      </SafeAreaProvider>
    </GestureHandlerRootView>
  );
}
