import React, { useState, useEffect } from 'react';
import { View, StyleSheet } from 'react-native';
import {
  colors,
  space,
  type,
} from '../design/theme';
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

  const handleKey = (key: string) => {
    setAmountStr((prev) => appendKey(prev, key));
  };

  const handleDone = () => {
    const minor = parseAmountToMinor(amountStr);
    onDone(minor);
    onClose();
  };

  const formattedValue = formatAmountInput(amountStr);

  return (
    <Sheet visible={visible} onClose={onClose}>
      <View style={styles.content}>
        <Text variant="label" color="text2" style={styles.title}>
          {title}
        </Text>

        {/* Hero Amount Display */}
        <View style={styles.displayRow}>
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
        </View>

        {/* Custom Numeric Keypad */}
        <Keypad onKey={handleKey} />

        {/* Done Action */}
        <View style={styles.actionContainer}>
          <Button
            label="Done"
            variant="primary"
            onPress={handleDone}
            style={styles.doneButton}
          />
        </View>
      </View>
    </Sheet>
  );
}

const styles = StyleSheet.create({
  content: {
    paddingHorizontal: space.lg,
    paddingBottom: space.md,
    alignItems: 'center',
  },
  title: {
    marginTop: space.xs,
    marginBottom: space.sm,
  },
  displayRow: {
    flexDirection: 'row',
    alignItems: 'baseline',
    justifyContent: 'center',
    marginVertical: space.md,
  },
  symbol: {
    color: colors.text2,
    marginRight: space.xs,
  },
  amount: {
    color: colors.text1,
  },
  actionContainer: {
    width: '100%',
    marginTop: space.md,
  },
  doneButton: {
    width: '100%',
  },
});
