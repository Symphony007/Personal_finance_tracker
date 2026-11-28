import React, { useState } from 'react';
import { View, StyleSheet } from 'react-native';
import { useRouter } from 'expo-router';
import {
  colors,
  space,
  radius,
  type,
  componentSizes,
} from '../../src/design/theme';
import { Screen } from '../../src/components/Screen';
import { Text } from '../../src/components/Text';
import { Button } from '../../src/components/Button';
import { BackButton } from '../../src/components/BackButton';
import { AddButton } from '../../src/components/AddButton';
import { Segmented } from '../../src/components/Segmented';
import { Row } from '../../src/components/Row';
import { Money } from '../../src/components/Money';
import { Divider } from '../../src/components/Divider';
import { Sheet } from '../../src/components/Sheet';
import { Keypad } from '../../src/components/Keypad';
import { TextField } from '../../src/components/TextField';
import { AmountField } from '../../src/components/AmountField';
import { AmountSheet } from '../../src/components/AmountSheet';
import { appendKey, parseAmountToMinor, formatAmountInput } from '../../src/utils/amount';
import {
  spentTotal,
  dailyTotals,
  weeklyBuckets,
  percentages,
} from '../../src/domain/spending';
import {
  daysInMonth,
  addMonths,
} from '../../src/utils/dates';
import { categorise } from '../../src/ai/localCategoriser';
import { mockTransactionsRepository } from '../../src/repositories/mockTransactionsRepository';
import { Transaction } from '../../src/domain/types';

export default function ComponentsGallery() {
  const router = useRouter();

  const [segmented2, setSegmented2] = useState('Daily');
  const [segmented3, setSegmented3] = useState('6M');
  const [sheetVisible, setSheetVisible] = useState(false);
  const [amountStr, setAmountStr] = useState('0');
  const [demoAmountMinor, setDemoAmountMinor] = useState(2450000);
  const [amountSheetVisible, setAmountSheetVisible] = useState(false);
  const [demoText, setDemoText] = useState('');
  const [demoPassword, setDemoPassword] = useState('');

  const handleKey = (key: string) => {
    if (key === 'delete') {
      setAmountStr((prev) => (prev.length > 1 ? prev.slice(0, -1) : '0'));
      return;
    }
    if (key === '.') {
      setAmountStr((prev) => (prev.includes('.') ? prev : prev + '.'));
      return;
    }
    // Digit 0-9
    setAmountStr((prev) => {
      if (prev.includes('.')) {
        const parts = prev.split('.');
        if (parts[1] && parts[1].length >= 2) {
          return prev; // Ignore more than 2 decimal places
        }
        return prev + key;
      }
      if (prev === '0') {
        return key; // Replace initial zero
      }
      return prev + key;
    });
  };

  const formatTypingDisplay = (str: string) => {
    const parts = str.split('.');
    const whole = parts[0] || '0';
    const last3 = whole.slice(-3);
    const rest = whole.slice(0, -3);
    const formattedWhole = rest
      ? rest.replace(/\B(?=(\d{2})+(?!\d))/g, ',') + ',' + last3
      : last3;
    if (parts.length > 1) {
      return {
        whole: formattedWhole,
        fraction: parts[1],
        hasDot: true,
      };
    }
    return {
      whole: formattedWhole,
      fraction: '',
      hasDot: false,
    };
  };

  const displayParts = formatTypingDisplay(amountStr);

  return (
    <Screen scroll>
      <View style={styles.topNav}>
        <BackButton />
      </View>

      <View style={styles.header}>
        <Text variant="title">Components</Text>
        <Text variant="body" color="text2" style={styles.subtitle}>
          Buttons, pill, segmented controls, rows, money, sheet & keypad
        </Text>
      </View>

      {/* 1. BUTTONS & PILL */}
      <View style={styles.section}>
        <Text variant="heading" color="text1" style={styles.sectionTitle}>
          Buttons & Pill
        </Text>
        <View style={styles.buttonStack}>
          <Button label="Primary Button" variant="primary" />
          <Button label="Secondary Button" variant="secondary" />
          <Button label="Ghost Button" variant="ghost" />
          <Button label="Disabled Button" variant="primary" disabled />
        </View>

        <Text variant="label" color="text2" style={styles.subHeading}>
          Add Button (Circular 56px Brass Action)
        </Text>
        <View style={styles.pillContainer}>
          <AddButton onPress={() => setSheetVisible(true)} />
        </View>
      </View>

      <Divider style={styles.divider} />

      {/* 2. SEGMENTED CONTROL */}
      <View style={styles.section}>
        <Text variant="heading" color="text1" style={styles.sectionTitle}>
          Segmented Controls
        </Text>
        <Text variant="caption" color="text2" style={styles.sectionSubtitle}>
          Spring sliding indicator, zero flicker on mount
        </Text>
        <Segmented
          options={['Daily', 'Weekly']}
          value={segmented2}
          onChange={setSegmented2}
          style={styles.segmented}
        />
        <Segmented
          options={['1M', '6M', '1Y']}
          value={segmented3}
          onChange={setSegmented3}
          style={styles.segmented}
        />
      </View>

      <Divider style={styles.divider} />

      {/* 3. ROWS */}
      <View style={styles.section}>
        <Text variant="heading" color="text1" style={styles.sectionTitle}>
          Row Component
        </Text>
        <Text variant="caption" color="text2" style={styles.sectionSubtitle}>
          Hairline divider, optional category dot, positive/negative/neutral tones
        </Text>

        <Row
          title="Salary Credit"
          subtitle="HDFC Bank • Income"
          amountMinor={15000000}
          tone="positive"
          leadingDotColor={colors.category[1]}
        />
        <Row
          title="Swiggy Food Order"
          subtitle="Food & Dining • UPI"
          amountMinor={48500}
          tone="neutral"
          leadingDotColor={colors.category[0]}
        />
        <Row
          title="Quarterly Health Insurance Premium Payment to HDFC ERGO General Insurance"
          subtitle="Insurance • Net Banking"
          amountMinor={1245000}
          tone="neutral"
          leadingDotColor={colors.category[3]}
        />
        <Row
          title="ATM Cash Withdrawal"
          amountMinor={500000}
          tone="neutral"
        />
        <Row
          title="Account Maintenance Charge"
          subtitle="Banking • Annual Fee"
          amountMinor={45000}
          tone="neutral"
          leadingDotColor={colors.category[2]}
        />
      </View>

      <Divider style={styles.divider} />

      {/* 4. MONEY COMPONENT */}
      <View style={styles.section}>
        <Text variant="heading" color="text1" style={styles.sectionTitle}>
          Money Component
        </Text>
        <Text variant="caption" color="text2" style={styles.sectionSubtitle}>
          Symbol & fraction rendered in text2 and lighter weight; whole digits focused
        </Text>

        <View style={styles.moneyGrid}>
          <View style={styles.moneyRow}>
            <Text variant="caption" color="text3" style={styles.moneyLabel}>
              Hero (Neutral)
            </Text>
            <Money minor={12456050} size="hero" tone="neutral" />
          </View>
          <View style={styles.moneyRow}>
            <Text variant="caption" color="text3" style={styles.moneyLabel}>
              Hero (Positive Signed)
            </Text>
            <Money minor={15000000} size="hero" tone="positive" signed />
          </View>
          <View style={styles.moneyRow}>
            <Text variant="caption" color="text3" style={styles.moneyLabel}>
              Heading (Negative)
            </Text>
            <Money minor={-45000} size="heading" tone="negative" />
          </View>
          <View style={styles.moneyRow}>
            <Text variant="caption" color="text3" style={styles.moneyLabel}>
              Heading (No Fraction)
            </Text>
            <Money minor={12456050} size="heading" showFraction={false} />
          </View>
          <View style={styles.moneyRow}>
            <Text variant="caption" color="text3" style={styles.moneyLabel}>
              Body (Neutral)
            </Text>
            <Money minor={123456} size="body" />
          </View>
        </View>
      </View>

      <Divider style={styles.divider} />

      {/* 5. TEXT FIELDS */}
      <View style={styles.section}>
        <Text variant="heading" color="text1" style={styles.sectionTitle}>
          Text Fields
        </Text>
        <Text variant="caption" color="text2" style={styles.sectionSubtitle}>
          Underline style, animated focus line, secure show/hide toggle
        </Text>
        <TextField
          label="Email address"
          value={demoText}
          onChangeText={setDemoText}
          keyboardType="email-address"
          helper="We'll never share your email"
        />
        <TextField
          label="Password"
          value={demoPassword}
          onChangeText={setDemoPassword}
          secure
          helper="At least 8 characters"
        />
        <TextField
          label="With Error"
          value="invalid"
          onChangeText={() => {}}
          error="Enter a valid email address."
        />
      </View>

      <Divider style={styles.divider} />

      {/* 6. AMOUNT FIELD & AMOUNT SHEET */}
      <View style={styles.section}>
        <Text variant="heading" color="text1" style={styles.sectionTitle}>
          Amount Field & Sheet
        </Text>
        <Text variant="caption" color="text2" style={styles.sectionSubtitle}>
          Pressable row for setup flow connected to AmountSheet
        </Text>
        <AmountField
          label="Bank and UPI"
          amountMinor={demoAmountMinor}
          onPress={() => setAmountSheetVisible(true)}
        />
        <AmountField
          label="Cash"
          amountMinor={0}
          onPress={() => setAmountSheetVisible(true)}
        />
      </View>

      <Divider style={styles.divider} />

      {/* 7. AMOUNT UTILITIES VERIFICATION */}
      <View style={styles.section}>
        <Text variant="heading" color="text1" style={styles.sectionTitle}>
          Amount Utility Verification
        </Text>
        <Text variant="caption" color="text2" style={styles.sectionSubtitle}>
          Unit test checks for appendKey, parseAmountToMinor, and formatAmountInput
        </Text>
        <View style={styles.testTable}>
          {[
            { name: "appendKey('', '0')", actual: appendKey('', '0'), expected: '0' },
            { name: "appendKey('0', '5')", actual: appendKey('0', '5'), expected: '5' },
            { name: "appendKey('12', '.')", actual: appendKey('12', '.'), expected: '12.' },
            { name: "appendKey('12.5', '.')", actual: appendKey('12.5', '.'), expected: '12.5' },
            { name: "appendKey('12.50', '7')", actual: appendKey('12.50', '7'), expected: '12.50' },
            { name: "parseAmountToMinor('124560.5')", actual: String(parseAmountToMinor('124560.5')), expected: '12456050' },
            { name: "parseAmountToMinor('0.05')", actual: String(parseAmountToMinor('0.05')), expected: '5' },
            { name: "formatAmountInput('1245600')", actual: formatAmountInput('1245600'), expected: '12,45,600' },
            { name: "formatAmountInput('1245.')", actual: formatAmountInput('1245.'), expected: '1,245.' },
          ].map((tc) => {
            const passed = tc.actual === tc.expected;
            return (
              <View key={tc.name} style={styles.testRow}>
                <Text variant="caption" color="text3" style={styles.testName}>
                  {tc.name}
                </Text>
                <Text variant="caption" color="text1" tabular style={styles.testActual}>
                  {tc.actual}
                </Text>
                <Text variant="label" color={passed ? 'positive' : 'negative'}>
                  {passed ? 'PASS' : 'FAIL'}
                </Text>
              </View>
            );
          })}
        </View>
      </View>

      <Divider style={styles.divider} />

      {/* 8. STAGE 4 SPENDING ENGINE VERIFICATION */}
      <View style={styles.section}>
        <Text variant="heading" color="text1" style={styles.sectionTitle}>
          Spending Calculation Verification
        </Text>
        <Text variant="caption" color="text2" style={styles.sectionSubtitle}>
          Pure math checks for percentages, dailyTotals, weeklyBuckets, and exclusions
        </Text>
        <View style={styles.testTable}>
          {(() => {
            const dummyTxs: Transaction[] = [
              { id: '1', type: 'expense', amountMinor: 100000, currency: 'INR', occurredOn: '2026-11-05', accountId: 'acc-1', categoryId: 'cat-1', note: 'Food', method: 'upi', updatedAt: '', deletedAt: null },
              { id: '2', type: 'expense', amountMinor: 250000, currency: 'INR', occurredOn: '2026-11-15', accountId: 'acc-1', categoryId: 'cat-2', note: 'Shopping', method: 'upi', updatedAt: '', deletedAt: null },
              { id: '3', type: 'income', amountMinor: 5000000, currency: 'INR', occurredOn: '2026-11-01', accountId: 'acc-1', categoryId: null, note: 'Salary', method: 'upi', updatedAt: '', deletedAt: null },
              { id: '4', type: 'transfer', amountMinor: 500000, currency: 'INR', occurredOn: '2026-11-10', accountId: 'acc-1', toAccountId: 'acc-2', categoryId: null, note: 'ATM', method: 'cash', updatedAt: '', deletedAt: null },
            ];

            const p1 = percentages([10, 20, 70]).reduce((a, b) => a + b, 0);
            const p2 = percentages([1, 1, 1]).reduce((a, b) => a + b, 0);
            const p3 = percentages([350, 420, 230]).reduce((a, b) => a + b, 0);
            const p4 = percentages([0, 0, 0]).reduce((a, b) => a + b, 0);

            const spent = spentTotal(dummyTxs);
            const daily = dailyTotals(dummyTxs, '2026-11');
            const buckets = weeklyBuckets(dummyTxs, '2026-11');
            const bucketSum = buckets.reduce((acc, b) => acc + b.total, 0);

            const catSwiggy = categorise('Swiggy order', 'expense');
            const catHaircut = categorise('Haircut', 'expense');
            const catEmpty = categorise('', 'expense');
            const catSalary = categorise('Salary', 'income');
            const cat1 = mockTransactionsRepository.ensureCategory('personal care');
            const cat2 = mockTransactionsRepository.ensureCategory('personal care');
            const catSame = cat1.id === cat2.id;

            return [
              { name: 'percentages([10,20,70]) sum', actual: String(p1), expected: '100' },
              { name: 'percentages([1,1,1]) sum', actual: String(p2), expected: '100' },
              { name: 'percentages([350,420,230]) sum', actual: String(p3), expected: '100' },
              { name: 'percentages([0,0,0]) sum', actual: String(p4), expected: '0' },
              { name: 'spentTotal excludes income/transfer', actual: String(spent), expected: '350000' },
              { name: 'dailyTotals length === daysInMonth(30)', actual: String(daily.length), expected: '30' },
              { name: 'weeklyBuckets total sum === spentTotal', actual: String(bucketSum), expected: '350000' },
              { name: "empty month spentTotal([]) === 0", actual: String(spentTotal([])), expected: '0' },
              { name: "daysInMonth('2027-02')", actual: String(daysInMonth('2027-02')), expected: '28' },
              { name: "daysInMonth('2028-02') leap", actual: String(daysInMonth('2028-02')), expected: '29' },
              { name: "addMonths('2026-01', -1)", actual: addMonths('2026-01', -1), expected: '2025-12' },
              { name: "categorise('Swiggy order','expense')", actual: String(catSwiggy), expected: 'Food and Dining' },
              { name: "categorise('Haircut','expense')", actual: String(catHaircut), expected: 'null' },
              { name: "categorise('','expense')", actual: String(catEmpty), expected: 'null' },
              { name: "categorise('Salary','income')", actual: String(catSalary), expected: 'Income' },
              { name: "ensureCategory('personal care') idempotent", actual: String(catSame), expected: 'true' },
            ].map((tc) => {
              const passed = tc.actual === tc.expected;
              return (
                <View key={tc.name} style={styles.testRow}>
                  <Text variant="caption" color="text3" style={styles.testName}>
                    {tc.name}
                  </Text>
                  <Text variant="caption" color="text1" tabular style={styles.testActual}>
                    {tc.actual}
                  </Text>
                  <Text variant="label" color={passed ? 'positive' : 'negative'}>
                    {passed ? 'PASS' : 'FAIL'}
                  </Text>
                </View>
              );
            });
          })()}
        </View>
      </View>

      <Divider style={styles.divider} />

      {/* 9. SHEET & KEYPAD DEMO TRIGGER */}
      <View style={styles.section}>
        <Text variant="heading" color="text1" style={styles.sectionTitle}>
          Sheet & Custom Keypad
        </Text>
        <Text variant="caption" color="text2" style={styles.sectionSubtitle}>
          Draggable bottom sheet overlay with custom in-app numeric keypad demo
        </Text>

        <Button
          label="Open Sheet with Keypad Demo"
          variant="secondary"
          onPress={() => setSheetVisible(true)}
        />
      </View>

      {/* AMOUNT SHEET DEMO */}
      <AmountSheet
        visible={amountSheetVisible}
        onClose={() => setAmountSheetVisible(false)}
        title="Bank and UPI"
        initialMinor={demoAmountMinor}
        onDone={(minor) => setDemoAmountMinor(minor)}
      />

      {/* IN-TREE SHEET OVERLAY */}
      <Sheet visible={sheetVisible} onClose={() => setSheetVisible(false)}>
        <View style={styles.sheetContent}>
          <Text variant="label" color="text2" style={styles.sheetLabel}>
            Enter Amount
          </Text>

          {/* Amount Display */}
          <View style={styles.amountDisplay}>
            <Text style={styles.amountSymbol}>₹</Text>
            <Text style={styles.amountWhole}>{displayParts.whole}</Text>
            {displayParts.hasDot && (
              <Text style={styles.amountFraction}>.{displayParts.fraction}</Text>
            )}
          </View>

          <Text variant="caption" color="text3" style={styles.amountRuleHint}>
            Max 2 decimals • No leading zeros • Indian digit grouping
          </Text>

          {/* Keypad */}
          <Keypad onKey={handleKey} />

          <View style={styles.sheetActions}>
            <Button
              label="Clear"
              variant="ghost"
              onPress={() => setAmountStr('0')}
              style={styles.sheetButton}
            />
            <Button
              label="Done"
              variant="primary"
              onPress={() => setSheetVisible(false)}
              style={styles.sheetButton}
            />
          </View>
        </View>
      </Sheet>
    </Screen>
  );
}

const styles = StyleSheet.create({
  topNav: {
    paddingTop: space.sm,
    paddingBottom: space.xs,
  },
  backButton: {
    alignSelf: 'flex-start',
    paddingHorizontal: 0,
  },
  header: {
    paddingBottom: space.xl,
  },
  subtitle: {
    marginTop: space.xs,
  },
  section: {
    paddingVertical: space.lg,
  },
  sectionTitle: {
    marginBottom: space.xs,
  },
  sectionSubtitle: {
    marginBottom: space.lg,
  },
  divider: {
    marginVertical: space.md,
  },
  buttonStack: {
    gap: space.md,
  },
  subHeading: {
    marginTop: space.xl,
    marginBottom: space.md,
  },
  pillContainer: {
    alignItems: 'flex-start',
  },
  segmented: {
    marginBottom: space.md,
  },
  moneyGrid: {
    gap: space.lg,
  },
  moneyRow: {
    gap: space.xs,
  },
  moneyLabel: {
    marginBottom: space.xs,
  },
  sheetContent: {
    paddingHorizontal: space.lg,
    paddingBottom: space.md,
    alignItems: 'center',
  },
  sheetLabel: {
    marginTop: space.xs,
    marginBottom: space.md,
  },
  amountDisplay: {
    flexDirection: 'row',
    alignItems: 'baseline',
    justifyContent: 'center',
    marginVertical: space.md,
  },
  amountSymbol: {
    fontFamily: type.hero.fontFamily,
    fontSize: type.hero.fontSize,
    lineHeight: type.hero.lineHeight,
    color: colors.text2,
  },
  amountWhole: {
    fontFamily: type.hero.fontFamily,
    fontSize: type.hero.fontSize,
    lineHeight: type.hero.lineHeight,
    color: colors.text1,
    fontVariant: ['tabular-nums'],
  },
  amountFraction: {
    fontFamily: type.hero.fontFamily,
    fontSize: type.hero.fontSize,
    lineHeight: type.hero.lineHeight,
    color: colors.text2,
    fontVariant: ['tabular-nums'],
  },
  amountRuleHint: {
    marginBottom: space.lg,
    textAlign: 'center',
  },
  sheetActions: {
    flexDirection: 'row',
    gap: space.md,
    width: '100%',
    marginTop: space.md,
  },
  sheetButton: {
    flex: 1,
  },
  testTable: {
    backgroundColor: colors.surface1,
    borderRadius: radius.row,
    padding: space.md,
    marginTop: space.sm,
  },
  testRow: {
    flexDirection: 'row',
    alignItems: 'center',
    justifyContent: 'space-between',
    paddingVertical: space.xs,
    borderBottomWidth: StyleSheet.hairlineWidth,
    borderBottomColor: colors.line,
  },
  testName: {
    flex: 1,
  },
  testActual: {
    width: 90,
    textAlign: 'center',
  },
});
