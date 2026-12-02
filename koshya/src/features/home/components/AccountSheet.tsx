import React, { useState, useEffect } from 'react';
import {
  View,
  Pressable,
  ScrollView,
  StyleSheet,
  Keyboard,
} from 'react-native';
import { colors, space, gutter, radius } from '../../../design/theme';
import { Sheet } from '../../../components/Sheet';
import { Text } from '../../../components/Text';
import { Button } from '../../../components/Button';
import { TextField } from '../../../components/TextField';
import { Money } from '../../../components/Money';
import { Divider } from '../../../components/Divider';
import { Account, AccountKind } from '../../../domain/types';
import { AccountBalance, isDebtAccountKind } from '../../../domain/accounting';
import { getTransactionsRepository } from '../../../db/databaseService';
import { parseAmountToMinor } from '../../../utils/amount';
import { notificationSuccess, selectionAsync } from '../../../utils/haptics';

const ACCOUNT_KINDS: { kind: AccountKind; label: string }[] = [
  { kind: 'cash', label: 'Cash' },
  { kind: 'bank', label: 'Bank' },
  { kind: 'wallet', label: 'Wallet' },
  { kind: 'credit_card', label: 'Credit card' },
  { kind: 'loan', label: 'Loan' },
];

export function formatAccountKindLabel(kind: AccountKind): string {
  switch (kind) {
    case 'cash':
      return 'Cash';
    case 'bank':
      return 'Bank';
    case 'wallet':
      return 'Wallet';
    case 'credit_card':
      return 'Credit card';
    case 'loan':
      return 'Loan';
    case 'brokerage':
      return 'Brokerage';
  }
}

export function AccountBalanceValue({
  balanceMinor,
  kind,
  currency = 'INR',
}: {
  balanceMinor: number;
  kind: AccountKind;
  currency?: 'INR' | 'USD';
}) {
  const isDebt = isDebtAccountKind(kind);

  if (isDebt && balanceMinor < 0) {
    return (
      <View style={balanceStyles.row}>
        <Money
          minor={Math.abs(balanceMinor)}
          currency={currency}
          tone="negative"
          size="body"
          hideZeroFraction
        />
        <Text variant="caption" color="negative" style={balanceStyles.owedLabel}>
          {' '}
          owed
        </Text>
      </View>
    );
  }

  if (isDebt && balanceMinor === 0) {
    return (
      <View style={balanceStyles.row}>
        <Money
          minor={0}
          currency={currency}
          tone="transfer"
          size="body"
          hideZeroFraction
        />
        <Text variant="caption" color="text2" style={balanceStyles.owedLabel}>
          {' '}
          owed
        </Text>
      </View>
    );
  }

  return (
    <Money
      minor={balanceMinor}
      currency={currency}
      tone={balanceMinor < 0 ? 'negative' : isDebt ? 'positive' : 'neutral'}
      signed={isDebt && balanceMinor > 0}
      size="body"
      hideZeroFraction
    />
  );
}

const balanceStyles = StyleSheet.create({
  row: {
    flexDirection: 'row',
    alignItems: 'baseline',
  },
  owedLabel: {
    marginLeft: 2,
  },
});

export interface AccountSheetProps {
  visible: boolean;
  onClose: () => void;
  account?: AccountBalance | null;
  onSuccess?: (message: string) => void;
}

export function AccountSheet({
  visible,
  onClose,
  account,
  onSuccess,
}: AccountSheetProps) {
  const isEdit = account != null;
  const [name, setName] = useState('');
  const [kind, setKind] = useState<AccountKind>('bank');
  const [openingInput, setOpeningInput] = useState('');
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (!visible) return;
    if (account) {
      setName(account.name);
      setKind(account.kind);
      setOpeningInput('');
    } else {
      setName('');
      setKind('bank');
      setOpeningInput('');
    }
    setError(null);
  }, [visible, account]);

  const handleSave = () => {
    Keyboard.dismiss();
    setError(null);
    const trimmed = name.trim();
    if (trimmed.length < 1 || trimmed.length > 60) {
      setError('Enter an account name between 1 and 60 characters.');
      return;
    }

    const repo = getTransactionsRepository();

    try {
      if (isEdit && account) {
        if (!repo.renameAccount) {
          setError('Account renaming is unavailable.');
          return;
        }
        repo.renameAccount(account.accountId, trimmed);
        notificationSuccess();
        onClose();
        onSuccess?.(`Renamed to ${trimmed}`);
        return;
      }

      if (!repo.createAccount) {
        setError('Creating accounts is unavailable.');
        return;
      }

      let openingMinor = 0;
      if (openingInput.trim().length > 0) {
        const parsed = parseAmountToMinor(openingInput.trim());
        openingMinor = isDebtAccountKind(kind) ? -Math.abs(parsed) : parsed;
      }

      const created = repo.createAccount({
        name: trimmed,
        kind,
        openingMinor,
      });
      notificationSuccess();
      onClose();
      onSuccess?.(`Added ${created.name}`);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Could not save account.');
    }
  };

  const handleArchiveToggle = () => {
    if (!account) return;
    Keyboard.dismiss();
    setError(null);
    const repo = getTransactionsRepository();

    try {
      if (account.archived) {
        repo.unarchiveAccount?.(account.accountId);
        notificationSuccess();
        onClose();
        onSuccess?.(`Restored ${account.name}`);
      } else {
        repo.archiveAccount?.(account.accountId);
        notificationSuccess();
        onClose();
        onSuccess?.(`Archived ${account.name} (entries kept)`);
      }
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Could not update account.');
    }
  };

  return (
    <Sheet
      visible={visible}
      onClose={onClose}
      disableStagger
      contentStyle={styles.content}
    >
      <View style={styles.headerRow}>
        <Text variant="heading" color="text1">
          {isEdit ? 'Manage account' : 'Add account'}
        </Text>
        {isEdit && account ? (
          <View style={styles.kindBadge}>
            <Text variant="caption" color="text2">
              {formatAccountKindLabel(account.kind)}
            </Text>
          </View>
        ) : null}
      </View>

      {isEdit && account ? (
        <View style={styles.balanceBanner}>
          <Text variant="caption" color="text2">
            Current balance
          </Text>
          <AccountBalanceValue
            balanceMinor={account.balanceMinor}
            kind={account.kind}
            currency={(account.currency === 'USD' ? 'USD' : 'INR')}
          />
        </View>
      ) : null}

      <TextField
        label="Account name"
        placeholder="e.g. HDFC Savings, Amazon Pay, Visa"
        value={name}
        onChangeText={(t) => {
          setName(t);
          if (error) setError(null);
        }}
        maxLength={60}
        autoCapitalize="words"
        returnKeyType="done"
        style={styles.field}
      />

      {!isEdit ? (
        <>
          <Text variant="caption" color="text2" style={styles.sectionLabel}>
            Account type
          </Text>
          <ScrollView
            horizontal
            showsHorizontalScrollIndicator={false}
            contentContainerStyle={styles.kindChips}
          >
            {ACCOUNT_KINDS.map((item) => {
              const selected = item.kind === kind;
              return (
                <Pressable
                  key={item.kind}
                  onPress={() => {
                    selectionAsync();
                    setKind(item.kind);
                    setError(null);
                  }}
                  style={[
                    styles.kindChip,
                    selected && styles.kindChipSelected,
                  ]}
                  accessibilityRole="button"
                  accessibilityState={{ selected }}
                >
                  <Text
                    variant="label"
                    color={selected ? 'text1' : 'text2'}
                  >
                    {item.label}
                  </Text>
                </Pressable>
              );
            })}
          </ScrollView>

          <TextField
            label={
              isDebtAccountKind(kind)
                ? 'Current amount owed (optional)'
                : 'Opening balance (optional)'
            }
            placeholder="0"
            value={openingInput}
            onChangeText={(t) => {
              const clean = t.replace(/[^0-9.]/g, '');
              setOpeningInput(clean);
              if (error) setError(null);
            }}
            keyboardType="decimal-pad"
            returnKeyType="done"
            style={styles.field}
          />
        </>
      ) : null}

      {error ? (
        <Text variant="caption" color="negative" style={styles.errorText}>
          {error}
        </Text>
      ) : null}

      <Button
        label={isEdit ? 'Save name' : 'Create account'}
        variant="primary"
        onPress={handleSave}
        style={styles.primaryBtn}
      />

      {isEdit && account ? (
        <>
          <Divider style={styles.divider} />
          <Button
            label={account.archived ? 'Restore account' : 'Archive account'}
            variant="ghost"
            labelColor={account.archived ? 'positive' : 'negative'}
            onPress={handleArchiveToggle}
          />
          <Text variant="caption" color="text3" style={styles.archiveHint}>
            {account.archived
              ? 'Restoring returns this account to pickers and active balances.'
              : 'Archiving hides this account from new entries while keeping all existing transactions.'}
          </Text>
        </>
      ) : null}
    </Sheet>
  );
}

const styles = StyleSheet.create({
  content: {
    paddingHorizontal: gutter,
    paddingBottom: space.xl,
  },
  headerRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    marginBottom: space.md,
  },
  kindBadge: {
    paddingHorizontal: space.sm,
    paddingVertical: space.xs,
    borderRadius: radius.pill,
    backgroundColor: colors.surface2,
  },
  balanceBanner: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingHorizontal: space.md,
    paddingVertical: space.sm,
    borderRadius: radius.row,
    backgroundColor: colors.surface2,
    marginBottom: space.md,
  },
  field: {
    marginBottom: space.sm,
  },
  sectionLabel: {
    marginBottom: space.xs,
  },
  kindChips: {
    flexDirection: 'row',
    gap: space.xs,
    paddingBottom: space.md,
  },
  kindChip: {
    paddingHorizontal: space.md,
    paddingVertical: space.sm,
    borderRadius: radius.pill,
    backgroundColor: colors.surface2,
  },
  kindChipSelected: {
    backgroundColor: colors.surface3,
    borderWidth: 1,
    borderColor: colors.text1,
  },
  errorText: {
    marginBottom: space.sm,
  },
  primaryBtn: {
    marginTop: space.xs,
  },
  divider: {
    marginVertical: space.md,
  },
  archiveHint: {
    textAlign: 'center',
    marginTop: space.xs,
  },
});
