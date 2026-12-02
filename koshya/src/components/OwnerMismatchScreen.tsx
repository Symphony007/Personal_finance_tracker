import React, { useState } from 'react';
import { View, ScrollView, StyleSheet } from 'react-native';
import { Screen } from './Screen';
import { Text } from './Text';
import { Button } from './Button';
import { Divider } from './Divider';
import { shareJsonExport } from '../db/databaseService';
import { colors, space, radius } from '../design/theme';

export interface OwnerMismatchScreenProps {
  existingOwnerId: string;
  incomingEmail: string;
  onExportSuccess?: () => void;
  onWipeAndContinue: () => Promise<void>;
  onCancel: () => void;
}

/**
 * Recovery screen presented when the signed-in account does not match the
 * local database's `owner_user_id`. Offers:
 * - Export data (unencrypted JSON v2)
 * - Wipe and continue (with explicit confirmation)
 * - Cancel (keeps existing local database untouched)
 */
export function OwnerMismatchScreen({
  existingOwnerId,
  incomingEmail,
  onWipeAndContinue,
  onCancel,
}: OwnerMismatchScreenProps) {
  const [confirmingWipe, setConfirmingWipe] = useState(false);
  const [exporting, setExporting] = useState(false);
  const [wiping, setWiping] = useState(false);
  const [statusMessage, setStatusMessage] = useState<string | null>(null);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);

  const handleExport = async () => {
    try {
      setExporting(true);
      setStatusMessage(null);
      setErrorMessage(null);
      await shareJsonExport();
      setStatusMessage('Existing local data exported (unencrypted JSON v2).');
    } catch (err) {
      setErrorMessage(
        err instanceof Error ? err.message : 'Failed to export local data.'
      );
    } finally {
      setExporting(false);
    }
  };

  const handleConfirmWipe = async () => {
    try {
      setWiping(true);
      setErrorMessage(null);
      await onWipeAndContinue();
    } catch (err) {
      setErrorMessage(
        err instanceof Error ? err.message : 'Could not reset local database.'
      );
      setWiping(false);
    }
  };

  return (
    <Screen scroll={false} style={styles.root}>
      <ScrollView
        showsVerticalScrollIndicator={false}
        contentContainerStyle={styles.scrollContent}
      >
        <Text variant="title" color="text1" style={styles.title}>
          Different account on this device
        </Text>
        <Text variant="body" color="text2" style={styles.body}>
          This device currently holds local ledger data for{' '}
          <Text variant="body" color="text1">
            {existingOwnerId}
          </Text>
          . You signed in as{' '}
          <Text variant="body" color="text1">
            {incomingEmail}
          </Text>
          . Koshya will not merge two accounts&apos; records.
        </Text>

        <Divider style={styles.divider} />

        <View style={styles.actions}>
          <Button
            label="Export data"
            loadingLabel="Exporting…"
            loading={exporting}
            disabled={wiping}
            variant="secondary"
            onPress={handleExport}
          />
          <Text variant="caption" color="text3" style={styles.note}>
            Backup exports are unencrypted JSON files.
          </Text>

          {!confirmingWipe ? (
            <Button
              label="Wipe and continue"
              variant="ghost"
              labelColor="negative"
              disabled={exporting || wiping}
              onPress={() => setConfirmingWipe(true)}
            />
          ) : (
            <View style={styles.confirmBox}>
              <Text variant="label" color="negative">
                Confirm permanent wipe
              </Text>
              <Text variant="caption" color="text2" style={styles.confirmText}>
                All local accounts, categories, and transactions for {existingOwnerId} on
                this phone will be erased before continuing as {incomingEmail}. Export
                first if you want a copy.
              </Text>
              <View style={styles.confirmButtons}>
                <Button
                  label="Confirm wipe and continue"
                  loadingLabel="Wiping…"
                  loading={wiping}
                  disabled={exporting}
                  variant="primary"
                  onPress={handleConfirmWipe}
                />
                <Button
                  label="Keep existing data"
                  variant="ghost"
                  disabled={wiping}
                  onPress={() => setConfirmingWipe(false)}
                />
              </View>
            </View>
          )}

          <Button
            label="Cancel"
            variant="ghost"
            disabled={exporting || wiping}
            onPress={onCancel}
          />
        </View>

        {statusMessage ? (
          <Text variant="caption" color="positive" style={styles.feedback}>
            {statusMessage}
          </Text>
        ) : null}

        {errorMessage ? (
          <Text variant="caption" color="negative" style={styles.feedback}>
            {errorMessage}
          </Text>
        ) : null}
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
  divider: {
    marginVertical: space.xl,
  },
  actions: {
    gap: space.md,
  },
  note: {
    marginTop: -space.xs,
  },
  confirmBox: {
    padding: space.md,
    backgroundColor: colors.surface1,
    borderRadius: radius.row,
    borderWidth: 1,
    borderColor: colors.negative,
    gap: space.sm,
  },
  confirmText: {
    lineHeight: 18,
  },
  confirmButtons: {
    gap: space.sm,
    marginTop: space.xs,
  },
  feedback: {
    marginTop: space.lg,
  },
});
