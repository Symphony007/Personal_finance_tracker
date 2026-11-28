import React from 'react';
import { Text as RNText, TextStyle, StyleProp } from 'react-native';
import { colors, fonts, type } from '../design/theme';
import { splitMoney } from '../utils/money';

export type MoneySize = 'hero' | 'heading' | 'body';
export type MoneyTone = 'neutral' | 'positive' | 'negative' | 'transfer';

export interface MoneyProps {
  minor: number;
  currency?: 'INR' | 'USD';
  size?: MoneySize;
  tone?: MoneyTone;
  showFraction?: boolean;
  hideZeroFraction?: boolean;
  signed?: boolean;
  style?: StyleProp<TextStyle>;
}

export function Money({
  minor,
  currency = 'INR',
  size = 'body',
  tone = 'neutral',
  showFraction = true,
  hideZeroFraction = false,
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
      : tone === 'transfer'
      ? colors.text2
      : colors.text1;

  const signColor =
    tone === 'positive'
      ? colors.positive
      : tone === 'negative'
      ? colors.negative
      : tone === 'transfer'
      ? colors.text2
      : colors.text1;

  let sign = '';
  if (p.negative) {
    sign = '-';
  } else if (signed && minor > 0) {
    sign = '+';
  }

  // Fraction font size: 60% for hero and heading, full for body
  const fractionFontSize =
    size === 'hero' || size === 'heading'
      ? Math.round(typeStyle.fontSize * 0.6)
      : typeStyle.fontSize;

  const shouldOmitFraction = !showFraction || (hideZeroFraction && p.fraction === '00');

  const accessibleLabel = `${p.negative ? 'minus ' : signed && minor > 0 ? 'plus ' : ''}${
    currency === 'INR' ? 'rupees' : 'dollars'
  } ${p.whole}${!shouldOmitFraction ? ' and ' + p.fraction + ' paise' : ''}`;

  return (
    <RNText
      style={[typeStyle, { fontVariant: ['tabular-nums'] }, style]}
      accessibilityRole="text"
      accessibilityLabel={accessibleLabel}
    >
      {sign ? (
        <RNText
          style={{
            color: signColor,
            fontFamily: typeStyle.fontFamily,
            fontSize: typeStyle.fontSize,
            lineHeight: typeStyle.lineHeight,
          }}
        >
          {sign}
        </RNText>
      ) : null}
      <RNText
        style={{
          color: colors.text2,
          fontFamily: secondaryFont,
          fontSize: typeStyle.fontSize,
          lineHeight: typeStyle.lineHeight,
        }}
      >
        {p.symbol}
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
      {!shouldOmitFraction ? (
        <RNText
          style={{
            color: colors.text2,
            fontFamily: secondaryFont,
            fontSize: fractionFontSize,
            lineHeight: typeStyle.lineHeight,
          }}
        >
          .{p.fraction}
        </RNText>
      ) : null}
    </RNText>
  );
}
