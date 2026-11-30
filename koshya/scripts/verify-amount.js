const assert = require('assert');
const { parseAmountToMinor, appendKey, formatAmountInput } = require('../src/utils/amount.ts');

console.log('Running Amount and Decimal Verification Suite...\n');

// 1. Tapping 450 . 5 produces 450.5
let val = '';
val = appendKey(val, '4');
assert.strictEqual(val, '4', 'Typing 4');
val = appendKey(val, '5');
assert.strictEqual(val, '45', 'Typing 5');
val = appendKey(val, '0');
assert.strictEqual(val, '450', 'Typing 0');
val = appendKey(val, '.');
assert.strictEqual(val, '450.', 'Typing .');
val = appendKey(val, '5');
assert.strictEqual(val, '450.5', 'Typing 5 after dot');
console.log('✔ Tapping 450 . 5 produces "450.5"');

// 2. A second "." is ignored
assert.strictEqual(appendKey('450.5', '.'), '450.5', 'Second dot on 450.5');
assert.strictEqual(appendKey('450.', '.'), '450.', 'Second dot on 450.');
assert.strictEqual(appendKey('0.', '.'), '0.', 'Second dot on 0.');
console.log('✔ Second "." is ignored');

// 3. More than two decimal digits are ignored
val = appendKey(val, '0');
assert.strictEqual(val, '450.50', 'Typing second decimal digit');
val = appendKey(val, '5');
assert.strictEqual(val, '450.50', 'Third decimal digit 5 ignored');
val = appendKey(val, '9');
assert.strictEqual(val, '450.50', 'Third decimal digit 9 ignored');
console.log('✔ More than two decimal digits are ignored');

// 4. "." on an empty input shows "0."
assert.strictEqual(appendKey('', '.'), '0.', 'Dot on empty string');
console.log('✔ "." on empty input shows "0."');

// 5. Saving stores the correct minor units (paise)
assert.strictEqual(parseAmountToMinor('450.5'), 45050, '450.5 -> 45050 paise');
assert.strictEqual(parseAmountToMinor('450.50'), 45050, '450.50 -> 45050 paise');
assert.strictEqual(parseAmountToMinor('450.05'), 45005, '450.05 -> 45005 paise');
assert.strictEqual(parseAmountToMinor('450'), 45000, '450 -> 45000 paise');
assert.strictEqual(parseAmountToMinor('0.5'), 50, '0.5 -> 50 paise');
assert.strictEqual(parseAmountToMinor('0.05'), 5, '0.05 -> 5 paise');
assert.strictEqual(parseAmountToMinor('0.'), 0, '0. -> 0 paise');
assert.strictEqual(parseAmountToMinor(''), 0, 'Empty -> 0 paise');
console.log('✔ Saving stores correct minor units (450.5 -> 45050 paise)');

// 6. formatAmountInput formats integer part with Indian grouping while preserving active decimal input
assert.strictEqual(formatAmountInput('150000.50'), '1,50,000.50', '150000.50 grouped');
assert.strictEqual(formatAmountInput('150000.'), '1,50,000.', '150000. with trailing dot preserved');
assert.strictEqual(formatAmountInput('150000.5'), '1,50,000.5', '150000.5 with partial decimal preserved');
assert.strictEqual(formatAmountInput('450.5'), '450.5', '450.5');
assert.strictEqual(formatAmountInput('0.'), '0.', '0. with trailing dot preserved');
assert.strictEqual(formatAmountInput('0'), '0', '0');
assert.strictEqual(formatAmountInput(''), '0', 'Empty defaults to 0');
assert.strictEqual(formatAmountInput('10000000.25'), '1,00,00,000.25', '1 crore grouped');
console.log('✔ formatAmountInput formats with Indian grouping while preserving active decimal input');

console.log('\nAll 6 decimal & amount verification tests passed successfully!');
