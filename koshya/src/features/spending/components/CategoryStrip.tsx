import React, { useState, useEffect } from 'react';
import { View, Pressable, StyleSheet } from 'react-native';
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withTiming,
  useReducedMotion,
} from 'react-native-reanimated';
import * as Haptics from '../../../utils/haptics';
import {
  colors,
  space,
  radius,
  componentSizes,
  duration,
  easeOut,
} from '../../../design/theme';
import { Text } from '../../../components/Text';
import { Money } from '../../../components/Money';
import { Divider } from '../../../components/Divider';
import { Button } from '../../../components/Button';
import { CategoryBreakdownItem } from '../../../domain/spending';

export interface CategoryStripProps {
  categories: CategoryBreakdownItem[];
  selectedCategoryId: string | null | undefined;
  onSelectCategory: (categoryId: string | null) => void;
}

export interface CategoryRowProps {
  cat: CategoryBreakdownItem;
  isSelected: boolean;
  isFilterActive: boolean;
  onPress: (categoryId: string | null) => void;
}

export const CategoryRow = React.memo(function CategoryRow({
  cat,
  isSelected,
  isFilterActive,
  onPress,
}: CategoryRowProps) {
  const opacity = isFilterActive && !isSelected ? 0.35 : 1.0;

  return (
    <Pressable
      onPress={() => onPress(cat.categoryId)}
      accessibilityRole="button"
      accessibilityLabel={`${cat.name}, ${cat.percent} percent, ₹${Math.round(
        cat.totalMinor / 100
      )}`}
      style={({ pressed }) => [
        styles.categoryRow,
        { opacity: pressed ? 0.6 : opacity },
      ]}
    >
      <View style={styles.rowLeft}>
        <View
          style={[
            styles.dot,
            {
              backgroundColor:
                colors.category[cat.colorIndex] ?? colors.category[7],
            },
          ]}
        />
        <Text variant="body" color="text1" numberOfLines={1}>
          {cat.name}
        </Text>
      </View>

      <View style={styles.rowRight}>
        <Money
          minor={cat.totalMinor}
          size="body"
          tone="neutral"
          hideZeroFraction
        />
        <Text variant="caption" color="text2" tabular style={styles.percentText}>
          {cat.percent}%
        </Text>
      </View>
    </Pressable>
  );
});

export function CategoryStrip({
  categories,
  selectedCategoryId,
  onSelectCategory,
}: CategoryStripProps) {
  const [showAll, setShowAll] = useState(false);
  const reducedMotion = useReducedMotion();

  const scaleX = useSharedValue(reducedMotion ? 1 : 0);

  useEffect(() => {
    if (reducedMotion) {
      scaleX.value = 1;
    } else {
      scaleX.value = withTiming(1, {
        duration: duration.slow,
        easing: easeOut,
      });
    }
  }, [reducedMotion]);

  const animatedStripStyle = useAnimatedStyle(() => ({
    transform: [{ scaleX: scaleX.value }],
  }));

  if (categories.length === 0) {
    return null;
  }

  const isFilterActive = selectedCategoryId !== undefined && selectedCategoryId !== null;
  const visibleCategories = showAll ? categories : categories.slice(0, 6);
  const hasMore = categories.length > 6;

  const handleCategoryPress = (catId: string | null) => {
    Haptics.selectionAsync();
    if (selectedCategoryId === catId) {
      onSelectCategory(null);
    } else {
      onSelectCategory(catId);
    }
  };

  return (
    <View style={styles.container}>
      <Text variant="heading" color="text1" style={styles.heading}>
        Categories
      </Text>

      {/* Proportional Strip */}
      <View style={styles.stripTrack}>
        <Animated.View style={[styles.stripContainer, animatedStripStyle]}>
          {categories.map((cat, idx) => {
            const isSelected = selectedCategoryId === cat.categoryId;
            const opacity = isFilterActive && !isSelected ? 0.35 : 1.0;
            const flex = Math.max(1, cat.percent);

            return (
              <View
                key={cat.categoryId ?? 'others'}
                style={[
                  styles.stripSegment,
                  {
                    flex,
                    backgroundColor: colors.category[cat.colorIndex] ?? colors.category[7],
                    opacity,
                    marginRight: idx < categories.length - 1 ? componentSizes.stripGap : 0,
                  },
                ]}
              />
            );
          })}
        </Animated.View>
      </View>

      {/* Category Rows */}
      <View style={styles.rowsContainer}>
        {visibleCategories.map((cat) => (
          <CategoryRow
            key={cat.categoryId ?? 'others'}
            cat={cat}
            isSelected={selectedCategoryId === cat.categoryId}
            isFilterActive={isFilterActive}
            onPress={handleCategoryPress}
          />
        ))}
      </View>

      {/* Show all / Show fewer toggle */}
      {hasMore && (
        <View style={styles.toggleRow}>
          <Button
            label={showAll ? 'Show fewer categories' : `Show all categories (${categories.length})`}
            variant="ghost"
            onPress={() => {
              Haptics.selectionAsync();
              setShowAll(!showAll);
            }}
          />
        </View>
      )}

      <Divider style={styles.bottomDivider} />
    </View>
  );
}

const styles = StyleSheet.create({
  container: {
    marginVertical: space.md,
  },
  heading: {
    marginBottom: space.sm,
  },
  stripTrack: {
    width: '100%',
    height: componentSizes.stripHeight,
    borderRadius: radius.pill,
    overflow: 'hidden',
    backgroundColor: colors.surface3,
  },
  stripContainer: {
    flex: 1,
    flexDirection: 'row',
    transformOrigin: 'left',
  },
  stripSegment: {
    height: componentSizes.stripHeight,
  },
  rowsContainer: {
    marginTop: space.sm,
  },
  categoryRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: space.sm,
    minHeight: 40,
  },
  rowLeft: {
    flex: 1,
    flexDirection: 'row',
    alignItems: 'center',
    marginRight: space.md,
  },
  dot: {
    width: 8,
    height: 8,
    borderRadius: 4,
    marginRight: space.sm,
  },
  rowRight: {
    flexDirection: 'row',
    alignItems: 'center',
  },
  percentText: {
    width: 38,
    textAlign: 'right',
    marginLeft: space.sm,
  },
  toggleRow: {
    alignItems: 'flex-start',
    marginTop: space.xs,
  },
  bottomDivider: {
    marginTop: space.md,
  },
});
