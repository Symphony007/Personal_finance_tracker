/// <reference types="jest" />
import { createNodeSqliteDatabase } from '../src/db/nodeSqliteDriver';
import { bootstrapDatabase } from '../src/db/bootstrap';
import { ChangeNotifier } from '../src/db/changeNotifier';
import { findAccountByKind } from '../src/db/seed';
import { SqliteTransactionsRepository } from '../src/repositories/sqliteTransactionsRepository';
import { ValidationError } from '../src/db/types';
import {
  computeAllAccountBalances,
  computeMonthlySummary,
  computeRefundedByExpenseId,
  computeUpcomingTransactions,
  isDebtAccountKind,
} from '../src/domain/accounting';
import {
  categoryBreakdown,
  groupByDay,
  receivedTotal,
  spentTotal,
} from '../src/domain/spending';

describe('Stage 10b accounting flows, accounts, refunds, pending, reports, and edge cases', () => {
  test('accounts support all 5 kinds, credit-card/loan owed balances, rename, and archive preserves entries', () => {
    const db = createNodeSqliteDatabase(':memory:');
    const notifier = new ChangeNotifier();
    bootstrapDatabase(db, { appVersion: '1.0.0', notifier });
    const repo = new SqliteTransactionsRepository(db, notifier);

    const cash = findAccountByKind(db, 'cash')!;
    const bank = repo.createAccount({
      name: 'HDFC Bank',
      kind: 'bank',
      openingMinor: 500000, // ₹5,000
    });
    const wallet = repo.createAccount({
      name: 'Amazon Pay',
      kind: 'wallet',
      openingMinor: 100000, // ₹1,000
    });
    const card = repo.createAccount({
      name: 'Millennia Card',
      kind: 'credit_card',
      openingMinor: 0,
    });
    const loan = repo.createAccount({
      name: 'Bike Loan',
      kind: 'loan',
      openingMinor: -2000000, // ₹20,000 owed
    });

    expect(isDebtAccountKind(card.kind)).toBe(true);
    expect(isDebtAccountKind(loan.kind)).toBe(true);
    expect(isDebtAccountKind(cash.kind)).toBe(false);
    expect(isDebtAccountKind(bank.kind)).toBe(false);
    expect(isDebtAccountKind(wallet.kind)).toBe(false);

    const foodCat = repo
      .categories()
      .find((c) => c.name === 'Food and Dining')!;

    // Spend ₹1,200 on credit card and ₹300 from wallet
    repo.create({
      type: 'expense',
      amountMinor: 120000,
      currency: 'INR',
      occurredOn: '2026-12-01',
      accountId: card.id,
      categoryId: foodCat.id,
      note: 'Dinner on card',
      method: 'upi',
    });
    repo.create({
      type: 'expense',
      amountMinor: 30000,
      currency: 'INR',
      occurredOn: '2026-12-02',
      accountId: wallet.id,
      categoryId: foodCat.id,
      note: 'Coffee from wallet',
      method: 'upi',
    });

    // Credit card payment = transfer from Bank -> Card (₹700)
    repo.create({
      type: 'transfer',
      amountMinor: 70000,
      currency: 'INR',
      occurredOn: '2026-12-03',
      accountId: bank.id,
      toAccountId: card.id,
      categoryId: null,
      note: 'Card bill payment',
      method: 'upi',
    });

    // Check balances & debt signs
    const balancesBefore = computeAllAccountBalances(
      repo.rawAccounts(),
      repo.rawTransactions()
    );
    const byId = Object.fromEntries(
      balancesBefore.map((b) => [b.accountId, b])
    );
    expect(byId[bank.id].balanceMinor).toBe(430000); // 5000 - 700
    expect(byId[card.id].balanceMinor).toBe(-50000); // -1200 + 700 -> ₹500 owed
    expect(byId[loan.id].balanceMinor).toBe(-2000000); // ₹20,000 owed
    expect(byId[wallet.id].balanceMinor).toBe(70000);

    // Reports: card payment transfer never counts as spending or income
    const summary = computeMonthlySummary(
      repo.rawTransactions(),
      repo.rawCategories(),
      '2026-12'
    );
    expect(summary.spendingMinor).toBe(150000); // 1200 + 300 only
    expect(summary.incomeMinor).toBe(0);

    // Rename wallet
    const renamed = repo.renameAccount(wallet.id, 'Paytm Wallet');
    expect(renamed?.name).toBe('Paytm Wallet');

    // Archive wallet that has existing entries -> entries MUST remain!
    const archived = repo.archiveAccount(wallet.id);
    expect(archived?.archived).toBe(true);
    expect(repo.accounts().some((a) => a.id === wallet.id)).toBe(false);
    expect(
      repo.accounts({ includeArchived: true }).some((a) => a.id === wallet.id)
    ).toBe(true);
    const decEntries = repo.listByMonth('2026-12');
    expect(decEntries.some((tx) => tx.note === 'Coffee from wallet')).toBe(true);
    expect(spentTotal(decEntries)).toBe(150000);

    // Guard: cannot archive every active account
    repo.archiveAccount(bank.id);
    repo.archiveAccount(card.id);
    repo.archiveAccount(loan.id);
    expect(() => repo.archiveAccount(cash.id)).toThrow(ValidationError);

    db.closeSync();
  });

  test('refund defaults/cap validation, cross-month category reduction, and refunded expense tracking', () => {
    const db = createNodeSqliteDatabase(':memory:');
    const notifier = new ChangeNotifier();
    bootstrapDatabase(db, { appVersion: '1.0.0', notifier });
    const repo = new SqliteTransactionsRepository(db, notifier);

    const bank = repo.createAccount({
      name: 'Bank',
      kind: 'bank',
      openingMinor: 200000,
    });
    const shoppingCat = repo.categories().find((c) => c.name === 'Shopping')!;

    // Expense ₹1,000 in Nov
    const orig = repo.create({
      type: 'expense',
      amountMinor: 100000,
      currency: 'INR',
      occurredOn: '2026-11-28',
      accountId: bank.id,
      categoryId: shoppingCat.id,
      note: 'Jacket order',
      method: 'upi',
    });

    // Attempting to refund ₹1,200 (> original ₹1,000) throws ValidationError
    expect(() =>
      repo.create({
        type: 'refund',
        amountMinor: 120000,
        currency: 'INR',
        occurredOn: '2026-12-01',
        accountId: bank.id,
        categoryId: shoppingCat.id,
        refundOfId: orig.id,
        note: 'Over refund',
        method: 'upi',
      })
    ).toThrow(ValidationError);

    // Partial refund ₹400 in Dec succeeds
    const r1 = repo.create({
      type: 'refund',
      amountMinor: 40000,
      currency: 'INR',
      occurredOn: '2026-12-01',
      accountId: bank.id,
      categoryId: shoppingCat.id,
      refundOfId: orig.id,
      note: 'Partial return',
      method: 'upi',
    });

    // Second refund exceeding remaining ₹600 fails cleanly
    expect(() =>
      repo.create({
        type: 'refund',
        amountMinor: 70000,
        currency: 'INR',
        occurredOn: '2026-12-02',
        accountId: bank.id,
        categoryId: shoppingCat.id,
        refundOfId: orig.id,
        note: 'Exceeds remaining',
        method: 'upi',
      })
    ).toThrow(ValidationError);

    // Editing refund r1 above original fails cleanly too
    expect(() => repo.update(r1.id, { amountMinor: 100001 })).toThrow(
      ValidationError
    );

    // Another ₹500 expense on Shopping in Dec -> net Dec Shopping spending = 500 - 400 = 100
    repo.create({
      type: 'expense',
      amountMinor: 50000,
      currency: 'INR',
      occurredOn: '2026-12-05',
      accountId: bank.id,
      categoryId: shoppingCat.id,
      note: 'Shoes',
      method: 'upi',
    });

    const decSummary = computeMonthlySummary(
      repo.rawTransactions(),
      repo.rawCategories(),
      '2026-12'
    );
    expect(decSummary.spendingMinor).toBe(10000);
    expect(decSummary.byCategory).toEqual([
      {
        categoryId: shoppingCat.id,
        categoryName: 'Shopping',
        totalMinor: 10000,
      },
    ]);

    const decBreakdown = categoryBreakdown(
      repo.listByMonth('2026-12'),
      repo.categories()
    );
    expect(decBreakdown[0].totalMinor).toBe(10000);

    // Original expense tracks cumulative refunded amount across months
    expect(repo.refundedTotalsByExpense()[orig.id]).toBe(40000);
    expect(computeRefundedByExpenseId(repo.rawTransactions())[orig.id]).toBe(
      40000
    );

    db.closeSync();
  });

  test('pending entries stay in Upcoming excluded from balances and reports until Marked as posted', () => {
    const db = createNodeSqliteDatabase(':memory:');
    const notifier = new ChangeNotifier();
    bootstrapDatabase(db, { appVersion: '1.0.0', notifier });
    const repo = new SqliteTransactionsRepository(db, notifier);

    const cash = findAccountByKind(db, 'cash')!;
    const bank = repo.createAccount({
      name: 'Bank',
      kind: 'bank',
      openingMinor: 100000,
    });
    const rentCat = repo.categories().find((c) => c.name === 'Rent')!;

    const pendingExp = repo.create({
      type: 'expense',
      status: 'pending',
      amountMinor: 50000,
      currency: 'INR',
      occurredOn: '2026-12-20',
      accountId: bank.id,
      categoryId: rentCat.id,
      note: 'Electricity bill',
      method: 'upi',
    });
    const pendingXfer = repo.create({
      type: 'transfer',
      status: 'pending',
      amountMinor: 20000,
      currency: 'INR',
      occurredOn: '2026-12-21',
      accountId: bank.id,
      toAccountId: cash.id,
      categoryId: null,
      note: 'Planned ATM',
      method: 'upi',
    });

    // Upcoming list includes both; balances & totals exclude both
    expect(
      computeUpcomingTransactions(repo.rawTransactions()).map((t) => t.id)
    ).toEqual([pendingExp.id, pendingXfer.id]);

    let balances = computeAllAccountBalances(
      repo.rawAccounts(),
      repo.rawTransactions()
    );
    expect(balances.find((b) => b.accountId === bank.id)?.balanceMinor).toBe(
      100000
    );
    expect(balances.find((b) => b.accountId === cash.id)?.balanceMinor).toBe(0);
    expect(spentTotal(repo.listByMonth('2026-12'))).toBe(0);
    expect(receivedTotal(repo.listByMonth('2026-12'))).toBe(0);
    expect(
      groupByDay(repo.listByMonth('2026-12')).every((g) => g.spentMinor === 0)
    ).toBe(true);

    // Mark expense as posted -> immediately updates bank balance and monthly spent
    repo.markPosted(pendingExp.id);
    expect(
      computeUpcomingTransactions(repo.rawTransactions()).map((t) => t.id)
    ).toEqual([pendingXfer.id]);
    balances = computeAllAccountBalances(
      repo.rawAccounts(),
      repo.rawTransactions()
    );
    expect(balances.find((b) => b.accountId === bank.id)?.balanceMinor).toBe(
      50000
    );
    expect(spentTotal(repo.listByMonth('2026-12'))).toBe(50000);

    // Mark transfer as posted -> updates both accounts, still 0 spent
    repo.markPosted(pendingXfer.id);
    balances = computeAllAccountBalances(
      repo.rawAccounts(),
      repo.rawTransactions()
    );
    expect(balances.find((b) => b.accountId === bank.id)?.balanceMinor).toBe(
      30000
    );
    expect(balances.find((b) => b.accountId === cash.id)?.balanceMinor).toBe(
      20000
    );
    expect(spentTotal(repo.listByMonth('2026-12'))).toBe(50000);

    db.closeSync();
  });

  test('transfer delete updates both accounts and editing transfer accounts re-validates cleanly', () => {
    const db = createNodeSqliteDatabase(':memory:');
    const notifier = new ChangeNotifier();
    bootstrapDatabase(db, { appVersion: '1.0.0', notifier });
    const repo = new SqliteTransactionsRepository(db, notifier);

    const cash = findAccountByKind(db, 'cash')!;
    const bank = repo.createAccount({
      name: 'Bank',
      kind: 'bank',
      openingMinor: 100000,
    });
    const card = repo.createAccount({
      name: 'Card',
      kind: 'credit_card',
      openingMinor: -40000,
    });

    // Reject same From and To on create
    expect(() =>
      repo.create({
        type: 'transfer',
        amountMinor: 10000,
        currency: 'INR',
        occurredOn: '2026-12-01',
        accountId: bank.id,
        toAccountId: bank.id,
        categoryId: null,
        note: 'Invalid self transfer',
        method: 'upi',
      })
    ).toThrow(ValidationError);

    // Create valid transfer Bank -> Cash ₹300
    const xfer = repo.create({
      type: 'transfer',
      amountMinor: 30000,
      currency: 'INR',
      occurredOn: '2026-12-02',
      accountId: bank.id,
      toAccountId: cash.id,
      categoryId: null,
      note: 'ATM withdrawal',
      method: 'upi',
    });

    // Editing transfer to set From === To re-validates and throws ValidationError
    expect(() => repo.update(xfer.id, { toAccountId: bank.id })).toThrow(
      ValidationError
    );

    // Editing transfer to unknown account throws ValidationError
    expect(() =>
      repo.update(xfer.id, { toAccountId: 'missing-account-id' })
    ).toThrow(ValidationError);

    // Editing transfer to redirect To -> Card instead of Cash updates both correctly
    repo.update(xfer.id, { toAccountId: card.id });
    let balances = computeAllAccountBalances(
      repo.rawAccounts(),
      repo.rawTransactions()
    );
    expect(balances.find((b) => b.accountId === bank.id)?.balanceMinor).toBe(
      70000
    );
    expect(balances.find((b) => b.accountId === cash.id)?.balanceMinor).toBe(0);
    expect(balances.find((b) => b.accountId === card.id)?.balanceMinor).toBe(
      -10000
    );

    // Deleting the transfer reverses both Bank and Card balances
    repo.remove(xfer.id);
    balances = computeAllAccountBalances(
      repo.rawAccounts(),
      repo.rawTransactions()
    );
    expect(balances.find((b) => b.accountId === bank.id)?.balanceMinor).toBe(
      100000
    );
    expect(balances.find((b) => b.accountId === card.id)?.balanceMinor).toBe(
      -40000
    );

    // Undoing (restoring) brings both balances back cleanly
    repo.restore(xfer.id);
    balances = computeAllAccountBalances(
      repo.rawAccounts(),
      repo.rawTransactions()
    );
    expect(balances.find((b) => b.accountId === bank.id)?.balanceMinor).toBe(
      70000
    );
    expect(balances.find((b) => b.accountId === card.id)?.balanceMinor).toBe(
      -10000
    );

    db.closeSync();
  });
});
