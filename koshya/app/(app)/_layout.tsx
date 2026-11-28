import React from 'react';
import { Stack, Redirect } from 'expo-router';
import { useAuth } from '../../src/auth/AuthContext';
import { useDebugFlags } from '../../src/dev/debugFlags';
import { colors } from '../../src/design/theme';

export default function AppLayout() {
  const { status } = useAuth();
  const { isLoaded: debugFlagsLoaded } = useDebugFlags();

  if (status === 'signedOut') {
    return <Redirect href="/(auth)/welcome" />;
  }

  if (status === 'needsSetup') {
    return <Redirect href="/(auth)/setup" />;
  }

  if (!debugFlagsLoaded) {
    return null;
  }

  return (
    <Stack
      screenOptions={{
        headerShown: false,
        contentStyle: { backgroundColor: colors.bg },
        animation: 'fade',
      }}
    >
      <Stack.Screen name="(tabs)" />
    </Stack>
  );
}
