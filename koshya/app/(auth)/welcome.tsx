import React from 'react';
import { View, StyleSheet } from 'react-native';
import { useRouter } from 'expo-router';
import Animated from 'react-native-reanimated';
import {
  space,
  createSpringEntrance,
} from '../../src/design/theme';
import { Screen } from '../../src/components/Screen';
import { Wordmark } from '../../src/components/Wordmark';
import { Text } from '../../src/components/Text';
import { Button } from '../../src/components/Button';
import { LedgerPreview } from '../../src/components/LedgerPreview';

export default function WelcomeScreen() {
  const router = useRouter();

  return (
    <Screen scroll={false} style={styles.container}>
      {/* 1. Small Wordmark at top */}
      <Animated.View
        entering={createSpringEntrance(0)}
        style={styles.topRow}
      >
        <Wordmark variant="title" />
      </Animated.View>

      {/* 2. Ledger Preview in upper-middle */}
      <Animated.View entering={createSpringEntrance(1)} style={styles.ledgerWrapper}>
        <LedgerPreview />
      </Animated.View>

      {/* 3. Headline & Body */}
      <View style={styles.copyWrapper}>
        <Animated.View entering={createSpringEntrance(2)}>
          <Text variant="display" color="text1" style={styles.headline}>
            Know where your money goes.
          </Text>
        </Animated.View>

        <Animated.View entering={createSpringEntrance(3)}>
          <Text variant="body" color="text2" style={styles.body}>
            Track spending, follow your investments, and understand both. Private, and free.
          </Text>
        </Animated.View>
      </View>

      {/* 4. Actions at bottom */}
      <Animated.View
        entering={createSpringEntrance(4)}
        style={styles.actions}
      >
        <Button
          label="Get started"
          variant="primary"
          onPress={() => router.push('/(auth)/sign-up')}
          style={styles.primaryButton}
        />
        <Button
          label="I already have an account"
          variant="ghost"
          onPress={() => router.push('/(auth)/sign-in')}
        />
      </Animated.View>
    </Screen>
  );
}

const styles = StyleSheet.create({
  container: {
    justifyContent: 'space-between',
  },
  topRow: {
    paddingTop: space.sm,
    paddingBottom: space.xs,
  },
  ledgerWrapper: {
    flex: 1,
    justifyContent: 'center',
    marginVertical: space.sm,
  },
  copyWrapper: {
    marginBottom: space.lg,
  },
  headline: {
    marginBottom: space.sm,
  },
  body: {
    lineHeight: 24,
  },
  actions: {
    gap: space.sm,
    paddingBottom: space.xs,
  },
  primaryButton: {
    width: '100%',
  },
});
