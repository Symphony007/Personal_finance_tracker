import React, { memo } from 'react';
import { View, Pressable, StyleSheet } from 'react-native';
import Animated from 'react-native-reanimated';
import * as Haptics from '../utils/haptics';
import { radius, componentSizes, usePressScale } from '../design/theme';
import { Text } from './Text';

export interface KeypadProps {
  onKey: (key: string) => void;
  onClear?: () => void;
  cellHeight?: number;
}

const KEYS = [
  ['1', '2', '3'],
  ['4', '5', '6'],
  ['7', '8', '9'],
  ['.', '0', 'delete'],
];

const AnimatedPressable = Animated.createAnimatedComponent(Pressable);

const KeypadCell = memo(function KeypadCell({
  keyChar,
  onPress,
  onClear,
  cellHeight,
}: {
  keyChar: string;
  onPress: (k: string) => void;
  onClear?: () => void;
  cellHeight?: number;
}) {
  const { animatedStyle, handlePressIn, handlePressOut } = usePressScale(0.92);
  const isDelete = keyChar === 'delete';

  const handlePress = () => {
    Haptics.impactAsync(Haptics.ImpactFeedbackStyle.Light);
    onPress(keyChar);
  };

  const handleLongPress = () => {
    if (isDelete && onClear) {
      Haptics.selectionAsync();
      onClear();
    }
  };

  return (
    <AnimatedPressable
      onPress={handlePress}
      onLongPress={isDelete && onClear ? handleLongPress : undefined}
      delayLongPress={400}
      onPressIn={handlePressIn}
      onPressOut={handlePressOut}
      accessibilityRole="button"
      accessibilityLabel={isDelete ? 'Delete' : keyChar}
      style={[
        styles.cell,
        cellHeight ? { height: cellHeight } : null,
        animatedStyle,
      ]}
    >
      {isDelete ? (
        <Text variant="label" color="text2">
          Delete
        </Text>
      ) : (
        <Text variant="keypad" color="text1">
          {keyChar}
        </Text>
      )}
    </AnimatedPressable>
  );
});

export function Keypad({ onKey, onClear, cellHeight }: KeypadProps) {
  return (
    <View style={styles.container}>
      {KEYS.map((row, rowIndex) => (
        <View key={rowIndex} style={styles.row}>
          {row.map((key) => (
            <KeypadCell
              key={key}
              keyChar={key}
              onPress={onKey}
              onClear={onClear}
              cellHeight={cellHeight}
            />
          ))}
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
});
