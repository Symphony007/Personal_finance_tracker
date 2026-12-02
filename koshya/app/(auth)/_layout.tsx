import React from 'react';
import { Stack, Redirect } from 'expo-router';
import { useAuth } from '../../src/auth/AuthContext';
import { OwnerMismatchScreen } from '../../src/components/OwnerMismatchScreen';
import { colors } from '../../src/design/theme';

export default function AuthLayout() {
  const {
    status,
    ownerMismatch,
    resolveOwnerMismatchWipeAndContinue,
    cancelOwnerMismatch,
  } = useAuth();

  if (ownerMismatch) {
    return (
      <OwnerMismatchScreen
        existingOwnerId={ownerMismatch.existingOwnerId}
        incomingEmail={ownerMismatch.incomingUser.email}
        onWipeAndContinue={resolveOwnerMismatchWipeAndContinue}
        onCancel={cancelOwnerMismatch}
      />
    );
  }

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
