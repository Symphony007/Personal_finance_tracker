import React from 'react';
import { StyleProp, TextStyle } from 'react-native';
import { Text } from './Text';

export interface WordmarkProps {
  variant?: 'display' | 'title';
  style?: StyleProp<TextStyle>;
}

export function Wordmark({ variant = 'display', style }: WordmarkProps) {
  return (
    <Text variant={variant} color="text1" style={style}>
      Koshya
    </Text>
  );
}
