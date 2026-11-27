import React, { useState } from 'react';
import { View, Pressable, StyleSheet, StyleProp, ViewStyle } from 'react-native';
import { colors, space, componentSizes } from '../design/theme';
import { Text } from './Text';
import { Money, MoneyTone } from './Money';
import { Divider } from './Divider';

export interface RowProps {
  title: string;
  subtitle?: string;
  amountMinor?: number;
  currency?: 'INR' | 'USD';
  tone?: MoneyTone;
  leadingDotColor?: string;
  onPress?: () => void;
  style?: StyleProp<ViewStyle>;
}

export function Row({
  title,
  subtitle,
  amountMinor,
  currency = 'INR',
  tone = 'neutral',
  leadingDotColor,
  onPress,
  style,
}: RowProps) {
  const [pressed, setPressed] = useState(false);

  return (
    <View style={style}>
      <Pressable
        onPress={onPress}
        onPressIn={() => setPressed(true)}
        onPressOut={() => setPressed(false)}
        accessibilityRole={onPress ? 'button' : undefined}
        accessibilityLabel={`${title}${subtitle ? ', ' + subtitle : ''}${
          amountMinor !== undefined ? ', ' + amountMinor : ''
        }`}
        style={[
          styles.rowContainer,
          pressed && styles.pressed,
        ]}
      >
        <View style={styles.left}>
          {leadingDotColor ? (
            <View
              style={[
                styles.dot,
                { backgroundColor: leadingDotColor },
              ]}
            />
          ) : null}
          <View style={styles.textContainer}>
            <Text variant="body" color="text1" numberOfLines={1}>
              {title}
            </Text>
            {subtitle ? (
              <Text variant="caption" color="text2" numberOfLines={1} style={styles.subtitle}>
                {subtitle}
              </Text>
            ) : null}
          </View>
        </View>

        {amountMinor !== undefined ? (
          <View style={styles.right}>
            <Money
              minor={amountMinor}
              currency={currency}
              tone={tone}
              size="body"
              signed={tone === 'positive'}
            />
          </View>
        ) : null}
      </Pressable>
      <Divider />
    </View>
  );
}

const styles = StyleSheet.create({
  rowContainer: {
    minHeight: componentSizes.rowMinHeight,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: space.md,
  },
  pressed: {
    backgroundColor: colors.surface1,
  },
  left: {
    flex: 1,
    flexDirection: 'row',
    alignItems: 'center',
    marginRight: space.md,
  },
  dot: {
    width: componentSizes.rowDotSize,
    height: componentSizes.rowDotSize,
    borderRadius: componentSizes.rowDotSize / 2,
    marginRight: space.md,
  },
  textContainer: {
    flex: 1,
  },
  subtitle: {
    marginTop: space.xs,
  },
  right: {
    alignItems: 'flex-end',
    justifyContent: 'center',
  },
});
