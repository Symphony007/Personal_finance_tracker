import React from 'react';
import { View, StyleSheet } from 'react-native';
import { space } from '../../../design/theme';
import { Text } from '../../../components/Text';
import { Money } from '../../../components/Money';
import { formatDayLabel } from '../../../utils/dates';

export interface DayHeaderProps {
  date: string;
  spentMinor: number;
}

export const DayHeader = React.memo(function DayHeader({ date, spentMinor }: DayHeaderProps) {
  const dayLabel = formatDayLabel(date);

  return (
    <View style={styles.container}>
      <Text variant="label" color="text2">
        {dayLabel}
      </Text>

      {spentMinor > 0 ? (
        <Money
          minor={spentMinor}
          size="body"
          tone="neutral"
          hideZeroFraction
          style={styles.spentAmount}
        />
      ) : null}
    </View>
  );
});

const styles = StyleSheet.create({
  container: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: space.sm,
    marginTop: space.sm,
  },
  spentAmount: {
    opacity: 0.7,
  },
});
