import React from 'react';
import { Text as RNText, TextProps as RNTextProps, TextStyle } from 'react-native';
import { colors, ColorToken, type, TypeVariant } from '../design/theme';

export interface TextProps extends RNTextProps {
  variant?: TypeVariant;
  color?: ColorToken;
  tabular?: boolean;
}

export function Text({
  variant = 'body',
  color = 'text1',
  tabular = false,
  style,
  children,
  ...rest
}: TextProps) {
  const typeStyle = type[variant];
  const textColor = colors[color];
  const tabularStyle: TextStyle = tabular ? { fontVariant: ['tabular-nums'] } : {};

  return (
    <RNText
      style={[
        typeStyle,
        { color: textColor },
        tabularStyle,
        style,
      ]}
      {...rest}
    >
      {children}
    </RNText>
  );
}
