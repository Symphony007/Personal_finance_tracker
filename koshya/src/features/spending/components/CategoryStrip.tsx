import React, { useState, useEffect } from 'react';
import { View, Pressable, StyleSheet } from 'react-native';
import Animated, {
  useSharedValue,
  useAnimatedStyle,
  withSpring,
  withTiming,
  withDelay,
  useReducedMotion,
} from 'react-native-reanimated';
import * as Haptics from '../../../utils/haptics';
import {
  colors,
  space,
  radius,
  componentSizes,
  springSnappy,
} from '../../../design/theme';
import { useDebugFlags } from '../../../dev/debugFlags';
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
  index?: number;
  allowSpring?: boolean;
}

export const CategoryRow = React.memo(function CategoryRow({
  cat,
  isSelected,
  isFilterActive,
  onPress,
  index = 0,
  allowSpring = false,
}: CategoryRowProps) {
  const filterOpacity = isFilterActive && !isSelected ? 0.35 : 1.0;

  const translateY = useSharedValue(allowSpring && index < 6 ? 8 : 0);
  const rowOpacity = useSharedValue(allowSpring && index < 6 ? 0 : 1);

  useEffect(() => {
    if (allowSpring && index < 6) {
      const delay = index * 35;
      translateY.value = withDelay(delay, withSpring(0, springSnappy));
      rowOpacity.value = withDelay(delay, withTiming(1, { duration: 160 }));
    } else {
      translateY.value = 0;
      rowOpacity.value = 1;
    }
  }, [allowSpring, index, translateY, rowOpacity]);

  const animatedStyle = useAnimatedStyle(() => ({
    opacity: rowOpacity.value * filterOpacity,
    transform: [{ translateY: translateY.value }],
  }));

  return (
    <Animated.View style={animatedStyle}>
      <Pressable
        onPress={() => onPress(cat.categoryId)}
        accessibilityRole="button"
        accessibilityLabel={`${cat.name}, ${cat.percent} percent, ₹${Math.round(
          cat.totalMinor / 100
        )}`}
        style={({ pressed }) => [
          styles.categoryRow,
          { opacity: pressed ? 0.6 : 1.0 },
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
    </Animated.View>
  );
});

export function CategoryStrip({
  categories,
  selectedCategoryId,
  onSelectCategory,
}: CategoryStripProps) {
  const [showAll, setShowAll] = useState(false);
  const reducedMotion = useReducedMotion();

  let bouncyEnabled = true;
  try {
    const { flags } = useDebugFlags();
    bouncyEnabled = flags.bouncyMotion;
  } catch {
    // Default to true
  }

  const allowSpring = bouncyEnabled && !reducedMotion;

  const scaleX = useSharedValue(allowSpring ? 0 : 1);

  useEffect(() => {
    if (allowSpring) {
      scaleX.value = withSpring(1, springSnappy);
    } else {
      scaleX.value = withTiming(1, { duration: 120 });
    }
  }, [allowSpring, scaleX]);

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

      {/* Category Rows (first 6 staggered in list header) */}
      <View style={styles.rowsContainer}>
        {visibleCategories.map((cat, idx) => (
          <CategoryRow
            key={cat.categoryId ?? 'others'}
            cat={cat}
            index={idx}
            allowSpring={allowSpring}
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
