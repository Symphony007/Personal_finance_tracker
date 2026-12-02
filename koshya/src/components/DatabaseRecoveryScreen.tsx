import React, { useState } from 'react';
import { View, StyleSheet } from 'react-native';
import { Screen } from './Screen';
import { Text } from './Text';
import { Button } from './Button';
import { Divider } from './Divider';
import { DbBootState, shareJsonExport } from '../db/databaseService';
import { colors, space, radius } from '../design/theme';

export interface DatabaseRecoveryScreenProps {
  bootState: DbBootState;
}

/**
 * Displayed when local database startup detects DatabaseTooNewError,
 * MigrationFailedError, or PRAGMA quick_check corruption.
 * Local recovery only (no cloud options yet).
 */
export function DatabaseRecoveryScreen({ bootState }: DatabaseRecoveryScreenProps) {
  const [exportStatus, setExportStatus] = useState<string | null>(null);
  const [exporting, setExporting] = useState(false);

  const isTooNew = bootState.status === 'too_new';
  const isMigrationFailed = bootState.status === 'migration_failed';

  const title = isTooNew
    ? 'Update required'
    : isMigrationFailed
    ? 'Update failed, your data is safe'
    : 'Database needs recovery';

  const body = isTooNew
    ? `Your ledger database (schema v${bootState.dbVersion ?? '?'}) was written by a newer version of Koshya than this app (v${bootState.appSchemaVersion ?? '?'}). To keep your records safe, nothing was opened or changed. Install the latest Koshya version to continue.`
    : isMigrationFailed
    ? 'A database upgrade could not finish, so Koshya restored your pre-update copy without modifying your records. You can export a readable backup below.'
    : 'Koshya found an integrity issue during startup checks. You can export all readable local data to an unencrypted JSON file below.';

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
      <View style={styles.container}>
        <Text variant="title" color="text1" style={styles.title}>
          {title}
        </Text>
        <Text variant="body" color="text2" style={styles.body}>
          {body}
        </Text>

        {bootState.error?.message ? (
          <View style={styles.detailBox}>
            <Text variant="caption" color="negative">
              {bootState.error.message}
            </Text>
          </View>
        ) : null}

        <Divider style={styles.divider} />

        {!isTooNew && (
          <View style={styles.actions}>
            <Text variant="caption" color="text2" style={styles.warningText}>
              Note: Recovery exports are unencrypted JSON files. Store the file securely.
            </Text>
            <Button
              label="Export readable data"
              loadingLabel="Exporting…"
              loading={exporting}
              variant="primary"
              onPress={handleExportReadable}
            />
          </View>
        )}

        {exportStatus ? (
          <Text variant="caption" color="text2" style={styles.statusText}>
            {exportStatus}
          </Text>
        ) : null}
      </View>
    </Screen>
  );
}

const styles = StyleSheet.create({
  root: {
    justifyContent: 'center',
  },
  container: {
    paddingVertical: space.xl,
  },
  title: {
    marginBottom: space.md,
  },
  body: {
    lineHeight: 24,
  },
  detailBox: {
    marginTop: space.lg,
    padding: space.md,
    backgroundColor: colors.surface1,
    borderRadius: radius.row,
    borderWidth: 1,
    borderColor: colors.lineStrong,
  },
  divider: {
    marginVertical: space.xl,
  },
  actions: {
    gap: space.md,
  },
  warningText: {
    lineHeight: 18,
  },
  statusText: {
    marginTop: space.md,
  },
});
