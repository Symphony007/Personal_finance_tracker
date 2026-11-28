import React from 'react';
import { Stack, Redirect } from 'expo-router';
import { useAuth } from '../../src/auth/AuthContext';
import { colors } from '../../src/design/theme';

export default function AuthLayout() {
  const { status } = useAuth();

  // If signed in, force to app group
  if (status === 'signedIn') {
    return <Redirect href="/(app)/(tabs)" />;
  }

  return (
    <Stack
      screenOptions={{
        headerShown: false,
        contentStyle: { backgroundColor: colors.bg },
        animation: 'slide_from_right',
      }}
    />
  );
}
