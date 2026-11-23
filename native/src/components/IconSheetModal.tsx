/**
 * Dev-only Icon Sheet Modal.
 * Reachable from Profile > Developer.
 * Inspects all 12 hand-drawn SVG icons at 1x (24px) and 3x (72px) with geometric specifications.
 */

import React from 'react'
import { View, Text, StyleSheet, Modal, ScrollView } from 'react-native'
import { SafeAreaView } from 'react-native-safe-area-context'
import { TOKENS } from '../theme/tokens'
import { ICON_REGISTRY, CloseIcon } from '../icons'
import { ScalePressable } from './ScalePressable'

export interface IconSheetModalProps {
  visible: boolean
  onClose: () => void
}

export const IconSheetModal = React.memo(function IconSheetModal({
  visible,
  onClose,
}: IconSheetModalProps) {
  if (!visible) return null

  return (
    <Modal visible={visible} animationType="slide" transparent={false} onRequestClose={onClose}>
      <SafeAreaView edges={['top', 'bottom']} style={styles.safeArea}>
        <View style={styles.header}>
          <View>
            <Text style={styles.title}>Icon Sheet (12 SVGs)</Text>
            <Text style={styles.sub}>24x24 grid · 2px safe area · 1.75 stroke</Text>
          </View>
          <ScalePressable
            accessibilityRole="button"
            accessibilityLabel="Close icon sheet"
            onPress={onClose}
            haptic="light"
            style={styles.closeBtn}
          >
            <CloseIcon size={20} color={TOKENS.colors.textPrimary} />
          </ScalePressable>
        </View>

        <ScrollView
          style={styles.scroll}
          contentContainerStyle={styles.scrollContent}
          showsVerticalScrollIndicator={false}
        >
          {ICON_REGISTRY.map((item, index) => {
            const IconComp = item.Component
            return (
              <View key={item.id} style={styles.iconCard}>
                <View style={styles.cardHeader}>
                  <View style={styles.badge}>
                    <Text style={styles.badgeText}>#{index + 1}</Text>
                  </View>
                  <Text style={styles.iconName}>{item.name}</Text>
                  <Text style={styles.iconId}>`{item.id}`</Text>
                </View>

                <View style={styles.previewRow}>
                  {/* 1x Preview (24px) */}
                  <View style={styles.previewBox}>
                    <View style={styles.canvas1x}>
                      <IconComp size={24} color={TOKENS.colors.textPrimary} />
                    </View>
                    <Text style={styles.scaleLabel}>1x (24px)</Text>
                  </View>

                  {/* 3x Preview (72px) */}
                  <View style={styles.previewBox}>
                    <View style={styles.canvas3x}>
                      <IconComp size={72} color={TOKENS.colors.textPrimary} strokeWidth={1.75} />
                    </View>
                    <Text style={styles.scaleLabel}>3x (72px)</Text>
                  </View>

                  {/* Active / Filled Preview if available */}
                  {item.hasFilled && (
                    <View style={styles.previewBox}>
                      <View style={styles.canvas1x}>
                        <IconComp size={24} color={TOKENS.colors.accent} filled={true} />
                      </View>
                      <Text style={styles.scaleLabel}>Active / Filled</Text>
                    </View>
                  )}
                </View>
              </View>
            )
          })}
        </ScrollView>
      </SafeAreaView>
    </Modal>
  )
})

const styles = StyleSheet.create({
  safeArea: {
    flex: 1,
    backgroundColor: TOKENS.colors.canvas,
  },
  header: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: TOKENS.spacing.lg,
    paddingVertical: TOKENS.spacing.md,
    borderBottomWidth: 1,
    borderBottomColor: TOKENS.colors.hairline,
  },
  title: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: TOKENS.fontSizes.lg,
    color: TOKENS.colors.textPrimary,
  },
  sub: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textSecondary,
    marginTop: 2,
  },
  closeBtn: {
    width: 36,
    height: 36,
    borderRadius: TOKENS.radii.sm,
    backgroundColor: TOKENS.colors.s2,
    alignItems: 'center',
    justifyContent: 'center',
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
  },
  scroll: {
    flex: 1,
  },
  scrollContent: {
    padding: TOKENS.spacing.lg,
    gap: TOKENS.spacing.md,
  },
  iconCard: {
    backgroundColor: TOKENS.colors.s1,
    borderRadius: TOKENS.radii.md,
    padding: TOKENS.spacing.md,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
  },
  cardHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
    marginBottom: TOKENS.spacing.md,
  },
  badge: {
    backgroundColor: TOKENS.colors.s3,
    paddingHorizontal: 6,
    paddingVertical: 2,
    borderRadius: 4,
  },
  badgeText: {
    fontFamily: TOKENS.fonts.semiBold,
    fontSize: 10,
    color: TOKENS.colors.accent,
  },
  iconName: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: TOKENS.fontSizes.base,
    color: TOKENS.colors.textPrimary,
    flex: 1,
  },
  iconId: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: TOKENS.fontSizes.xs,
    color: TOKENS.colors.textTertiary,
  },
  previewRow: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: TOKENS.spacing.lg,
  },
  previewBox: {
    alignItems: 'center',
    gap: 6,
  },
  canvas1x: {
    width: 44,
    height: 44,
    borderRadius: TOKENS.radii.sm,
    backgroundColor: TOKENS.colors.s2,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
    alignItems: 'center',
    justifyContent: 'center',
  },
  canvas3x: {
    width: 88,
    height: 88,
    borderRadius: TOKENS.radii.sm,
    backgroundColor: TOKENS.colors.s2,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
    alignItems: 'center',
    justifyContent: 'center',
  },
  scaleLabel: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textSecondary,
  },
})
