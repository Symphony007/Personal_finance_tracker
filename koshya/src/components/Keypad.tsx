import React, { useState } from 'react';
import { View, Pressable, StyleSheet } from 'react-native';
import * as Haptics from '../utils/haptics';
import { colors, radius, componentSizes } from '../design/theme';
import { Text } from './Text';

export interface KeypadProps {
  onKey: (key: string) => void;
}

const KEYS = [
  ['1', '2', '3'],
  ['4', '5', '6'],
  ['7', '8', '9'],
  ['.', '0', 'delete'],
];

export function Keypad({ onKey }: KeypadProps) {
  const [pressedKey, setPressedKey] = useState<string | null>(null);

  const handlePress = (key: string) => {
    Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
    onKey(key);
  };

  return (
    <View style={styles.container}>
      {KEYS.map((row, rowIndex) => (
        <View key={rowIndex} style={styles.row}>
          {row.map((key) => {
            const isPressed = pressedKey === key;
            const isDelete = key === 'delete';
            return (
              <Pressable
                key={key}
                onPress={() => handlePress(key)}
                onPressIn={() => setPressedKey(key)}
                onPressOut={() => setPressedKey(null)}
                accessibilityRole="button"
                accessibilityLabel={isDelete ? 'Delete' : key}
                style={[
                  styles.cell,
                  isPressed && styles.cellPressed,
                ]}
              >
                {isDelete ? (
                  <Text variant="label" color="text2">
                    Delete
                  </Text>
                ) : (
                  <Text variant="keypad" color="text1">
                    {key}
                  </Text>
                )}
              </Pressable>
            );
          })}
        </View>
      ))}
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    width: '100%',
  },
  row: {
    flexDirection: 'row',
  },
  cell: {
    flex: 1,
    height: componentSizes.keypadCellHeight,
    alignItems: 'center',
    justifyContent: 'center',
    borderRadius: radius.row,
  },
  cellPressed: {
    backgroundColor: colors.surface3,
  },
});
