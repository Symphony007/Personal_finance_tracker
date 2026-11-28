import React, { useState, useEffect, useRef } from 'react';
import { View, StyleSheet } from 'react-native';
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withSequence,
  withTiming,
  withSpring,
  useReducedMotion,
} from 'react-native-reanimated';
import {
  colors,
  space,
  type,
  springSnappy,
} from '../design/theme';
import { useDebugFlags } from '../dev/debugFlags';
import { Text } from './Text';
import { Button } from './Button';
import { Sheet } from './Sheet';
import { Keypad } from './Keypad';
import { appendKey, formatAmountInput, parseAmountToMinor } from '../utils/amount';

export interface AmountSheetProps {
  visible: boolean;
  onClose: () => void;
  title: string;
  initialMinor?: number;
  onDone: (minor: number) => void;
}

export function AmountSheet({
  visible,
  onClose,
  title,
  initialMinor = 0,
  onDone,
}: AmountSheetProps) {
  const [amountStr, setAmountStr] = useState('0');
  const amountScale = useSharedValue(1);
  const reducedMotion = useReducedMotion();
  const isFirstRender = useRef(true);

  let bouncyEnabled = true;
  try {
    const { flags } = useDebugFlags();
    bouncyEnabled = flags.bouncyMotion;
  } catch {}

  const allowSpring = bouncyEnabled && !reducedMotion;

  useEffect(() => {
    if (visible) {
      if (initialMinor > 0) {
        const major = Math.floor(initialMinor / 100);
        const frac = initialMinor % 100;
        setAmountStr(frac > 0 ? `${major}.${frac}` : String(major));
      } else {
        setAmountStr('0');
      }
    }
  }, [visible, initialMinor]);

  useEffect(() => {
    if (isFirstRender.current) {
      isFirstRender.current = false;
      return;
    }
    if (allowSpring) {
      amountScale.value = withSequence(
        withTiming(1.06, { duration: 60 }),
        withSpring(1.0, springSnappy)
      );
    } else {
      amountScale.value = 1;
    }
  }, [amountStr, allowSpring, amountScale]);

  const handleKey = (key: string) => {
    setAmountStr((prev) => appendKey(prev, key));
  };

  const handleDone = () => {
    const minor = parseAmountToMinor(amountStr);
    onDone(minor);
    onClose();
  };

  const formattedValue = formatAmountInput(amountStr);

  const animatedAmountStyle = useAnimatedStyle(() => ({
    transform: [{ scale: amountScale.value }],
  }));

  return (
    <Sheet visible={visible} onClose={onClose}>
      <View style={styles.content}>
        <Text variant="label" color="text2" style={styles.title}>
          {title}
        </Text>

        {/* Hero Amount Display with pop */}
        <Animated.View style={[styles.displayRow, animatedAmountStyle]}>
          <Text
            style={[
              styles.symbol,
              {
                fontFamily: type.hero.fontFamily,
                fontSize: type.hero.fontSize,
                lineHeight: type.hero.lineHeight,
              },
            ]}
          >
            ₹
          </Text>
          <Text
            tabular
            style={[
              styles.amount,
              {
                fontFamily: type.hero.fontFamily,
                fontSize: type.hero.fontSize,
                lineHeight: type.hero.lineHeight,
              },
            ]}
          >
            {formattedValue}
          </Text>
        </Animated.View>

        {/* Keypad */}
        <View style={styles.keypadWrapper}>
          <Keypad onKey={handleKey} />
        </View>

        {/* Done Action */}
        <Button
          label="Done"
          variant="primary"
          onPress={handleDone}
          style={styles.doneButton}
        />
      </View>
    </Sheet>
  );
}

const styles = StyleSheet.create({
  content: {
    width: '100%',
  },
  title: {
    marginBottom: space.sm,
  },
  displayRow: {
    flexDirection: 'row',
    alignItems: 'baseline',
    marginBottom: space.lg,
  },
  symbol: {
    color: colors.text3,
    marginRight: space.xs,
  },
  amount: {
    color: colors.text1,
  },
  keypadWrapper: {
    marginBottom: space.lg,
  },
  doneButton: {
    width: '100%',
  },
});
