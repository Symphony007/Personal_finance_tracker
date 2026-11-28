import React from 'react';
import { View, StyleSheet } from 'react-native';
import { componentSizes } from '../../../design/theme';

export interface ChevronProps {
  direction: 'left' | 'right';
  color: string;
}

/**
 * Chevron drawn with two thin rotated View strokes.
 * No icon library, no SVG.
 */
export function Chevron({ direction, color }: ChevronProps) {
  const size = componentSizes.chevronSize * 0.65;
  const stroke = componentSizes.chevronStroke;
  const rotation = direction === 'left' ? '-135deg' : '45deg';
  // Offset to visually center the rotated arrowhead
  const translateX = direction === 'left' ? 1.5 : -1.5;

  return (
    <View style={styles.container}>
      <View
        style={[
          styles.arrow,
          {
            width: size,
            height: size,
            borderTopWidth: stroke,
            borderRightWidth: stroke,
            borderColor: color,
            transform: [{ rotate: rotation }, { translateX }],
          },
        ]}
      />
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    width: componentSizes.chevronSize,
    height: componentSizes.chevronSize,
    alignItems: 'center',
    justifyContent: 'center',
  },
  arrow: {
    backgroundColor: 'transparent',
  },
});
