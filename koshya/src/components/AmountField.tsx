import React, { useState } from 'react';
import { View, Pressable, StyleSheet, StyleProp, ViewStyle } from 'react-native';
import * as Haptics from '../utils/haptics';
import {
  colors,
  space,
  componentSizes,
} from '../design/theme';
import { Text } from './Text';
import { Money } from './Money';
import { Divider } from './Divider';

export interface AmountFieldProps {
  label: string;
  amountMinor: number;
  onPress: () => void;
  style?: StyleProp<ViewStyle>;
}

export function AmountField({
  label,
  amountMinor,
  onPress,
  style,
}: AmountFieldProps) {
  const [pressed, setPressed] = useState(false);

  const handlePress = () => {
    Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
    onPress();
  };

  return (
    <View style={[styles.wrapper, style]}>
      <Pressable
        onPress={handlePress}
        onPressIn={() => setPressed(true)}
        onPressOut={() => setPressed(false)}
        accessibilityRole="button"
        accessibilityLabel={`${label}, ${amountMinor > 0 ? amountMinor : 'Set amount'}`}
        style={[styles.row, pressed && styles.pressed]}
      >
        <Text variant="label" color="text2">
          {label}
        </Text>

        {amountMinor > 0 ? (
          <Money
            minor={amountMinor}
            size="heading"
            tone="neutral"
            hideZeroFraction
          />
        ) : (
          <Text variant="body" color="text3">
            Set amount
          </Text>
        )}
      </Pressable>
      <Divider />
    </View>
  );
}

const styles = StyleSheet.create({
  wrapper: {
    width: '100%',
  },
  row: {
    minHeight: componentSizes.rowMinHeight,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: space.md,
  },
  pressed: {
    backgroundColor: colors.surface1,
  },
});
