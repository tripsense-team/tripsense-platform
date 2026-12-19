import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../../core/ui/app_icons.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../domain/expenses.dart';

IconData categoryIcon(ExpenseCategory c) => switch (c) {
  ExpenseCategory.food => AppIcons.forkKnife,
  ExpenseCategory.lodging => AppIcons.bed,
  ExpenseCategory.transport => AppIcons.car,
  ExpenseCategory.ticket => AppIcons.ticket,
  ExpenseCategory.shopping => AppIcons.tag,
  ExpenseCategory.other => AppIcons.receipt,
};

String categoryLabel(AppLocalizations l10n, ExpenseCategory c) => switch (c) {
  ExpenseCategory.food => l10n.expCatFood,
  ExpenseCategory.lodging => l10n.expCatLodging,
  ExpenseCategory.transport => l10n.expCatTransport,
  ExpenseCategory.ticket => l10n.expCatTicket,
  ExpenseCategory.shopping => l10n.expCatShopping,
  ExpenseCategory.other => l10n.expCatOther,
};

String settlementLabel(AppLocalizations l10n, SettlementStatus s) =>
    switch (s) {
      SettlementStatus.pending => l10n.expPending,
      SettlementStatus.confirmed => l10n.expConfirmed,
      SettlementStatus.rejected => l10n.expRejected,
      SettlementStatus.cancelled => l10n.expCancelled,
    };

int _pow10(int scale) => List.filled(scale, 10).fold(1, (a, b) => a * b);

/// Amounts travel in minor units (VND has none, USD has cents).
String formatMoney(int minor, ExpenseLedger ledger) {
  final number = NumberFormat.decimalPatternDigits(
    locale: 'vi',
    decimalDigits: ledger.scale,
  ).format(minor / _pow10(ledger.scale));
  return ledger.currency == 'VND' ? '$number ₫' : '$number ${ledger.currency}';
}

/// What the traveler typed, in minor units; null when it is not an amount.
int? parseMoney(String text, int scale) {
  var t = text.trim().replaceAll(' ', '');
  if (t.isEmpty) return null;
  if (scale == 0) {
    t = t.replaceAll('.', '').replaceAll(',', '');
    return int.tryParse(t);
  }
  final value = double.tryParse(t.replaceAll(',', '.'));
  if (value == null || !value.isFinite) return null;
  return (value * _pow10(scale)).round();
}

String editableAmount(int minor, int scale) =>
    scale == 0 ? '$minor' : (minor / _pow10(scale)).toStringAsFixed(scale);
