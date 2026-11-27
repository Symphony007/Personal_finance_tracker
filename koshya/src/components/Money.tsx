import React from 'react';
import { Text as RNText, TextStyle, StyleProp } from 'react-native';
import { colors, fonts, type } from '../design/theme';
import { splitMoney } from '../utils/money';

export type MoneySize = 'hero' | 'heading' | 'body';
export type MoneyTone = 'neutral' | 'positive' | 'negative';

export interface MoneyProps {
  minor: number;
  currency?: 'INR' | 'USD';
  size?: MoneySize;
  tone?: MoneyTone;
  showFraction?: boolean;
  signed?: boolean;
  style?: StyleProp<TextStyle>;
}

export function Money({
  minor,
  currency = 'INR',
  size = 'body',
  tone = 'neutral',
  showFraction = true,
  signed = false,
  style,
}: MoneyProps) {
  const p = splitMoney(minor, currency);
  const typeStyle = type[size];

  // Secondary font weight is one step lighter than whole digits
  const secondaryFont = size === 'heading' ? fonts.regular : fonts.light;

  const toneColor =
    tone === 'positive'
      ? colors.positive
      : tone === 'negative'
      ? colors.negative
      : colors.text1;

  let prefix = '';
  if (p.negative) {
    prefix = `-${p.symbol}`;
  } else if (signed && minor > 0) {
    prefix = `+${p.symbol}`;
  } else {
    prefix = p.symbol;
  }

  const accessibleLabel = `${p.negative ? 'minus ' : signed && minor > 0 ? 'plus ' : ''}${
    currency === 'INR' ? 'rupees' : 'dollars'
  } ${p.whole}${showFraction ? ' and ' + p.fraction + ' paise' : ''}`;

  return (
    <RNText
      style={[typeStyle, { fontVariant: ['tabular-nums'] }, style]}
      accessibilityRole="text"
      accessibilityLabel={accessibleLabel}
    >
      <RNText
        style={{
          color: colors.text2,
          fontFamily: secondaryFont,
          fontSize: typeStyle.fontSize,
          lineHeight: typeStyle.lineHeight,
        }}
      >
        {prefix}
      </RNText>
      <RNText
        style={{
          color: toneColor,
          fontFamily: typeStyle.fontFamily,
          fontSize: typeStyle.fontSize,
          lineHeight: typeStyle.lineHeight,
        }}
      >
        {p.whole}
      </RNText>
      {showFraction ? (
        <RNText
          style={{
            color: colors.text2,
            fontFamily: secondaryFont,
            fontSize: typeStyle.fontSize,
            lineHeight: typeStyle.lineHeight,
          }}
        >
          .{p.fraction}
        </RNText>
      ) : null}
    </RNText>
  );
}
