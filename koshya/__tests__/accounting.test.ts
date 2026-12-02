/// <reference types="jest" />
import { createNodeSqliteDatabase } from '../src/db/nodeSqliteDriver';
import { bootstrapDatabase } from '../src/db/bootstrap';
import { ChangeNotifier } from '../src/db/changeNotifier';
import { findAccountByKind } from '../src/db/seed';
import { AccountRow, CategoryRow, TransactionRow, ValidationError } from '../src/db/types';
import {
  addExpense,
  addIncome,
  addRefund,
  addTransfer,
  createAccount,
  deleteTransaction,
  editTransaction,
  restoreTransaction,
} from '../src/domain/useCases';
import {
  computeAccountBalance,
  computeAllAccountBalances,
  computeMonthIncome,
  computeMonthSpending,
  computeMonthSpendingByCategory,
  computeNetCashFlow,
  computeUpcomingTransactions,
  isValidIsoDate,
} from '../src/domain/accounting';
import {
  decimalMajorToMinor,
  distributeMinorByPercentages,
  divDecimalStrings,
  mulDecimalStrings,
} from '../src/utils/decimal';

describe('Accounting engine, invariants, credit-card/loan rules, and decimal math', () => {
  test('enforces strict calendar date validation and Decimal exact arithmetic', () => {
    expect(isValidIsoDate('2026-02-28')).toBe(true);
    expect(isValidIsoDate('2028-02-29')).toBe(true);
    expect(isValidIsoDate('2026-02-29')).toBe(false);
    expect(isValidIsoDate('2026-02-30')).toBe(false);
    expect(isValidIsoDate('2026-13-01')).toBe(false);
    expect(isValidIsoDate('2026-1-1')).toBe(false);

    // Exact decimal math (no 0.1 + 0.2 JS float bugs)
    expect(mulDecimalStrings('10.125', '100.25')).toBe('1015.03125');
    expect(divDecimalStrings('100', '3', 6)).toBe('33.333333');
    expect(decimalMajorToMinor('124560.50')).toBe(12456050);
    expect(distributeMinorByPercentages(100, [1, 1, 1])).toEqual([34, 33, 33]);
  });

  test('account balance, transfers, refunds, pending, deleted, and credit card invariants against real SQLite', () => {
    const db = createNodeSqliteDatabase(':memory:');
    const notifier = new ChangeNotifier();
    bootstrapDatabase(db, { appVersion: '1.0.0', notifier });

    const bank = createAccount(
      db,
      { id: 'acc-bank', name: 'Bank', kind: 'bank', openingMinor: 100000 }, // ₹1,000
      notifier
    );
    const cash = findAccountByKind(db, 'cash')!;
    expect(cash).toBeTruthy();
    const uuidRegex = /^[0-9a-f]{8}-[0-9a-f]{4}-7[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
    expect(cash.id).toMatch(uuidRegex);

    const catIdByName = (name: string): string => {
      const row = db.getFirstSync<CategoryRow>('SELECT * FROM categories WHERE name = ?', [name]);
      if (!row) throw new Error(`Missing category ${name}`);
      expect(row.id).toMatch(uuidRegex);
      return row.id;
    };
    const catIncomeId = catIdByName('Income');
    const catFoodId = catIdByName('Food and Dining');
    const catShoppingId = catIdByName('Shopping');
    const catCafesId = catIdByName('Cafes');

    const card = createAccount(
      db,
      { id: 'acc-card', name: 'Credit Card', kind: 'credit_card', openingMinor: 0 },
      notifier
    );

    // Month 1 (2026-11): income ₹5,000 into bank; expense ₹1,200 on food (card); transfer ₹300 bank->cash; transfer ₹700 bank->card payment
    addIncome(
      db,
      { accountId: bank.id, amountMinor: 500000, occurredOn: '2026-11-02', categoryId: catIncomeId },
      notifier
    );
    const foodExpense = addExpense(
      db,
      { accountId: card.id, amountMinor: 120000, occurredOn: '2026-11-05', categoryId: catFoodId },
      notifier
    );
    addTransfer(
      db,
      { accountId: bank.id, toAccountId: cash.id, amountMinor: 30000, occurredOn: '2026-11-06' },
      notifier
    );
    // Paying credit card is a transfer!
    addTransfer(
      db,
      { accountId: bank.id, toAccountId: card.id, amountMinor: 70000, occurredOn: '2026-11-10' },
      notifier
    );

    // Month 2 (2026-12): refund ₹400 of foodExpense from Nov -> reduces Food spending in Dec!
    addRefund(
      db,
      { accountId: card.id, refundOfId: foodExpense.id, amountMinor: 40000, occurredOn: '2026-12-01' },
      notifier
    );

    // Pending expense ₹900 in Dec -> must be excluded from balances & spending, shown in upcoming
    const pendingTx = addExpense(
      db,
      {
        accountId: bank.id,
        amountMinor: 90000,
        occurredOn: '2026-12-15',
        categoryId: catShoppingId,
        status: 'pending',
        note: 'Upcoming insurance',
      },
      notifier
    );

    // Soft-deleted expense ₹500 in Dec -> must be excluded everywhere
    const deletedTx = addExpense(
      db,
      { accountId: bank.id, amountMinor: 50000, occurredOn: '2026-12-03', categoryId: catCafesId },
      notifier
    );
    deleteTransaction(db, deletedTx.id, notifier);

    const accounts = db.getAllSync<AccountRow>('SELECT * FROM accounts');
    const categories = db.getAllSync<any>('SELECT * FROM categories');
    const allTxs = db.getAllSync<TransactionRow>('SELECT * FROM transactions');

    // Balances check:
    // Bank: 100000 + 500000 - 30000 - 70000 = 500000 (pending 90000 and deleted 50000 excluded)
    // Cash: 0 + 30000 = 30000
    // Card: 0 - 120000 + 70000 + 40000 = -10000 (negative credit-card balance!)
    const balances = computeAllAccountBalances(accounts, allTxs);
    const byId = Object.fromEntries(balances.map((b) => [b.accountId, b.balanceMinor]));
    expect(byId['acc-bank']).toBe(500000);
    expect(byId[cash.id]).toBe(30000);
    expect(byId['acc-card']).toBe(-10000);

    // Invariant: sum(balances) === sum(openings) + postedIncome + postedRefunds - postedExpenses
    const totalBalances = balances.reduce((s, b) => s + b.balanceMinor, 0);
    const totalOpenings = accounts.reduce((s, a) => s + a.opening_minor, 0);
    const livePosted = allTxs.filter((t) => t.deleted_at === null && t.status === 'posted');
    const postedIncome = livePosted.filter((t) => t.kind === 'income').reduce((s, t) => s + t.amount_minor, 0);
    const postedRefunds = livePosted.filter((t) => t.kind === 'refund').reduce((s, t) => s + t.amount_minor, 0);
    const postedExpenses = livePosted.filter((t) => t.kind === 'expense').reduce((s, t) => s + t.amount_minor, 0);
    expect(totalBalances).toBe(totalOpenings + postedIncome + postedRefunds - postedExpenses);

    // Month 2026-11 totals (transfers excluded from spending & income)
    expect(computeMonthSpending(allTxs, '2026-11')).toBe(120000);
    expect(computeMonthIncome(allTxs, '2026-11')).toBe(500000);
    expect(computeNetCashFlow(allTxs, '2026-11')).toBe(380000);

    // Month 2026-12: refund reduces Food spending in Dec even though original expense was in Nov!
    const decByCat = computeMonthSpendingByCategory(allTxs, categories, '2026-12');
    expect(decByCat).toEqual([
      { categoryId: catFoodId, categoryName: 'Food and Dining', totalMinor: -40000 },
    ]);
    expect(computeMonthSpending(allTxs, '2026-12')).toBe(-40000);

    // Pending appears in upcoming
    const upcoming = computeUpcomingTransactions(allTxs);
    expect(upcoming.map((u) => u.id)).toEqual([pendingTx.id]);

    // Edit & restore lifecycle
    editTransaction(db, foodExpense.id, { amountMinor: 100000 }, notifier);
    expect(computeAccountBalance(card, db.getAllSync('SELECT * FROM transactions'))).toBe(10000);

    restoreTransaction(db, deletedTx.id, notifier);
    expect(computeMonthSpending(db.getAllSync('SELECT * FROM transactions'), '2026-12')).toBe(10000);

    // App validation rejects bad dates cleanly
    expect(() =>
      addExpense(db, {
        accountId: bank.id,
        amountMinor: 100,
        occurredOn: '2026-02-30',
      })
    ).toThrow(ValidationError);

    db.closeSync();
  });
});
