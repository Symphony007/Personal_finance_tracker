/**
 * Portfolio Screen.
 * Total portfolio hero value, net gain/loss on invested, asset allocation bar,
 * grouped asset categories (Funds, Stocks, Crypto, Savings), and asset detail opener.
 */

import React from 'react'
import { View, Text, StyleSheet, ScrollView, Pressable } from 'react-native'
import { SafeAreaView } from 'react-native-safe-area-context'
import { TOKENS, TABULAR_NUMS } from '../../src/theme/tokens'
import { TopBar } from '../../src/components/TopBar'
import { Delta } from '../../src/components/Delta'
import { StackBar } from '../../src/components/StackBar'
import { Section } from '../../src/components/Section'
import { usePortfolio } from '../../src/data/context'
import { useSheets } from '../../src/components/SheetContext'
import { formatPaise } from '../../src/modules/money'
import { AssetType, ASSET_TYPE_LABELS } from '../../src/modules/portfolio'

export default function PortfolioScreen() {
  const { holdings, totals, typeAllocation } = usePortfolio()
  const { openAssetDetail } = useSheets()

  const types: AssetType[] = ['mf', 'stock', 'crypto', 'savings']

  return (
    <SafeAreaView edges={['top']} style={styles.safeArea}>
      <TopBar title="Portfolio" sub="Your investments and savings in one view" />

      <ScrollView
        style={styles.scroll}
        contentContainerStyle={styles.scrollContent}
        showsVerticalScrollIndicator={false}
      >
        {/* Total Portfolio Hero Card */}
        <View style={styles.heroCard}>
          <View style={styles.heroTopRow}>
            <Text style={styles.heroLabel}>Total portfolio</Text>
            <View style={styles.demoBadge}>
              <Text style={styles.demoBadgeText}>Demo prices</Text>
            </View>
          </View>

          <Text style={styles.heroAmount}>{formatPaise(totals.valuePaise)}</Text>

          <View style={styles.deltaRow}>
            <Delta amountPaise={totals.gainPaise} percentage={totals.gainPercentage} />
            <Text style={styles.deltaSuffix}>
              {' '}
              on {formatPaise(totals.investedPaise)} invested
            </Text>
          </View>

          <View style={styles.stackBarContainer}>
            <StackBar
              parts={typeAllocation.map((a) => ({
                key: a.type,
                value: a.valuePaise,
                color: TOKENS.colors.asset[a.type],
              }))}
            />
          </View>
        </View>

        {/* Grouped Assets by Type */}
        <View style={styles.groupsContainer}>
          {types.map((type) => {
            const groupHoldings = holdings.filter((h) => h.type === type)
            if (groupHoldings.length === 0) return null

            const groupValue = groupHoldings.reduce((sum, h) => sum + h.valuePaise, 0)
            const groupPercent =
              totals.valuePaise > 0 ? Math.round((groupValue / totals.valuePaise) * 100) : 0

            return (
              <Section
                key={type}
                title={ASSET_TYPE_LABELS[type]}
                action={
                  <Text style={styles.groupTotalText}>
                    {formatPaise(groupValue)}{' '}
                    <Text style={styles.groupTotalPercent}>· {groupPercent}%</Text>
                  </Text>
                }
              >
                <View style={styles.assetCard}>
                  {groupHoldings.map((h, idx) => {
                    const isSavings = h.type === 'savings'
                    return (
                      <Pressable
                        key={h.id}
                        onPress={() => openAssetDetail(h)}
                        style={({ pressed }) => [
                          styles.assetRow,
                          idx > 0 && styles.rowBorder,
                          pressed && styles.rowPressed,
                        ]}
                      >
                        <View
                          style={[
                            styles.typeIndicator,
                            { backgroundColor: TOKENS.colors.asset[type] },
                          ]}
                        />

                        <View style={styles.assetDetails}>
                          <Text style={styles.assetName} numberOfLines={1}>
                            {h.name}
                          </Text>
                          {isSavings ? (
                            <Text style={styles.assetSub}>Balance</Text>
                          ) : (
                            <Text style={styles.assetSub}>
                              {h.units.toLocaleString('en-IN', { maximumFractionDigits: 4 })} ×{' '}
                              {formatPaise(h.pricePaise)}
                            </Text>
                          )}
                        </View>

                        <View style={styles.assetRight}>
                          <Text style={styles.assetValue}>{formatPaise(h.valuePaise)}</Text>
                          {!isSavings && (
                            <Delta
                              amountPaise={h.gainPaise}
                              percentage={h.gainPercentage}
                            />
                          )}
                        </View>
                      </Pressable>
                    )
                  })}
                </View>
              </Section>
            )
          })}

          {holdings.length === 0 && (
            <View style={styles.emptyCard}>
              <Text style={styles.emptyText}>
                Nothing here yet. Tap + to add a fund, stock, crypto or savings account.
              </Text>
            </View>
          )}
        </View>
      </ScrollView>
    </SafeAreaView>
  )
}

const styles = StyleSheet.create({
  safeArea: {
    flex: 1,
    backgroundColor: TOKENS.colors.canvas,
  },
  scroll: {
    flex: 1,
  },
  scrollContent: {
    paddingBottom: 110,
  },
  heroCard: {
    marginHorizontal: TOKENS.spacing.lg,
    backgroundColor: TOKENS.colors.cardElevated,
    borderRadius: 28,
    padding: TOKENS.spacing.xl,
    borderWidth: 1,
    borderColor: TOKENS.colors.cardBorder,
  },
  heroTopRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
  },
  heroLabel: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
  },
  demoBadge: {
    backgroundColor: 'rgba(255, 255, 255, 0.08)',
    borderRadius: 4,
    paddingHorizontal: 6,
    paddingVertical: 2,
  },
  demoBadgeText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 10,
    color: TOKENS.colors.textWhite60,
  },
  heroAmount: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.hero,
    lineHeight: TOKENS.lineHeights.hero,
    color: TOKENS.colors.text,
    letterSpacing: -0.5,
    marginTop: 4,
    ...TABULAR_NUMS,
  },
  deltaRow: {
    flexDirection: 'row',
    alignItems: 'center',
    marginTop: 6,
  },
  deltaSuffix: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
  },
  stackBarContainer: {
    marginTop: TOKENS.spacing.lg,
  },
  groupsContainer: {
    marginTop: TOKENS.spacing.xl,
    paddingHorizontal: TOKENS.spacing.xl,
  },
  groupTotalText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite60,
    ...TABULAR_NUMS,
  },
  groupTotalPercent: {
    color: TOKENS.colors.textWhite30,
  },
  assetCard: {
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.lg,
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
    overflow: 'hidden',
  },
  assetRow: {
    flexDirection: 'row',
    alignItems: 'center',
    paddingHorizontal: TOKENS.spacing.lg,
    minHeight: 56,
  },
  typeIndicator: {
    width: 4,
    height: 36,
    borderRadius: TOKENS.radii.full,
    marginRight: TOKENS.spacing.md,
  },
  assetDetails: {
    flex: 1,
    marginRight: TOKENS.spacing.md,
  },
  assetName: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.text,
  },
  assetSub: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textWhite45,
    marginTop: 2,
  },
  assetRight: {
    alignItems: 'flex-end',
  },
  assetValue: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.sm,
    color: TOKENS.colors.text,
    ...TABULAR_NUMS,
  },
  emptyCard: {
    backgroundColor: TOKENS.colors.surfaceRaised,
    borderRadius: TOKENS.radii.lg,
    padding: TOKENS.spacing.xl,
    alignItems: 'center',
    borderWidth: 1,
    borderColor: TOKENS.colors.border,
  },
  emptyText: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textWhite45,
    textAlign: 'center',
  },
  rowBorder: {
    borderTopWidth: 1,
    borderTopColor: TOKENS.colors.borderSubtle,
  },
  rowPressed: {
    opacity: 0.7,
  },
})
