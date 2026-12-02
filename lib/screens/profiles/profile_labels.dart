import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/gen/app_localizations.dart';
import '../auth/auth_widgets.dart';

/// The name of a profile template; an unknown one shows its code.
String templateLabel(AppLocalizations l, ProfileTemplate template) =>
    switch (template) {
      ProfileTemplateKnown(:final value) => switch (value) {
        ProfileTemplateValue.personal => l.templatePersonal,
        ProfileTemplateValue.fop => l.templateFop,
        ProfileTemplateValue.tov => l.templateTov,
        ProfileTemplateValue.investment => l.templateInvestment,
      },
      ProfileTemplateUnknown(:final rawValue) => rawValue,
    };

IconData templateIcon(ProfileTemplate template) => switch (template) {
  ProfileTemplate.personal => Icons.person_rounded,
  ProfileTemplate.fop => Icons.storefront_rounded,
  ProfileTemplate.tov => Icons.business_rounded,
  ProfileTemplate.investment => Icons.trending_up_rounded,
  _ => Icons.folder_rounded,
};

/// The colour of the [index]-th profile, cycling through the five profile
/// colours.
Color profileColor(FynonaColors c, int index) => [
  c.profileColor1,
  c.profileColor2,
  c.profileColor3,
  c.profileColor4,
  c.profileColor5,
][index % 5];

/// The name of a regime (DOM-3); an unknown one shows its code.
String regimeLabel(AppLocalizations l, RegimeCode regime) => switch (regime) {
  RegimeCodeKnown(:final value) => switch (value) {
    RegimeCodeValue.fopG1 => l.regimeFopG1,
    RegimeCodeValue.fopG2 => l.regimeFopG2,
    RegimeCodeValue.fopG3 => l.regimeFopG3,
    RegimeCodeValue.fopG4 => l.regimeFopG4,
    RegimeCodeValue.fopGeneral => l.regimeFopGeneral,
    RegimeCodeValue.tovG3 => l.regimeTovG3,
    RegimeCodeValue.tovGeneral => l.regimeTovGeneral,
  },
  RegimeCodeUnknown(:final rawValue) => rawValue,
};

/// The name of a money account kind (DOM-13); an unknown one shows its code.
String kindLabel(AppLocalizations l, AccountKind kind) => switch (kind) {
  AccountKindKnown(:final value) => switch (value) {
    AccountKindValue.bank => l.kindBank,
    AccountKindValue.card => l.kindCard,
    AccountKindValue.cash => l.kindCash,
    AccountKindValue.brokerCash => l.kindBrokerCash,
    AccountKindValue.wallet => l.kindWallet,
  },
  AccountKindUnknown(:final rawValue) => rawValue,
};

IconData kindIcon(AccountKind kind) => switch (kind) {
  AccountKind.bank => Icons.account_balance_rounded,
  AccountKind.card => Icons.credit_card_rounded,
  AccountKind.cash => Icons.payments_rounded,
  AccountKind.brokerCash => Icons.candlestick_chart_rounded,
  AccountKind.wallet => Icons.account_balance_wallet_rounded,
  _ => Icons.savings_rounded,
};

/// A server date (`2026-04-01`) in the app's language; the text as is when
/// it is not a date.
String formatDay(BuildContext context, String day) {
  final parsed = DateTime.tryParse(day);
  if (parsed == null) return day;
  final locale = Localizations.localeOf(context).toLanguageTag();
  return DateFormat.yMMMd(locale).format(parsed);
}

/// An amount exactly as the server sent it, with its commodity (CLI-1): no
/// rounding, no arithmetic.
String formatMoney(Money money) => '${money.amount} ${money.currency}';

/// The ledger [amount] less its [provisional] part minus the balance the
/// provider [reported], exact at the largest scale of them, as a wire
/// string: the reconciliation difference DOM-17 shows. Provisional trades
/// postdate the statement that reported the balance, so they are left out.
/// All values are the server's; nothing is rounded.
String balanceDifference(
  WireDecimal amount,
  WireDecimal reported, [
  WireDecimal? provisional,
]) {
  final scale = [
    amount.scale,
    reported.scale,
    provisional?.scale ?? 0,
  ].reduce((a, b) => a > b ? a : b);
  BigInt at(WireDecimal? d) => d == null
      ? BigInt.zero
      : d.unscaledValue * BigInt.from(10).pow(scale - d.scale);
  final difference = at(amount) - at(provisional) - at(reported);
  final digits = difference.abs().toString().padLeft(scale + 1, '0');
  final point = digits.length - scale;
  return [
    if (difference.isNegative) '-',
    digits.substring(0, point),
    if (scale > 0) '.${digits.substring(point)}',
  ].join();
}

/// The text of a failed profile or account call: the server's own texts of
/// a refused request (field errors, else detail, else title; API-30), the
/// plan limit of a `402`, the usual texts for the rest.
String problemText(AppLocalizations l, Object error) => switch (error) {
  EntitlementExceededException() => l.commonPlanLimit,
  ApiProblemException(code: 'precondition.failed') => l.commonConflict,
  ApiProblemException(code: 'account.commodity_in_use') =>
    l.moneyAccountCommodityInUse,
  ApiProblemException(
    code: 'request.unprocessable' ||
        'request.invalid' ||
        'connection.credentials_mismatch' ||
        'portfolio.targets_sum',
    :final problem,
  ) =>
    _serverText(problem),
  _ => authErrorText(l, error),
};

String _serverText(ProblemDetails problem) {
  final fields = [
    for (final e in problem.errors ?? const <ProblemFieldError>[]) e.detail,
  ].where((d) => d.isNotEmpty);
  if (fields.isNotEmpty) return fields.join('\n');
  final detail = problem.detail;
  return detail != null && detail.isNotEmpty ? detail : problem.title;
}
