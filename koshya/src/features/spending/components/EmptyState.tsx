import React from 'react';
import { View, StyleSheet } from 'react-native';
import { space } from '../../../design/theme';
import { Text } from '../../../components/Text';
import { Button } from '../../../components/Button';

export interface EmptyStateProps {
  variant: 'emptyMonth' | 'filteredEmpty';
  onClear?: () => void;
}

export function EmptyState({ variant, onClear }: EmptyStateProps) {
  const isMonth = variant === 'emptyMonth';

  return (
    <View style={styles.container}>
      <Text variant="heading" color="text1" style={styles.title}>
        {isMonth ? 'A quiet month.' : 'Nothing matches.'}
      </Text>

      <Text variant="caption" color="text2" style={styles.caption}>
        {isMonth
          ? 'Entries you add will appear here.'
          : 'Try selecting a different day or clearing the filter.'}
      </Text>

      {!isMonth && onClear ? (
        <View style={styles.buttonWrapper}>
          <Button
            label="Clear filters"
            variant="secondary"
            onPress={onClear}
          />
        </View>
      ) : null}
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    alignItems: 'center',
    justifyContent: 'center',
    paddingVertical: space.xxl,
    paddingHorizontal: space.lg,
  },
  title: {
    textAlign: 'center',
    marginBottom: space.xs,
  },
  caption: {
    textAlign: 'center',
  },
  buttonWrapper: {
    marginTop: space.lg,
  },
});
