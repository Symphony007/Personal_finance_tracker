import React, {
  createContext,
  useContext,
  useState,
  useCallback,
  useRef,
  useMemo,
  useEffect,
} from 'react';
import { View, StyleSheet, BackHandler } from 'react-native';
import { Transaction, Category, Account } from '../domain/types';
import { AccountBalance } from '../domain/accounting';
import { monthKeyOf, todayLocal } from '../utils/dates';
import { AddEditSheet } from '../features/spending/components/AddEditSheet';
import { EntrySheet } from '../features/spending/components/EntrySheet';
import { AccountSheet } from '../features/home/components/AccountSheet';
import { ProfileSheet } from '../components/ProfileSheet';
import { useProfileSheet } from '../components/ProfileSheetContext';
import { getTransactionsRepository } from '../db/databaseService';
import { formatMoney } from '../utils/money';
import { usePagerLock } from './PagerLockContext';
import { useToast } from './ToastContext';

export interface SpendingSheetContext {
  monthKey: string;
  categories: Category[];
  accounts: Account[];
  onSaved: (tx: Transaction, isNew: boolean, message: string) => void;
  onDelete: (tx: Transaction) => void;
}

export interface OverlayContextValue {
  show: (key: string, element: React.ReactNode) => void;
  hide: (key: string) => void;
  openAddSheet: () => void;
  openEditSheet: (tx: Transaction) => void;
  openEntrySheet: (tx: Transaction) => void;
  openAccountSheet: (account?: AccountBalance | null) => void;
  closeSheets: () => void;
  isAnySheetOpen: boolean;
  registerSpendingContext: (ctx: SpendingSheetContext) => () => void;
}

interface OverlayInternalContextValue extends OverlayContextValue {
  customOverlays: Record<string, React.ReactNode>;
  isAddEditOpen: boolean;
  editingTx: Transaction | null;
  isEntryOpen: boolean;
  selectedTx: Transaction | null;
  isAccountSheetOpen: boolean;
  editingAccount: AccountBalance | null;
  spendingContext: SpendingSheetContext | null;
  handleSavedInternal: (tx: Transaction, isNew: boolean, message: string) => void;
  handleDeleteInternal: (tx: Transaction) => void;
  handleMarkPostedInternal: (tx: Transaction) => void;
  handleRefundCreatedInternal: (refundTx: Transaction, originalTx: Transaction) => void;
  handleAccountSuccessInternal: (message: string) => void;
}

const OverlayContext = createContext<OverlayContextValue | null>(null);
const OverlayInternalContext = createContext<OverlayInternalContextValue | null>(null);

export function useOverlay(): OverlayContextValue {
  const ctx = useContext(OverlayContext);
  if (!ctx) {
    throw new Error('useOverlay must be used within an OverlayProvider');
  }
  return ctx;
}

export function OverlayProvider({ children }: { children: React.ReactNode }) {
  const [customOverlays, setCustomOverlays] = useState<Record<string, React.ReactNode>>({});
  const [isAddEditOpen, setIsAddEditOpen] = useState(false);
  const [editingTx, setEditingTx] = useState<Transaction | null>(null);
  const [isEntryOpen, setIsEntryOpen] = useState(false);
  const [selectedTx, setSelectedTx] = useState<Transaction | null>(null);
  const [isAccountSheetOpen, setIsAccountSheetOpen] = useState(false);
  const [editingAccount, setEditingAccount] = useState<AccountBalance | null>(null);

  const [spendingContext, setSpendingContext] = useState<SpendingSheetContext | null>(null);
  const spendingContextRef = useRef<SpendingSheetContext | null>(null);
  const { setSheetLocked } = usePagerLock();
  const { showToast } = useToast();

  const show = useCallback((key: string, element: React.ReactNode) => {
    setCustomOverlays((prev) => ({ ...prev, [key]: element }));
  }, []);

  const hide = useCallback((key: string) => {
    setCustomOverlays((prev) => {
      if (!(key in prev)) return prev;
      const next = { ...prev };
      delete next[key];
      return next;
    });
  }, []);

  const openAddSheet = useCallback(() => {
    setSelectedTx(null);
    setIsEntryOpen(false);
    setIsAccountSheetOpen(false);
    setEditingAccount(null);
    setEditingTx(null);
    setIsAddEditOpen(true);
  }, []);

  const openEditSheet = useCallback((tx: Transaction) => {
    setSelectedTx(null);
    setIsEntryOpen(false);
    setIsAccountSheetOpen(false);
    setEditingAccount(null);
    setEditingTx(tx);
    setIsAddEditOpen(true);
  }, []);

  const openEntrySheet = useCallback((tx: Transaction) => {
    setIsAddEditOpen(false);
    setEditingTx(null);
    setIsAccountSheetOpen(false);
    setEditingAccount(null);
    setSelectedTx(tx);
    setIsEntryOpen(true);
  }, []);

  const openAccountSheet = useCallback((account: AccountBalance | null = null) => {
    setIsAddEditOpen(false);
    setEditingTx(null);
    setIsEntryOpen(false);
    setSelectedTx(null);
    setEditingAccount(account);
    setIsAccountSheetOpen(true);
  }, []);

  const closeSheets = useCallback(() => {
    setIsAddEditOpen(false);
    setIsEntryOpen(false);
    setIsAccountSheetOpen(false);
  }, []);

  const registerSpendingContext = useCallback((ctx: SpendingSheetContext) => {
    spendingContextRef.current = ctx;
    setSpendingContext(ctx);
    return () => {
      if (spendingContextRef.current === ctx) {
        spendingContextRef.current = null;
        setSpendingContext(null);
      }
    };
  }, []);

  const isAnySheetOpen =
    isAddEditOpen ||
    isEntryOpen ||
    isAccountSheetOpen ||
    Object.keys(customOverlays).length > 0;

  // Lock pager swiping whenever any sheet or overlay is open
  useEffect(() => {
    setSheetLocked(isAnySheetOpen);
  }, [isAnySheetOpen, setSheetLocked]);

  // Android hardware back button handler safety net: if any sheet is open, close topmost
  useEffect(() => {
    if (!isAnySheetOpen) return;
    const backHandler = BackHandler.addEventListener('hardwareBackPress', () => {
      if (isAddEditOpen || isEntryOpen || isAccountSheetOpen) {
        closeSheets();
        return true;
      }
      const keys = Object.keys(customOverlays);
      if (keys.length > 0) {
        hide(keys[keys.length - 1]);
        return true;
      }
      return false;
    });
    return () => backHandler.remove();
  }, [isAnySheetOpen, isAddEditOpen, isEntryOpen, isAccountSheetOpen, customOverlays, closeSheets, hide]);

  const handleSavedInternal = useCallback(
    (tx: Transaction, isNew: boolean, message: string) => {
      closeSheets();
      if (spendingContextRef.current?.onSaved) {
        spendingContextRef.current.onSaved(tx, isNew, message);
      } else {
        showToast({ message });
      }
    },
    [closeSheets, showToast]
  );

  const handleDeleteInternal = useCallback(
    (tx: Transaction) => {
      closeSheets();
      if (spendingContextRef.current?.onDelete) {
        spendingContextRef.current.onDelete(tx);
      } else {
        const repo = getTransactionsRepository();
        const removed = repo.remove(tx.id);
        if (removed) {
          showToast({
            message: 'Entry deleted',
            actionLabel: 'Undo',
            onAction: () => {
              repo.restore(tx.id);
            },
          });
        }
      }
    },
    [closeSheets, showToast]
  );

  const handleMarkPostedInternal = useCallback(
    (tx: Transaction) => {
      closeSheets();
      try {
        const repo = getTransactionsRepository();
        const updated = repo.markPosted
          ? repo.markPosted(tx.id)
          : repo.update(tx.id, { status: 'posted' });
        if (updated) {
          showToast({ message: 'Marked as posted' });
        }
      } catch (err) {
        showToast({
          message: err instanceof Error ? err.message : 'Could not update status.',
        });
      }
    },
    [closeSheets, showToast]
  );

  const handleRefundCreatedInternal = useCallback(
    (refundTx: Transaction) => {
      closeSheets();
      const amountText = formatMoney(refundTx.amountMinor, refundTx.currency, false);
      if (spendingContextRef.current?.onSaved) {
        spendingContextRef.current.onSaved(
          refundTx,
          true,
          `Refunded ${amountText}`
        );
      } else {
        showToast({
          message: `Refunded ${amountText}`,
          actionLabel: 'Undo',
          onAction: () => {
            getTransactionsRepository().remove(refundTx.id);
          },
        });
      }
    },
    [closeSheets, showToast]
  );

  const handleAccountSuccessInternal = useCallback(
    (message: string) => {
      closeSheets();
      showToast({ message });
    },
    [closeSheets, showToast]
  );

  const publicValue = useMemo<OverlayContextValue>(
    () => ({
      show,
      hide,
      openAddSheet,
      openEditSheet,
      openEntrySheet,
      openAccountSheet,
      closeSheets,
      isAnySheetOpen,
      registerSpendingContext,
    }),
    [
      show,
      hide,
      openAddSheet,
      openEditSheet,
      openEntrySheet,
      openAccountSheet,
      closeSheets,
      isAnySheetOpen,
      registerSpendingContext,
    ]
  );

  const internalValue = useMemo<OverlayInternalContextValue>(
    () => ({
      ...publicValue,
      customOverlays,
      isAddEditOpen,
      editingTx,
      isEntryOpen,
      selectedTx,
      isAccountSheetOpen,
      editingAccount,
      spendingContext,
      handleSavedInternal,
      handleDeleteInternal,
      handleMarkPostedInternal,
      handleRefundCreatedInternal,
      handleAccountSuccessInternal,
    }),
    [
      publicValue,
      customOverlays,
      isAddEditOpen,
      editingTx,
      isEntryOpen,
      selectedTx,
      isAccountSheetOpen,
      editingAccount,
      spendingContext,
      handleSavedInternal,
      handleDeleteInternal,
      handleMarkPostedInternal,
      handleRefundCreatedInternal,
      handleAccountSuccessInternal,
    ]
  );

  return (
    <OverlayContext.Provider value={publicValue}>
      <OverlayInternalContext.Provider value={internalValue}>
        {children}
      </OverlayInternalContext.Provider>
    </OverlayContext.Provider>
  );
}

/**
 * OverlayHost must be rendered LAST in the tabs layout (after the pager,
 * the TabBar, and the AddButton).
 * This guarantees all sheet backdrops and panels are painted above both
 * the TabBar and the AddButton.
 */
export function OverlayHost() {
  const ctx = useContext(OverlayInternalContext);
  const profileCtx = useProfileSheet();
  if (!ctx) return null;

  const {
    customOverlays,
    isAddEditOpen,
    editingTx,
    isEntryOpen,
    selectedTx,
    isAccountSheetOpen,
    editingAccount,
    spendingContext,
    closeSheets,
    openEditSheet,
    handleSavedInternal,
    handleDeleteInternal,
    handleMarkPostedInternal,
    handleRefundCreatedInternal,
    handleAccountSuccessInternal,
  } = ctx;

  const repo = getTransactionsRepository();
  const currentMonthKey = monthKeyOf(todayLocal());

  return (
    <View style={[StyleSheet.absoluteFill, styles.host]} pointerEvents="box-none">
      {/* Custom overlays registered via show(key, element) */}
      {Object.entries(customOverlays).map(([key, element]) => (
        <React.Fragment key={key}>{element}</React.Fragment>
      ))}

      {/* Add / Edit Sheet */}
      <AddEditSheet
        visible={isAddEditOpen}
        initialTransaction={editingTx}
        currentMonthKey={spendingContext?.monthKey ?? currentMonthKey}
        onClose={closeSheets}
        onSaved={handleSavedInternal}
      />

      {/* Read-only Entry Detail Sheet with Edit, Delete, Mark Posted, and Refund actions */}
      <EntrySheet
        visible={isEntryOpen}
        transaction={selectedTx}
        categories={spendingContext?.categories ?? repo.categories()}
        accounts={spendingContext?.accounts ?? repo.accounts({ includeArchived: true })}
        refundedByExpenseId={repo.refundedTotalsByExpense?.() ?? {}}
        onClose={closeSheets}
        onEdit={openEditSheet}
        onDelete={handleDeleteInternal}
        onMarkPosted={handleMarkPostedInternal}
        onRefundCreated={handleRefundCreatedInternal}
      />

      {/* Account Create / Rename / Archive Sheet */}
      <AccountSheet
        visible={isAccountSheetOpen}
        account={editingAccount}
        onClose={closeSheets}
        onSuccess={handleAccountSuccessInternal}
      />

      {/* Profile Sheet */}
      {profileCtx && (
        <ProfileSheet
          visible={profileCtx.isProfileOpen}
          onClose={profileCtx.closeProfile}
        />
      )}
    </View>
  );
}

const styles = StyleSheet.create({
  host: {
    ...StyleSheet.absoluteFill,
    zIndex: 100,
    elevation: 100,
  },
});
