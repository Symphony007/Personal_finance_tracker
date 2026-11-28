import React from 'react';
import { View, StyleSheet } from 'react-native';
import { useRouter } from 'expo-router';
import {
  colors,
  space,
  radius,
  type,
  TypeVariant,
  componentSizes,
} from '../../src/design/theme';
import { Screen } from '../../src/components/Screen';
import { Text } from '../../src/components/Text';
import { Button } from '../../src/components/Button';
import { Money } from '../../src/components/Money';
import { Divider } from '../../src/components/Divider';
import { formatMoney } from '../../src/utils/money';
import { MONEY_TEST_CASES, TABULAR_AMOUNTS } from '../../src/mocks/gallery';

export default function TokensGallery() {
  const router = useRouter();

  const baseSwatches: Array<{ name: string; color: string; border?: boolean }> = [
    { name: 'bg', color: colors.bg, border: true },
    { name: 'surface1', color: colors.surface1 },
    { name: 'surface2', color: colors.surface2 },
    { name: 'surface3', color: colors.surface3 },
    { name: 'line', color: colors.line, border: true },
    { name: 'lineStrong', color: colors.lineStrong },
    { name: 'text1', color: colors.text1 },
    { name: 'text2', color: colors.text2 },
    { name: 'text3', color: colors.text3 },
    { name: 'accent', color: colors.accent },
    { name: 'positive', color: colors.positive },
    { name: 'negative', color: colors.negative },
  ];

  const typeVariants: Array<{ key: TypeVariant; name: string }> = [
    { key: 'display', name: 'Display (40/44 Instrument Serif)' },
    { key: 'hero', name: 'Hero (48/52 Geist Light)' },
    { key: 'title', name: 'Title (32/36 Instrument Serif)' },
    { key: 'pageTitle', name: 'Page Title (28/34 Geist Medium)' },
    { key: 'heading', name: 'Heading (20/26 Geist Medium)' },
    { key: 'body', name: 'Body (16/24 Geist Regular)' },
    { key: 'label', name: 'Label (13/18 Geist Medium)' },
    { key: 'caption', name: 'Caption (12/16 Geist Regular)' },
  ];

  const spacingList: Array<{ name: string; pixels: number }> = [
    { name: 'xs (4px)', pixels: space.xs },
    { name: 'sm (8px)', pixels: space.sm },
    { name: 'md (12px)', pixels: space.md },
    { name: 'lg (16px)', pixels: space.lg },
    { name: 'xl (24px)', pixels: space.xl },
    { name: 'xxl (32px)', pixels: space.xxl },
    { name: 'huge (48px)', pixels: space.huge },
    { name: 'giant (64px)', pixels: space.giant },
  ];

  return (
    <Screen scroll>
      <View style={styles.topNav}>
        <Button
          variant="ghost"
          label="Back"
          onPress={() => router.back()}
          style={styles.backButton}
        />
      </View>

      <View style={styles.header}>
        <Text variant="title">Tokens</Text>
        <Text variant="body" color="text2" style={styles.subtitle}>
          Colours, typography, spacing, radius, and number formatting
        </Text>
      </View>

      {/* 1. COLOURS */}
      <View style={styles.section}>
        <Text variant="heading" color="text1" style={styles.sectionTitle}>
          Colours
        </Text>
        <Text variant="caption" color="text2" style={styles.sectionSubtitle}>
          Base surfaces, lines, texts, and accents
        </Text>
        <View style={styles.swatchGrid}>
          {baseSwatches.map((item) => (
            <View key={item.name} style={styles.swatchCard}>
              <View
                style={[
                  styles.swatchColorBox,
                  { backgroundColor: item.color },
                  item.border && styles.swatchBorder,
                ]}
              />
              <Text variant="caption" color="text1" style={styles.swatchLabel}>
                {item.name}
              </Text>
            </View>
          ))}
        </View>

        <Text variant="label" color="text2" style={styles.categoryTitle}>
          Category Palette (1-8)
        </Text>
        <View style={styles.categoryRow}>
          {colors.category.map((catColor, index) => (
            <View key={index} style={styles.categoryCard}>
              <View style={[styles.categoryCircle, { backgroundColor: catColor }]} />
              <Text variant="caption" color="text2">
                {`C${index + 1}`}
              </Text>
            </View>
          ))}
        </View>
      </View>

      <Divider style={styles.divider} />

      {/* 2. TYPOGRAPHY */}
      <View style={styles.section}>
        <Text variant="heading" color="text1" style={styles.sectionTitle}>
          Typography & Numerals
        </Text>
        <Text variant="caption" color="text2" style={styles.sectionSubtitle}>
          Each scale variant showing text and ₹ glyph
        </Text>

        {typeVariants.map((item) => (
          <View key={item.key} style={styles.typeBlock}>
            <Text variant="caption" color="text3" style={styles.typeMeta}>
              {item.name}
            </Text>
            <Text variant={item.key} color="text1">
              Spending
            </Text>
            <Text variant={item.key} color="text2" tabular>
              ₹1,24,560.50
            </Text>
          </View>
        ))}

        <Text variant="heading" color="text1" style={styles.subHeading}>
          Tabular Alignment Test
        </Text>
        <Text variant="caption" color="text2" style={styles.sectionSubtitle}>
          Right-aligned column of varying digit lengths (verify on Android)
        </Text>
        <View style={styles.tabularColumn}>
          {TABULAR_AMOUNTS.map((minor) => (
            <View key={minor} style={styles.tabularRow}>
              <Money minor={minor} size="body" />
            </View>
          ))}
        </View>

        <Text variant="heading" color="text1" style={styles.subHeading}>
          Money Format Verification
        </Text>
        <Text variant="caption" color="text2" style={styles.sectionSubtitle}>
          Unit test checks for splitMoney / formatMoney
        </Text>
        <View style={styles.testTable}>
          {MONEY_TEST_CASES.map((tc) => {
            const actual = formatMoney(tc.minor, 'INR', true);
            const passed = actual === tc.expected;
            return (
              <View key={tc.minor} style={styles.testRow}>
                <Text variant="caption" color="text3" style={styles.testMinor}>
                  {String(tc.minor)}
                </Text>
                <Text variant="caption" color="text1" tabular style={styles.testActual}>
                  {actual}
                </Text>
                <Text
                  variant="label"
                  color={passed ? 'positive' : 'negative'}
                >
                  {passed ? 'PASS' : 'FAIL'}
                </Text>
              </View>
            );
          })}
        </View>
      </View>

      <Divider style={styles.divider} />

      {/* 3. SPACING */}
      <View style={styles.section}>
        <Text variant="heading" color="text1" style={styles.sectionTitle}>
          Spacing Scale
        </Text>
        {spacingList.map((item) => (
          <View key={item.name} style={styles.spacingRow}>
            <Text variant="caption" color="text2" style={styles.spacingLabel}>
              {item.name}
            </Text>
            <View style={[styles.spacingBar, { width: item.pixels }]} />
          </View>
        ))}
      </View>

      <Divider style={styles.divider} />

      {/* 4. RADIUS */}
      <View style={styles.section}>
        <Text variant="heading" color="text1" style={styles.sectionTitle}>
          Radius Tokens
        </Text>
        <View style={styles.radiusRow}>
          <View style={[styles.radiusBox, { borderRadius: radius.row }]}>
            <Text variant="caption" color="text1">
              row (12)
            </Text>
          </View>
          <View style={[styles.radiusBox, { borderRadius: radius.sheet }]}>
            <Text variant="caption" color="text1">
              sheet (20)
            </Text>
          </View>
          <View style={[styles.radiusBox, { borderRadius: radius.pill }]}>
            <Text variant="caption" color="text1">
              pill (999)
            </Text>
          </View>
        </View>
      </View>
    </Screen>
  );
}

const styles = StyleSheet.create({
  topNav: {
    paddingTop: space.sm,
    paddingBottom: space.xs,
  },
  backButton: {
    alignSelf: 'flex-start',
    paddingHorizontal: 0,
  },
  header: {
    paddingBottom: space.xl,
  },
  subtitle: {
    marginTop: space.xs,
  },
  section: {
    paddingVertical: space.lg,
  },
  sectionTitle: {
    marginBottom: space.xs,
  },
  sectionSubtitle: {
    marginBottom: space.lg,
  },
  divider: {
    marginVertical: space.md,
  },
  swatchGrid: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: space.md,
  },
  swatchCard: {
    width: '30%',
    alignItems: 'center',
    marginBottom: space.md,
  },
  swatchColorBox: {
    width: '100%',
    height: 48,
    borderRadius: radius.row,
    marginBottom: space.xs,
  },
  swatchBorder: {
    borderWidth: 1,
    borderColor: colors.lineStrong,
  },
  swatchLabel: {
    textAlign: 'center',
  },
  categoryTitle: {
    marginTop: space.lg,
    marginBottom: space.md,
  },
  categoryRow: {
    flexDirection: 'row',
    flexWrap: 'wrap',
    gap: space.md,
  },
  categoryCard: {
    alignItems: 'center',
    width: '21%',
    marginBottom: space.sm,
  },
  categoryCircle: {
    width: 36,
    height: 36,
    borderRadius: 18,
    marginBottom: space.xs,
  },
  typeBlock: {
    marginBottom: space.lg,
  },
  typeMeta: {
    marginBottom: space.xs,
  },
  subHeading: {
    marginTop: space.xl,
    marginBottom: space.xs,
  },
  tabularColumn: {
    alignSelf: 'flex-end',
    backgroundColor: colors.surface1,
    padding: space.lg,
    borderRadius: radius.row,
    width: '60%',
    marginVertical: space.md,
  },
  tabularRow: {
    alignItems: 'flex-end',
    paddingVertical: space.xs,
  },
  testTable: {
    backgroundColor: colors.surface1,
    borderRadius: radius.row,
    padding: space.md,
    marginTop: space.sm,
  },
  testRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: space.xs,
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: colors.line,
  },
  testMinor: {
    width: 90,
  },
  testActual: {
    flex: 1,
    textAlign: 'center',
  },
  spacingRow: {
    flexDirection: 'row',
    alignItems: 'center',
    marginBottom: space.md,
  },
  spacingLabel: {
    width: 100,
  },
  spacingBar: {
    height: 16,
    backgroundColor: colors.accent,
    borderRadius: radius.pill,
  },
  radiusRow: {
    flexDirection: 'row',
    justifyContent: 'space-between',
    marginTop: space.sm,
    marginBottom: space.xl,
  },
  radiusBox: {
    width: '30%',
    height: 64,
    backgroundColor: colors.surface2,
    borderWidth: 1,
    borderColor: colors.lineStrong,
    alignItems: 'center',
    justifyContent: 'center',
  },
});
