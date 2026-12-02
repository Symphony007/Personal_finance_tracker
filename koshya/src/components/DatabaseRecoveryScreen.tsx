import React, { useState } from 'react';
import {
  View,
  ScrollView,
  Pressable,
  Clipboard,
  Share,
  StyleSheet,
} from 'react-native';
import { Screen } from './Screen';
import { Text } from './Text';
import { Button } from './Button';
import { Divider } from './Divider';
import {
  DbBootState,
  initializeDatabase,
  shareJsonExport,
} from '../db/databaseService';
import { colors, space, radius } from '../design/theme';

export interface DatabaseRecoveryScreenProps {
  bootState: DbBootState;
  onRetry?: () => void;
}

/**
 * Recovery screen displayed when local startup checks do not reach 'ready'.
 * - Separates DatabaseCorruptionError ("Database may be damaged") from file-system /
 *   path / unknown errors ("Startup check failed", Retry, never implies data loss).
 * - Never deletes or overwrites koshya.db on any error.
 * - Wraps content in a ScrollView with a short one-line headline and a collapsed
 *   "Details" section containing a Copy button.
 */
export function DatabaseRecoveryScreen({
  bootState,
  onRetry,
}: DatabaseRecoveryScreenProps) {
  const [detailsOpen, setDetailsOpen] = useState(false);
  const [copied, setCopied] = useState(false);
  const [exportStatus, setExportStatus] = useState<string | null>(null);
  const [exporting, setExporting] = useState(false);
  const [retrying, setRetrying] = useState(false);

  const isTooNew = bootState.status === 'too_new';
  const isCorrupted = bootState.status === 'corrupted';
  const isMigrationFailed = bootState.status === 'migration_failed';

  // Short one-line message at top
  const title = isTooNew
    ? 'Update required'
    : isCorrupted
    ? 'Database may be damaged'
    : isMigrationFailed
    ? 'Update failed, your data is safe'
    : 'Startup check failed';

  const summary = isTooNew
    ? `Your ledger (schema v${bootState.dbVersion ?? '?'}) requires a newer version of Koshya than v${bootState.appSchemaVersion ?? '?'}. Nothing was opened or changed.`
    : isCorrupted
    ? 'An integrity check failed. Your database file was left untouched. You can export readable data below.'
    : isMigrationFailed
    ? 'A database upgrade did not finish, so your pre-update copy was restored safely.'
    : 'Koshya could not complete its startup check. Your local data has not been modified.';

  const technicalDetails = [
    `status: ${bootState.status}`,
    `step: ${bootState.failedStep ?? 'unknown'}`,
    bootState.error ? `error: ${bootState.error.name}: ${bootState.error.message}` : null,
    bootState.error?.stack ? `\n${bootState.error.stack}` : null,
  ]
    .filter(Boolean)
    .join('\n');

  const handleCopyDetails = async () => {
    try {
      if (typeof Clipboard?.setString === 'function') {
        Clipboard.setString(technicalDetails);
      } else {
        await Share.share({ message: technicalDetails });
      }
      setCopied(true);
      setTimeout(() => setCopied(false), 2000);
    } catch {
      try {
        await Share.share({ message: technicalDetails });
      } catch {}
    }
  };

  const handleRetry = () => {
    try {
      setRetrying(true);
      setExportStatus(null);
      if (onRetry) {
        onRetry();
      } else {
        initializeDatabase();
      }
    } finally {
      setRetrying(false);
    }
  };

  const handleExportReadable = async () => {
    try {
      setExporting(true);
      setExportStatus(null);
      const { warnings } = await shareJsonExport();
      if (warnings.length > 0) {
        setExportStatus(`Exported readable tables with ${warnings.length} warning(s).`);
      } else {
        setExportStatus('Readable data exported.');
      }
    } catch (err) {
      setExportStatus(
        err instanceof Error ? err.message : 'Failed to export readable data.'
      );
    } finally {
      setExporting(false);
    }
  };

  return (
    <Screen scroll={false} style={styles.root}>
      <ScrollView
        showsVerticalScrollIndicator={false}
        contentContainerStyle={styles.scrollContent}
      >
        <Text variant="title" color="text1" numberOfLines={1} style={styles.title}>
          {title}
        </Text>
        <Text variant="body" color="text2" style={styles.body}>
          {summary}
        </Text>

        <View style={styles.actions}>
          {!isTooNew && (
            <Button
              label="Retry"
              loadingLabel="Retrying…"
              loading={retrying}
              variant={isCorrupted || isMigrationFailed ? 'secondary' : 'primary'}
              onPress={handleRetry}
            />
          )}

          {(isCorrupted || isMigrationFailed) && (
            <>
              <Button
                label="Export readable data"
                loadingLabel="Exporting…"
                loading={exporting}
                variant="primary"
                onPress={handleExportReadable}
              />
              <Text variant="caption" color="text3" style={styles.warningText}>
                Exports are unencrypted JSON files. Store the file securely.
              </Text>
            </>
          )}
        </View>

        {exportStatus ? (
          <Text variant="caption" color="text2" style={styles.statusText}>
            {exportStatus}
          </Text>
        ) : null}

        <Divider style={styles.divider} />

        {/* Collapsed technical details with Copy button */}
        <Pressable
          onPress={() => setDetailsOpen((prev) => !prev)}
          accessibilityRole="button"
          accessibilityLabel="Toggle technical error details"
          style={styles.detailsToggle}
        >
          <Text variant="label" color="text2">
            {detailsOpen ? 'Hide details' : 'Details'}
          </Text>
          <Text variant="caption" color="text3">
            {detailsOpen ? '▲' : '▼'}
          </Text>
        </Pressable>

        {detailsOpen && (
          <View style={styles.detailBox}>
            <View style={styles.detailHeader}>
              <Text variant="caption" color="text3">
                Step: {bootState.failedStep ?? 'unknown'}
              </Text>
              <Pressable
                onPress={handleCopyDetails}
                hitSlop={8}
                accessibilityRole="button"
                accessibilityLabel="Copy error details"
                style={styles.copyButton}
              >
                <Text variant="label" color="text1">
                  {copied ? 'Copied' : 'Copy'}
                </Text>
              </Pressable>
            </View>
            <Text variant="caption" color="negative" selectable style={styles.detailText}>
              {technicalDetails}
            </Text>
          </View>
        )}
      </ScrollView>
    </Screen>
  );
}

const styles = StyleSheet.create({
  root: {
    flex: 1,
  },
  scrollContent: {
    flexGrow: 1,
    justifyContent: 'center',
    paddingVertical: space.xl,
  },
  title: {
    marginBottom: space.md,
  },
  body: {
    lineHeight: 24,
  },
  actions: {
    marginTop: space.xl,
    gap: space.md,
  },
  warningText: {
    lineHeight: 18,
  },
  statusText: {
    marginTop: space.md,
  },
  divider: {
    marginVertical: space.xl,
  },
  detailsToggle: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: space.sm,
  },
  detailBox: {
    marginTop: space.sm,
    padding: space.md,
    backgroundColor: colors.surface1,
    borderRadius: radius.row,
    borderWidth: 1,
    borderColor: colors.lineStrong,
    gap: space.sm,
  },
  detailHeader: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
  },
  copyButton: {
    paddingHorizontal: space.sm,
    paddingVertical: space.xs,
    backgroundColor: colors.surface2,
    borderRadius: radius.pill,
  },
  detailText: {
    lineHeight: 18,
  },
});
