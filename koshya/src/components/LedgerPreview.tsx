import React from 'react';
import { View, StyleSheet } from 'react-native';
import Animated, { FadeIn, ReduceMotion } from 'react-native-reanimated';
import {
  colors,
  space,
  duration,
  componentSizes,
} from '../design/theme';
import { Text } from './Text';
import { formatMoney } from '../utils/money';
import { LEDGER_MOCK_ROWS, LEDGER_ROW_OPACITIES } from '../mocks/ledger';

export function LedgerPreview() {
  return (
    <View
      style={styles.container}
      accessibilityElementsHidden={true}
      importantForAccessibility="no-hide-descendants"
    >
      {LEDGER_MOCK_ROWS.map((row, index) => {
        const opacity = LEDGER_ROW_OPACITIES[index] ?? 1;
        const formattedAmount = row.signed
          ? `+${formatMoney(row.amountMinor, 'INR', false)}`
          : formatMoney(row.amountMinor, 'INR', false);

        return (
          <Animated.View
            key={row.label}
            entering={FadeIn.duration(duration.base)
              .delay(index * 60)
              .reduceMotion(ReduceMotion.System)}
          >
            <View style={[styles.row, { opacity }]}>
              <Text variant="caption" color="text2">
                {row.label}
              </Text>
              <Text variant="caption" color="text1" tabular>
                {formattedAmount}
              </Text>
            </View>
          </Animated.View>
        );
      })}
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    width: '100%',
    paddingVertical: space.md,
  },
  row: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: space.sm,
    borderBottomWidth: componentSizes.dividerHeight,
    borderBottomColor: colors.line,
  },
});
