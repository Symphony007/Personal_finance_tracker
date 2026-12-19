import 'package:koshya/domain/models/models.dart';
import 'package:koshya/domain/money.dart';

const _weekdaysShort = <String>[
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

const _monthsShort = <String>[
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

const _monthsFull = <String>[
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// Formats a date group header for Activity: `"Today"`, `"Yesterday"`, or
/// `"Mon, 14 Dec"` (appending the 4-digit year only when [date.year] differs
/// from [today.year]).
String formatActivityDateHeader(LocalDate date, LocalDate today) {
  if (date == today) return 'Today';
  if (date == today.addDays(-1)) return 'Yesterday';

  final weekdayIndex = DateTime.utc(date.year, date.month, date.day).weekday;
  final weekday = _weekdaysShort[weekdayIndex - 1];
  final month = _monthsShort[date.month - 1];
  if (date.year == today.year) {
    return '$weekday, ${date.day} $month';
  }
  return '$weekday, ${date.day} $month ${date.year}';
}

/// Formats a date for screen-reader speech, e.g. `"14 December"` (with year if
/// different from [today.year]).
String formatFullDateForSpeech(LocalDate date, LocalDate today) {
  final month = _monthsFull[date.month - 1];
  if (date.year == today.year) {
    return '${date.day} $month';
  }
  return '${date.day} $month ${date.year}';
}

/// Formats a positive [Money] magnitude in spoken English words using integer
/// paise and Indian grouping (e.g. `"450 rupees"`, `"450 rupees and 50 paise"`).
String formatMoneyInWords(Money amount) {
  final absPaise = amount.paise.abs();
  final rupees = absPaise ~/ 100;
  final paise = absPaise % 100;
  final groupedRupees = Money.fromRupees(rupees)
      .format(includeRupeeSymbol: false);
  final rupeeUnit = rupees == 1 ? 'rupee' : 'rupees';
  if (paise == 0) {
    return '$groupedRupees $rupeeUnit';
  }
  if (rupees == 0) {
    return '$paise paise';
  }
  return '$groupedRupees $rupeeUnit and $paise paise';
}

/// Builds the merged natural-language TalkBack label for an Activity row.
String buildActivityRowSemanticLabel({
  required Transaction tx,
  required String title,
  required String? categoryName,
  required String accountLabel,
  required bool showAccount,
  required LocalDate today,
}) {
  final kindWord = switch (tx.type) {
    TransactionType.expense => 'Spent',
    TransactionType.income => 'Received',
    TransactionType.refund => 'Refund',
    TransactionType.transfer => 'Transfer',
  };

  final parts = <String>['$kindWord ${formatMoneyInWords(tx.amount)}'];
  if (title.toLowerCase() != kindWord.toLowerCase()) {
    parts.add(title);
  }
  if (tx.isVoided) {
    parts.add('Voided');
  }
  if (tx.type != TransactionType.transfer) {
    parts.add(
      categoryName != null
          ? categoryName.replaceAll('&', 'and')
          : 'Needs category',
    );
  }
  if (showAccount && accountLabel.isNotEmpty) {
    parts.add(accountLabel);
  }
  parts.add(formatFullDateForSpeech(tx.occurredOn, today));
  return parts.join(', ');
}

/// Flat display entry rendered lazily by `SliverList.builder` in Activity.
sealed class ActivityListEntry {
  const ActivityListEntry();
}

final class ActivityDateHeaderEntry extends ActivityListEntry {
  const ActivityDateHeaderEntry(this.date);

  final LocalDate date;
}

final class ActivityTransactionRowEntry extends ActivityListEntry {
  const ActivityTransactionRowEntry({
    required this.transaction,
    required this.isFirstInGroup,
    required this.isLastInGroup,
    required this.showDivider,
  });

  final Transaction transaction;
  final bool isFirstInGroup;
  final bool isLastInGroup;
  final bool showDivider;
}

/// Date group used by Activity sticky headers and lazy grouped card slivers.
final class ActivityDateGroup {
  const ActivityDateGroup({required this.date, required this.transactions});

  final LocalDate date;
  final List<Transaction> transactions;
}

/// Groups an already newest-first list of [transactions] by calendar date
/// (headers show dates only, no totals).
List<ActivityDateGroup> buildActivityDateGroups(
  List<Transaction> transactions,
) {
  if (transactions.isEmpty) return const [];
  final groups = <ActivityDateGroup>[];
  var currentDate = transactions.first.occurredOn;
  var currentItems = <Transaction>[transactions.first];
  for (var i = 1; i < transactions.length; i++) {
    final tx = transactions[i];
    if (tx.occurredOn == currentDate) {
      currentItems.add(tx);
    } else {
      groups.add(
        ActivityDateGroup(date: currentDate, transactions: currentItems),
      );
      currentDate = tx.occurredOn;
      currentItems = <Transaction>[tx];
    }
  }
  groups.add(ActivityDateGroup(date: currentDate, transactions: currentItems));
  return groups;
}

/// Groups an already newest-first list of [transactions] into flat date header
/// and transaction row entries (headers show dates only, no totals).
List<ActivityListEntry> buildActivityListEntries(
  List<Transaction> transactions,
) {
  if (transactions.isEmpty) return const [];
  final entries = <ActivityListEntry>[];
  for (var i = 0; i < transactions.length; i++) {
    final tx = transactions[i];
    final prevSame = i > 0 && transactions[i - 1].occurredOn == tx.occurredOn;
    final nextSame =
        i + 1 < transactions.length &&
        transactions[i + 1].occurredOn == tx.occurredOn;
    if (!prevSame) {
      entries.add(ActivityDateHeaderEntry(tx.occurredOn));
    }
    entries.add(
      ActivityTransactionRowEntry(
        transaction: tx,
        isFirstInGroup: !prevSame,
        isLastInGroup: !nextSame,
        showDivider: nextSame,
      ),
    );
  }
  return entries;
}
