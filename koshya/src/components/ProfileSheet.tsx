import React, { useState } from 'react';
import { View, StyleSheet, Pressable, ScrollView } from 'react-native';
import { useRouter, type Href } from 'expo-router';
import {
  colors,
  space,
  gutter,
  componentSizes,
  radius,
} from '../design/theme';
import { Text } from './Text';
import { Avatar } from './Avatar';
import { Divider } from './Divider';
import { Toggle } from './Toggle';
import { Sheet } from './Sheet';
import { useAuth } from '../auth/AuthContext';
import { useDebugFlags, IS_DEBUG } from '../dev/debugFlags';
import { useSettings } from '../settings/settingsStore';
import { getBootState, getDatabaseOrThrow } from '../db/databaseService';
import { seedDemoTransactions, clearDemoTransactions } from '../db/seed';
import { defaultChangeNotifier } from '../db/changeNotifier';
import { runOnDevice50kBenchmark } from '../dev/benchmark50k';

// Wired to real settings in later stages

export interface ProfileSheetProps {
  visible: boolean;
  onClose: () => void;
}

export function ProfileSheet({ visible, onClose }: ProfileSheetProps) {
  const router = useRouter();
  const { profile, signOut } = useAuth();
  const { flags, setFlag, crashReport, dismissCrashReport } = useDebugFlags();

  // Persistent in-memory settings store
  const [settings, updateSettings] = useSettings();
  const [benchSummary, setBenchSummary] = useState<string | null>(null);

  const handleOpenGallery = () => {
    onClose();
    router.push('/gallery');
  };

  const handleOpenExport = () => {
    onClose();
    router.push('/(app)/export' as Href);
  };

  const handleLoadDemo = () => {
    if (getBootState().status !== 'ready') return;
    seedDemoTransactions(getDatabaseOrThrow(), defaultChangeNotifier);
  };

  const handleClearDemo = () => {
    if (getBootState().status !== 'ready') return;
    clearDemoTransactions(getDatabaseOrThrow(), defaultChangeNotifier);
    setBenchSummary(null);
  };

  const handleBenchmark50k = () => {
    if (getBootState().status !== 'ready') return;
    const res = runOnDevice50kBenchmark(getDatabaseOrThrow(), defaultChangeNotifier);
    if (res) {
      setBenchSummary(`${res.aggMs.toFixed(1)}ms / ${res.listMs.toFixed(1)}ms`);
    }
  };

  const handleSignOut = async () => {
    onClose();
    await signOut();
  };

  const sheetHeader = (
    <View style={styles.headerContainer}>
      <View style={styles.avatarWrapper}>
        <Avatar name={profile?.name} size="large" />
      </View>
      <Text variant="heading" color="text1" style={styles.nameText}>
        {profile?.name ?? 'Friend'}
      </Text>
      <Text variant="caption" color="text2" style={styles.emailText}>
        {profile?.email ?? 'friend@koshya.local'}
      </Text>
      <Divider style={styles.headerDivider} />
    </View>
  );

  return (
    <Sheet visible={visible} onClose={onClose} header={sheetHeader}>
      <ScrollView
        showsVerticalScrollIndicator={false}
        contentContainerStyle={styles.scrollContent}
      >
        {/* Crash marker banner (dev only) */}
        {IS_DEBUG && crashReport && (
          <View style={styles.crashMarkerBox}>
            <View style={styles.crashMarkerTextWrapper}>
              <Text variant="caption" color="negative">
                Previous session ended unexpectedly at {crashReport.time}. Last page: {crashReport.lastPage}.
              </Text>
              {crashReport.breadcrumbs && crashReport.breadcrumbs.length > 0 && (
                <View style={styles.breadcrumbsContainer}>
                  <Text variant="caption" color="text2" style={styles.breadcrumbsTitle}>
                    Last breadcrumbs:
                  </Text>
                  {crashReport.breadcrumbs.map((b, idx) => (
                    <Text key={`${b.timestamp}-${idx}`} variant="caption" color="text3">
                      • {b.name}
                    </Text>
                  ))}
                </View>
              )}
            </View>
            <Pressable
              onPress={dismissCrashReport}
              hitSlop={8}
              style={styles.dismissButton}
              accessibilityRole="button"
              accessibilityLabel="Dismiss crash alert"
            >
              <Text variant="caption" color="text2">
                Dismiss
              </Text>
            </Pressable>
          </View>
        )}

        {/* Settings rows */}
        <View style={styles.settingsRow}>
          <Text variant="body" color="text1">
            Backup and sync
          </Text>
          <Text variant="body" color="text2">
            Not set up yet
          </Text>
        </View>
        <Divider />

        <Pressable
          onPress={handleOpenExport}
          accessibilityRole="button"
          accessibilityLabel="Export or restore data"
          style={styles.settingsRow}
        >
          <Text variant="body" color="text1">
            Export data
          </Text>
          <Text variant="body" color="text2">
            JSON / Snapshot
          </Text>
        </Pressable>
        <Divider />

        <View style={styles.settingsRow}>
          <Text variant="body" color="text1">
            Currency
          </Text>
          <Text variant="body" color="text2">
            Indian rupee
          </Text>
        </View>
        <Divider />

        <View style={styles.settingsRow}>
          <Text variant="body" color="text1">
            App lock
          </Text>
          <Toggle
            value={settings.appLock}
            onValueChange={(val) => updateSettings({ appLock: val })}
            accessibilityLabel="Toggle app lock"
          />
        </View>
        <Divider />

        <View style={styles.settingsRow}>
          <Text variant="body" color="text1">
            AI categorisation
          </Text>
          <Toggle
            value={settings.aiCategorisation}
            onValueChange={(val) => updateSettings({ aiCategorisation: val })}
            accessibilityLabel="Toggle AI categorisation"
          />
        </View>
        <Text variant="caption" color="text2" style={styles.aiHelperText}>
          Sends only the note text of entries it cannot place itself.
        </Text>
        <Divider />

        {/* In debug mode: Design gallery link */}
        {IS_DEBUG && (
          <>
            <Pressable
              onPress={handleOpenGallery}
              accessibilityRole="button"
              accessibilityLabel="Open design gallery"
              style={styles.settingsRow}
            >
              <Text variant="body" color="text1">
                Design gallery
              </Text>
            </Pressable>
            <Divider />
          </>
        )}

        {/* In debug mode: Developer section */}
        {IS_DEBUG && (
          <View style={styles.devSection}>
            <Text variant="label" color="text2" style={styles.devSectionTitle}>
              Developer
            </Text>
            <Text variant="caption" color="text3" style={styles.devSectionCaption}>
              For finding crashes. Turn things off one at a time.
            </Text>

            <View style={styles.settingsRow}>
              <Text variant="body" color="text1">
                Skia chart
              </Text>
              <Toggle
                value={flags.skiaChart}
                onValueChange={(val) => setFlag('skiaChart', val)}
                accessibilityLabel="Toggle Skia chart"
              />
            </View>
            <Divider />

            <View style={styles.settingsRow}>
              <Text variant="body" color="text1">
                Page swiping
              </Text>
              <Toggle
                value={flags.pager}
                onValueChange={(val) => setFlag('pager', val)}
                accessibilityLabel="Toggle Page swiping"
              />
            </View>
            <Divider />

            <View style={styles.settingsRow}>
              <Text variant="body" color="text1">
                Keep pages mounted
              </Text>
              <Toggle
                value={flags.keepPagesMounted}
                onValueChange={(val) => setFlag('keepPagesMounted', val)}
                accessibilityLabel="Toggle Keep pages mounted"
              />
            </View>
            <Divider />

            <View style={styles.settingsRow}>
              <Text variant="body" color="text1">
                Header collapse animation
              </Text>
              <Toggle
                value={flags.headerCollapse}
                onValueChange={(val) => setFlag('headerCollapse', val)}
                accessibilityLabel="Toggle Header collapse animation"
              />
            </View>
            <Divider />

            <View style={styles.settingsRow}>
              <Text variant="body" color="text1">
                Haptics
              </Text>
              <Toggle
                value={flags.haptics}
                onValueChange={(val) => setFlag('haptics', val)}
                accessibilityLabel="Toggle Haptics"
              />
            </View>
            <Divider />

            <View style={styles.settingsRow}>
              <Text variant="body" color="text1">
                Bar draw-in animation
              </Text>
              <Toggle
                value={flags.barAnimation}
                onValueChange={(val) => setFlag('barAnimation', val)}
                accessibilityLabel="Toggle Bar draw-in animation"
              />
            </View>
            <Divider />

            <View style={styles.settingsRow}>
              <Text variant="body" color="text1">
                Bouncy motion
              </Text>
              <Toggle
                value={flags.bouncyMotion}
                onValueChange={(val) => setFlag('bouncyMotion', val)}
                accessibilityLabel="Toggle Bouncy motion"
              />
            </View>
            <Divider />

            <View style={styles.settingsRow}>
              <Text variant="body" color="text1">
                JS FPS overlay
              </Text>
              <Toggle
                value={flags.jsFpsOverlay}
                onValueChange={(val) => setFlag('jsFpsOverlay', val)}
                accessibilityLabel="Toggle JS FPS overlay"
              />
            </View>
            <Divider />

            <View style={styles.settingsRow}>
              <Text variant="body" color="text1">
                Scrub enabled
              </Text>
              <Toggle
                value={flags.scrubEnabled}
                onValueChange={(val) => setFlag('scrubEnabled', val)}
                accessibilityLabel="Toggle Scrub enabled"
              />
            </View>
            <Divider />

            <View style={styles.settingsRow}>
              <Text variant="body" color="text1">
                Scrub pager lock
              </Text>
              <Toggle
                value={flags.scrubPagerLock}
                onValueChange={(val) => setFlag('scrubPagerLock', val)}
                accessibilityLabel="Toggle Scrub pager lock"
              />
            </View>
            <Divider />

            <View style={styles.settingsRow}>
              <Text variant="body" color="text1">
                Scrub list lock
              </Text>
              <Toggle
                value={flags.scrubListLock}
                onValueChange={(val) => setFlag('scrubListLock', val)}
                accessibilityLabel="Toggle Scrub list lock"
              />
            </View>
            <Divider />

            <View style={styles.settingsRow}>
              <Text variant="body" color="text1">
                Scrub tooltip
              </Text>
              <Toggle
                value={flags.scrubTooltip}
                onValueChange={(val) => setFlag('scrubTooltip', val)}
                accessibilityLabel="Toggle Scrub tooltip"
              />
            </View>
            <Divider />

            <View style={styles.settingsRow}>
              <Text variant="body" color="text1">
                Scrub tooltip text
              </Text>
              <Toggle
                value={flags.scrubTooltipText}
                onValueChange={(val) => setFlag('scrubTooltipText', val)}
                accessibilityLabel="Toggle Scrub tooltip text"
              />
            </View>
            <Divider />

            <View style={styles.settingsRow}>
              <Text variant="body" color="text1">
                Scrub haptics
              </Text>
              <Toggle
                value={flags.scrubHaptics}
                onValueChange={(val) => setFlag('scrubHaptics', val)}
                accessibilityLabel="Toggle Scrub haptics"
              />
            </View>
            <Divider />

            <Pressable
              onPress={handleLoadDemo}
              accessibilityRole="button"
              accessibilityLabel="Load demo transactions"
              style={styles.settingsRow}
            >
              <Text variant="body" color="text1">
                Load demo data
              </Text>
              <Text variant="caption" color="text2">
                is_demo=1
              </Text>
            </Pressable>
            <Divider />

            <Pressable
              onPress={handleClearDemo}
              accessibilityRole="button"
              accessibilityLabel="Clear demo transactions"
              style={styles.settingsRow}
            >
              <Text variant="body" color="text1">
                Clear demo data
              </Text>
              <Text variant="caption" color="text2">
                Soft delete
              </Text>
            </Pressable>
            <Divider />

            <Pressable
              onPress={handleBenchmark50k}
              accessibilityRole="button"
              accessibilityLabel="Benchmark 50,000 demo rows"
              style={styles.settingsRow}
            >
              <Text variant="body" color="text1">
                Benchmark 50k demo rows
              </Text>
              <Text variant="caption" color="text2">
                {benchSummary ?? 'Agg / List ms'}
              </Text>
            </Pressable>
            <Divider />
          </View>
        )}

        {/* Sign out */}
        <Pressable
          onPress={handleSignOut}
          accessibilityRole="button"
          accessibilityLabel="Sign out"
          style={styles.settingsRow}
        >
          <Text variant="body" color="negative">
            Sign out
          </Text>
        </Pressable>

        {/* Footer */}
        <View style={styles.footerContainer}>
          <Text variant="caption" color="text3">
            Koshya 0.1
          </Text>
        </View>
      </ScrollView>
    </Sheet>
  );
}

const styles = StyleSheet.create({
  headerContainer: {
    alignItems: 'center',
    paddingHorizontal: gutter,
    paddingTop: space.xs,
  },
  avatarWrapper: {
    marginBottom: space.sm,
  },
  nameText: {
    textAlign: 'center',
  },
  emailText: {
    textAlign: 'center',
    marginTop: space.xs,
  },
  headerDivider: {
    marginTop: space.lg,
    width: '100%',
  },
  scrollContent: {
    paddingHorizontal: gutter,
    paddingBottom: space.xl,
  },
  settingsRow: {
    minHeight: componentSizes.rowMinHeight,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: space.md,
  },
  aiHelperText: {
    marginTop: -space.xs,
    marginBottom: space.md,
  },
  crashMarkerBox: {
    backgroundColor: colors.surface2,
    borderWidth: 1,
    borderColor: colors.negative,
    borderRadius: radius.row,
    padding: space.md,
    marginBottom: space.md,
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
  },
  crashMarkerTextWrapper: {
    flex: 1,
    marginRight: space.sm,
  },
  breadcrumbsContainer: {
    marginTop: space.xs,
    paddingTop: space.xs,
    borderTopWidth: 1,
    borderTopColor: colors.line,
  },
  breadcrumbsTitle: {
    marginBottom: 2,
  },
  dismissButton: {
    paddingHorizontal: space.xs,
    paddingVertical: space.xs,
  },
  devSection: {
    marginTop: space.lg,
    marginBottom: space.sm,
  },
  devSectionTitle: {
    marginBottom: space.xs,
  },
  devSectionCaption: {
    marginBottom: space.md,
  },
  footerContainer: {
    alignItems: 'center',
    paddingTop: space.xl,
    paddingBottom: space.md,
  },
});
