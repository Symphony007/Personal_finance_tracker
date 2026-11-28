import React from 'react';
import { View, StyleSheet } from 'react-native';
import { useRouter } from 'expo-router';
import Animated, { FadeInDown, ReduceMotion } from 'react-native-reanimated';
import { space, duration } from '../../src/design/theme';
import { Screen } from '../../src/components/Screen';
import { Text } from '../../src/components/Text';
import { Button } from '../../src/components/Button';
import { Row } from '../../src/components/Row';
import { useAuth } from '../../src/auth/AuthContext';

export default function PlaceholderAppScreen() {
  const router = useRouter();
  const { profile, opening, signOut } = useAuth();

  const firstName = profile?.name ? profile.name.split(' ')[0] : 'Friend';
  const bankAmount = opening?.bankMinor ?? 0;
  const cashAmount = opening?.cashMinor ?? 0;

  return (
    <Screen scroll style={styles.container}>
      <Animated.View
        entering={FadeInDown.duration(duration.base)
          .delay(0)
          .reduceMotion(ReduceMotion.System)}
        style={styles.header}
      >
        <Text variant="title" color="text1">
          {`Hello, ${firstName}`}
        </Text>
        <Text variant="body" color="text2" style={styles.subtitle}>
          The real app starts in Stage 3.
        </Text>
      </Animated.View>

      <Animated.View
        entering={FadeInDown.duration(duration.base)
          .delay(60)
          .reduceMotion(ReduceMotion.System)}
        style={styles.balanceSection}
      >
        <Text variant="label" color="text2" style={styles.sectionLabel}>
          Opening Balances
        </Text>

        <Row
          title="Bank and UPI"
          subtitle="Initial setup balance"
          amountMinor={bankAmount}
          tone="neutral"
          showDot={true}
          hideZeroFraction={true}
        />
        <Row
          title="Cash"
          subtitle="Initial cash in hand"
          amountMinor={cashAmount}
          tone="neutral"
          showDot={true}
          hideZeroFraction={true}
        />
      </Animated.View>

      <Animated.View
        entering={FadeInDown.duration(duration.base)
          .delay(120)
          .reduceMotion(ReduceMotion.System)}
        style={styles.actions}
      >
        <Button
          label="Open design gallery"
          variant="secondary"
          onPress={() => router.push('/gallery')}
          style={styles.galleryButton}
        />
        <Button
          label="Sign out"
          variant="ghost"
          onPress={async () => {
            await signOut();
            router.replace('/(auth)/welcome');
          }}
          style={styles.signOutButton}
        />
      </Animated.View>
    </Screen>
  );
}

const styles = StyleSheet.create({
  container: {
    justifyContent: 'space-between',
  },
  header: {
    paddingTop: space.xl,
    paddingBottom: space.xl,
  },
  subtitle: {
    marginTop: space.xs,
  },
  balanceSection: {
    marginVertical: space.xl,
  },
  sectionLabel: {
    marginBottom: space.sm,
  },
  actions: {
    gap: space.sm,
    paddingBottom: space.md,
  },
  galleryButton: {
    width: '100%',
  },
  signOutButton: {
    width: '100%',
  },
});
