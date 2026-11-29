import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';

/// The kinds a user can filter by, in the order of DOM-12.
const operationKinds = [
  OperationKind.income,
  OperationKind.expense,
  OperationKind.transfer,
  OperationKind.trade,
  OperationKind.fee,
  OperationKind.adjustment,
];

/// The name of an operation kind (DOM-12); an unknown one shows its code.
String operationKindLabel(AppLocalizations l, OperationKind kind) =>
    switch (kind) {
      OperationKindKnown(:final value) => switch (value) {
        OperationKindValue.income => l.operationKindIncome,
        OperationKindValue.expense => l.operationKindExpense,
        OperationKindValue.transfer => l.operationKindTransfer,
        OperationKindValue.trade => l.operationKindTrade,
        OperationKindValue.fee => l.operationKindFee,
        OperationKindValue.adjustment => l.operationKindAdjustment,
      },
      OperationKindUnknown(:final rawValue) => rawValue,
    };

IconData operationKindIcon(OperationKind kind) => switch (kind) {
  OperationKind.income => Icons.south_west_rounded,
  OperationKind.expense => Icons.north_east_rounded,
  OperationKind.transfer => Icons.swap_horiz_rounded,
  OperationKind.trade => Icons.candlestick_chart_rounded,
  OperationKind.fee => Icons.percent_rounded,
  _ => Icons.tune_rounded,
};

/// The name of a category kind.
String categoryKindLabel(AppLocalizations l, CategoryKind? kind) =>
    switch (kind) {
      CategoryKind.income => l.operationKindIncome,
      CategoryKind.expense => l.operationKindExpense,
      CategoryKindUnknown(:final rawValue) => rawValue,
      _ => '',
    };

/// How the category of an operation was chosen (DOM-31).
String categorySourceLabel(AppLocalizations l, CategorySource source) =>
    switch (source) {
      CategorySourceKnown(:final value) => switch (value) {
        CategorySourceValue.user => l.categorySourceUser,
        CategorySourceValue.rule => l.categorySourceRule,
        CategorySourceValue.connector => l.categorySourceConnector,
        CategorySourceValue.default2 => l.categorySourceDefault,
        CategorySourceValue.none => l.categorySourceNone,
      },
      CategorySourceUnknown(:final rawValue) => rawValue,
    };

/// Where an operation came from: typed by the user or the connector's name.
String operationSourceLabel(AppLocalizations l, String source) =>
    source == 'manual' ? l.operationSourceManual : source;

/// The colour of a signed amount as the server wrote it; the sign is read
/// from the text, nothing is computed (CLI-1).
Color amountColor(FynonaColors c, Money amount) =>
    '${amount.amount}'.startsWith('-') ? c.contentPrimary : c.moneyIncome;

/// The title of an operation row: counterparty, else description, else the
/// category, else the kind.
String operationTitle(
  AppLocalizations l,
  Transaction t, {
  String? categoryName,
}) => [
  t.counterparty,
  t.description,
  categoryName ?? '',
].firstWhere((s) => s.isNotEmpty, orElse: () => operationKindLabel(l, t.kind));

/// A date as the server's `YYYY-MM-DD`.
String wireDay(DateTime day) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${day.year.toString().padLeft(4, '0')}-${two(day.month)}-'
      '${two(day.day)}';
}
