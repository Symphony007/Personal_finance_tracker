/**
 * Dev-only Icon Sheet Modal.
 * Reachable from Profile > Developer.
 * Inspects all 12 hand-drawn SVG icons at 1x (24px) and 3x (72px) with geometric specifications and a grid toggle.
 */

import React, { useState } from 'react'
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
  const [showGrid, setShowGrid] = useState(true)

  if (!visible) return null

  return (
    <Modal visible={visible} animationType="slide" transparent={false} onRequestClose={onClose}>
      <SafeAreaView edges={['top', 'bottom']} style={styles.safeArea}>
        <View style={styles.header}>
          <View>
            <Text style={styles.title}>Icon Sheet ({ICON_REGISTRY.length} SVGs)</Text>
            <Text style={styles.sub}>24x24 grid · 2px safe area · 1.75 stroke</Text>
          </View>
          <View style={styles.headerActions}>
            <ScalePressable
              accessibilityRole="button"
              accessibilityLabel="Toggle grid"
              onPress={() => setShowGrid((g) => !g)}
              haptic="selection"
              style={[styles.gridToggleBtn, showGrid && styles.gridToggleBtnActive]}
            >
              <Text style={[styles.gridToggleText, showGrid && styles.gridToggleTextActive]}>
                {showGrid ? 'Grid on' : 'Grid off'}
              </Text>
            </ScalePressable>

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
                    <View style={[styles.canvas1x, showGrid && styles.gridCanvas]}>
                      {showGrid && <View style={styles.safeAreaOverlay1x} pointerEvents="none" />}
                      <IconComp size={24} color={TOKENS.colors.textPrimary} strokeWidth={1.75} />
                    </View>
                    <Text style={styles.scaleLabel}>1x (24px)</Text>
                  </View>

                  {/* 3x Preview (72px) */}
                  <View style={styles.previewBox}>
                    <View style={[styles.canvas3x, showGrid && styles.gridCanvas]}>
                      {showGrid && <View style={styles.safeAreaOverlay3x} pointerEvents="none" />}
                      <IconComp size={72} color={TOKENS.colors.textPrimary} strokeWidth={1.75} />
                    </View>
                    <Text style={styles.scaleLabel}>3x (72px)</Text>
                  </View>

                  {/* Active / Filled Preview if available */}
                  {item.hasFilled && (
                    <View style={styles.previewBox}>
                      <View style={[styles.canvas1x, showGrid && styles.gridCanvas]}>
                        {showGrid && <View style={styles.safeAreaOverlay1x} pointerEvents="none" />}
                        <IconComp size={24} color={TOKENS.colors.accent} filled={true} strokeWidth={1.75} />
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
  headerActions: {
    flexDirection: 'row',
    alignItems: 'center',
    gap: 8,
  },
  gridToggleBtn: {
    paddingHorizontal: 10,
    paddingVertical: 5,
    borderRadius: TOKENS.radii.full,
    backgroundColor: TOKENS.colors.s2,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
  },
  gridToggleBtnActive: {
    backgroundColor: 'rgba(200, 245, 66, 0.12)',
    borderColor: 'rgba(200, 245, 66, 0.3)',
  },
  gridToggleText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 11,
    color: TOKENS.colors.textSecondary,
  },
  gridToggleTextActive: {
    color: TOKENS.colors.lime,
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
    borderRadius: 18,
    backgroundColor: TOKENS.colors.s2,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
    alignItems: 'center',
    justifyContent: 'center',
  },
  scroll: {
    flex: 1,
  },
  scrollContent: {
    padding: TOKENS.spacing.lg,
    gap: 16,
  },
  iconCard: {
    backgroundColor: TOKENS.colors.s1,
    borderRadius: TOKENS.radii.md,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
    padding: 16,
  },
  cardHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    marginBottom: 14,
  },
  badge: {
    backgroundColor: TOKENS.colors.s2,
    paddingHorizontal: 7,
    paddingVertical: 2,
    borderRadius: 4,
    marginRight: 8,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
  },
  badgeText: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 10,
    color: TOKENS.colors.textSecondary,
  },
  iconName: {
    fontFamily: TOKENS.fonts.medium,
    fontSize: 14,
    color: TOKENS.colors.textPrimary,
    marginRight: 8,
  },
  iconId: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 11,
    color: TOKENS.colors.textTertiary,
  },
  previewRow: {
    flexDirection: 'row',
    alignItems: 'flex-end',
    gap: 20,
  },
  previewBox: {
    alignItems: 'center',
  },
  canvas1x: {
    width: 44,
    height: 44,
    borderRadius: 8,
    backgroundColor: TOKENS.colors.s2,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
    alignItems: 'center',
    justifyContent: 'center',
    position: 'relative',
  },
  canvas3x: {
    width: 96,
    height: 96,
    borderRadius: 12,
    backgroundColor: TOKENS.colors.s2,
    borderWidth: 1,
    borderColor: TOKENS.colors.hairline,
    alignItems: 'center',
    justifyContent: 'center',
    position: 'relative',
  },
  gridCanvas: {
    borderStyle: 'dashed',
    borderColor: 'rgba(255, 255, 255, 0.16)',
  },
  safeAreaOverlay1x: {
    position: 'absolute',
    width: 20,
    height: 20,
    borderWidth: 1,
    borderColor: 'rgba(200, 245, 66, 0.25)',
    borderStyle: 'dashed',
  },
  safeAreaOverlay3x: {
    position: 'absolute',
    width: 60,
    height: 60,
    borderWidth: 1,
    borderColor: 'rgba(200, 245, 66, 0.25)',
    borderStyle: 'dashed',
  },
  scaleLabel: {
    fontFamily: TOKENS.fonts.regular,
    fontSize: 10.5,
    color: TOKENS.colors.textTertiary,
    marginTop: 6,
  },
})
