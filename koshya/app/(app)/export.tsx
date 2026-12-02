import React, { useState } from 'react';
import { View, StyleSheet } from 'react-native';
import * as DocumentPicker from 'expo-document-picker';
import { File } from 'expo-file-system';
import { Screen } from '../../src/components/Screen';
import { Text } from '../../src/components/Text';
import { Button } from '../../src/components/Button';
import { BackButton } from '../../src/components/BackButton';
import { Divider } from '../../src/components/Divider';
import {
  importJsonBackupText,
  shareJsonExport,
  shareSqliteSnapshot,
} from '../../src/db/databaseService';
import { ValidationError } from '../../src/db/types';
import { colors, space, radius } from '../../src/design/theme';

export default function ExportImportScreen() {
  const [busyAction, setBusyAction] = useState<'json' | 'snapshot' | 'import' | null>(null);
  const [statusMessage, setStatusMessage] = useState<string | null>(null);
  const [errorList, setErrorList] = useState<string[]>([]);

  const handleExportJson = async () => {
    try {
      setBusyAction('json');
      setStatusMessage(null);
      setErrorList([]);
      await shareJsonExport();
      setStatusMessage('Unencrypted JSON v2 backup exported.');
    } catch (err) {
      setErrorList([err instanceof Error ? err.message : 'JSON export failed.']);
    } finally {
      setBusyAction(null);
    }
  };

  const handleExportSnapshot = async () => {
    try {
      setBusyAction('snapshot');
      setStatusMessage(null);
      setErrorList([]);
      await shareSqliteSnapshot();
      setStatusMessage('Consistent SQLite snapshot created via VACUUM INTO.');
    } catch (err) {
      setErrorList([err instanceof Error ? err.message : 'Snapshot export failed.']);
    } finally {
      setBusyAction(null);
    }
  };

  const handleImportJson = async () => {
    try {
      setBusyAction('import');
      setStatusMessage(null);
      setErrorList([]);

      const picked = await DocumentPicker.getDocumentAsync({
        type: ['application/json', 'text/plain', '*/*'],
        copyToCacheDirectory: true,
      });

      if (picked.canceled || !picked.assets || picked.assets.length === 0) {
        return;
      }

      const file = new File(picked.assets[0].uri);
      const rawText = await file.text();
      const summary = importJsonBackupText(rawText);

      setStatusMessage(
        `Import complete: ${summary.inserted} added, ${summary.updated} updated, ${summary.skippedLowerOrEqualRev} kept at newer/equal rev.`
      );
    } catch (err) {
      if (err instanceof ValidationError) {
        setErrorList([
          'Import rejected — nothing was written:',
          ...err.errors.slice(0, 8),
        ]);
      } else {
        setErrorList([
          'Import failed — nothing was written:',
          err instanceof Error ? err.message : String(err),
        ]);
      }
    } finally {
      setBusyAction(null);
    }
  };

  return (
    <Screen scroll>
      <View style={styles.topNav}>
        <BackButton />
      </View>

      <View style={styles.header}>
        <Text variant="pageTitle" color="text1">
          Export & Restore
        </Text>
        <Text variant="body" color="text2" style={styles.subtitle}>
          Keep a portable copy of your local Koshya ledger.
        </Text>
      </View>

      <View style={styles.warningBox}>
        <Text variant="label" color="negative" style={styles.warningTitle}>
          Unencrypted export
        </Text>
        <Text variant="caption" color="text2" style={styles.warningBody}>
          Exported files are not encrypted in this version. Anyone with access to the exported file can read your accounts, notes, and amounts.
        </Text>
      </View>

      <View style={styles.section}>
        <Text variant="heading" color="text1" style={styles.sectionTitle}>
          Export
        </Text>
        <View style={styles.buttonGroup}>
          <Button
            label="Export JSON backup (v2)"
            loadingLabel="Exporting JSON…"
            loading={busyAction === 'json'}
            disabled={busyAction !== null}
            variant="primary"
            onPress={handleExportJson}
          />
          <Button
            label="Export SQLite snapshot"
            loadingLabel="Snapshotting…"
            loading={busyAction === 'snapshot'}
            disabled={busyAction !== null}
            variant="secondary"
            onPress={handleExportSnapshot}
          />
        </View>
      </View>

      <Divider style={styles.divider} />

      <View style={styles.section}>
        <Text variant="heading" color="text1" style={styles.sectionTitle}>
          Import
        </Text>
        <Text variant="caption" color="text2" style={styles.importCaption}>
          Validates all records strictly before writing. Merges by id where the higher revision wins.
        </Text>
        <Button
          label="Import JSON backup"
          loadingLabel="Importing…"
          loading={busyAction === 'import'}
          disabled={busyAction !== null}
          variant="secondary"
          onPress={handleImportJson}
        />
      </View>

      {statusMessage ? (
        <View style={styles.statusBox}>
          <Text variant="caption" color="positive">
            {statusMessage}
          </Text>
        </View>
      ) : null}

      {errorList.length > 0 ? (
        <View style={styles.errorBox}>
          {errorList.map((msg, i) => (
            <Text key={`${i}-${msg}`} variant="caption" color="negative" style={styles.errorLine}>
              {msg}
            </Text>
          ))}
        </View>
      ) : null}
    </Screen>
  );
}

const styles = StyleSheet.create({
  topNav: {
    alignItems: 'flex-start',
    marginBottom: space.xs,
  },
  header: {
    paddingBottom: space.lg,
  },
  subtitle: {
    marginTop: space.xs,
  },
  warningBox: {
    backgroundColor: colors.surface1,
    borderWidth: 1,
    borderColor: colors.negative,
    borderRadius: radius.row,
    padding: space.md,
    marginBottom: space.xl,
  },
  warningTitle: {
    marginBottom: space.xs,
  },
  warningBody: {
    lineHeight: 18,
  },
  section: {
    paddingVertical: space.sm,
  },
  sectionTitle: {
    marginBottom: space.md,
  },
  buttonGroup: {
    gap: space.md,
  },
  divider: {
    marginVertical: space.xl,
  },
  importCaption: {
    marginBottom: space.md,
    lineHeight: 18,
  },
  statusBox: {
    marginTop: space.xl,
    padding: space.md,
    backgroundColor: colors.surface1,
    borderRadius: radius.row,
    borderWidth: 1,
    borderColor: colors.positive,
  },
  errorBox: {
    marginTop: space.xl,
    padding: space.md,
    backgroundColor: colors.surface1,
    borderRadius: radius.row,
    borderWidth: 1,
    borderColor: colors.negative,
    gap: space.xs,
  },
  errorLine: {
    lineHeight: 18,
  },
});
