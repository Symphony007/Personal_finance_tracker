import React, { useState } from 'react';
import { View, StyleSheet } from 'react-native';
import { useRouter } from 'expo-router';
import Animated, { FadeInDown, ReduceMotion } from 'react-native-reanimated';
import {
  space,
  duration,
} from '../../src/design/theme';
import { Screen } from '../../src/components/Screen';
import { Text } from '../../src/components/Text';
import { Button } from '../../src/components/Button';
import { AmountField } from '../../src/components/AmountField';
import { AmountSheet } from '../../src/components/AmountSheet';
import { useAuth } from '../../src/auth/AuthContext';

export default function SetupScreen() {
  const router = useRouter();
  const { completeSetup } = useAuth();

  const [bankMinor, setBankMinor] = useState(0);
  const [cashMinor, setCashMinor] = useState(0);
  const [activeSheet, setActiveSheet] = useState<'bank' | 'cash' | null>(null);

  const handleContinue = async () => {
    await completeSetup({ bankMinor, cashMinor });
    router.replace('/(app)/(tabs)');
  };

  const handleSkip = async () => {
    await completeSetup({ bankMinor: 0, cashMinor: 0 });
    router.replace('/(app)/(tabs)');
  };

  return (
    <Screen scroll style={styles.container}>
      <Animated.View
        entering={FadeInDown.duration(duration.base)
          .delay(0)
          .reduceMotion(ReduceMotion.System)}
        style={styles.header}
      >
        <Text variant="title" color="text1">
          Where do you stand today?
        </Text>
        <Text variant="body" color="text2" style={styles.subtitle}>
          Enter what you have right now. You can change this later.
        </Text>
      </Animated.View>

      <Animated.View
        entering={FadeInDown.duration(duration.base)
          .delay(60)
          .reduceMotion(ReduceMotion.System)}
        style={styles.fields}
      >
        <AmountField
          label="Bank and UPI"
          amountMinor={bankMinor}
          onPress={() => setActiveSheet('bank')}
        />
        <AmountField
          label="Cash"
          amountMinor={cashMinor}
          onPress={() => setActiveSheet('cash')}
        />
        <Text variant="caption" color="text2" style={styles.currencyNote}>
          Currency: Indian rupee
        </Text>
      </Animated.View>

      <Animated.View
        entering={FadeInDown.duration(duration.base)
          .delay(120)
          .reduceMotion(ReduceMotion.System)}
        style={styles.actions}
      >
        <Button
          label="Continue"
          variant="primary"
          onPress={handleContinue}
          style={styles.continueButton}
        />
        <Button
          label="Skip for now"
          variant="ghost"
          onPress={handleSkip}
          style={styles.skipButton}
        />
      </Animated.View>

      {/* Amount Sheet */}
      <AmountSheet
        visible={activeSheet !== null}
        onClose={() => setActiveSheet(null)}
        title={activeSheet === 'bank' ? 'Bank and UPI' : 'Cash'}
        initialMinor={activeSheet === 'bank' ? bankMinor : cashMinor}
        onDone={(minor) => {
          if (activeSheet === 'bank') {
            setBankMinor(minor);
          } else if (activeSheet === 'cash') {
            setCashMinor(minor);
          }
        }}
      />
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
    lineHeight: 24,
  },
  fields: {
    marginBottom: space.xxl,
  },
  currencyNote: {
    marginTop: space.md,
  },
  actions: {
    gap: space.sm,
    paddingBottom: space.md,
  },
  continueButton: {
    width: '100%',
  },
  skipButton: {
    width: '100%',
  },
});
