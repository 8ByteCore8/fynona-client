import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;

import '../api/api.dart';
import '../auth/auth.dart';
import 'finance.dart';
import 'operations.dart';
import 'overview.dart';

/// A server date `YYYY-MM-DD` of [d] (its calendar day only).
String _wireDay(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// The period of Аналітика: a calendar month (the default, the current one)
/// or a custom range; both are local dates, inclusive (DOM-12). A month is
/// cut at [today], since the server refuses a date after today (`422`).
final class AnalyticsPeriod {
  const AnalyticsPeriod._(this.from, this.to, {required this.month});

  /// The calendar month of [anyDay], cut at [today].
  factory AnalyticsPeriod.month(DateTime anyDay, DateTime today) {
    final first = DateTime(anyDay.year, anyDay.month);
    final last = DateTime(anyDay.year, anyDay.month + 1, 0);
    return AnalyticsPeriod._(
      _wireDay(first),
      _wireDay(last.isAfter(today) ? today : last),
      month: true,
    );
  }

  /// The days from [start] to [end], cut at [today].
  factory AnalyticsPeriod.range(DateTime start, DateTime end, DateTime today) =>
      AnalyticsPeriod._(
        _wireDay(start),
        _wireDay(end.isAfter(today) ? today : end),
        month: false,
      );

  final String from;
  final String to;

  /// Whether this is one calendar month.
  final bool month;

  DateTime get start => DateTime.parse(from);
  DateTime get end => DateTime.parse(to);

  /// Whether the month after this one has begun by [today].
  bool hasNext(DateTime today) =>
      !DateTime(start.year, start.month + 1).isAfter(today);

  /// Monthly buckets for a range longer than about a quarter, weekly ones
  /// for shorter periods.
  bool get monthly => end.difference(start).inDays > 92;

  @override
  bool operator ==(Object other) =>
      other is AnalyticsPeriod &&
      other.from == from &&
      other.to == to &&
      other.month == month;

  @override
  int get hashCode => Object.hash(from, to, month);
}

/// The calendar date in Kyiv at [instant]: the server's "today", so a period
/// ending on it is never after the server's today (that is `422`).
///
/// Kyiv keeps EET (UTC+2) and the EU summer time (UTC+3) from 01:00 UTC on
/// the last Sunday of March to 01:00 UTC on the last Sunday of October.
DateTime kyivDate(DateTime instant) {
  final utc = instant.toUtc();
  DateTime lastSunday(int month) {
    final last = DateTime.utc(utc.year, month + 1, 0, 1);
    return last.subtract(Duration(days: last.weekday % 7));
  }

  final summer = !utc.isBefore(lastSunday(3)) && utc.isBefore(lastSunday(10));
  final kyiv = utc.add(Duration(hours: summer ? 3 : 2));
  return DateTime(kyiv.year, kyiv.month, kyiv.day);
}

/// Today's date in Kyiv, as the screens ask for it; tests override it.
final todayProvider = Provider<DateTime>((ref) => kyivDate(DateTime.now()));

/// The period of Аналітика; the current month until the user picks another.
class AnalyticsPeriodNotifier extends Notifier<AnalyticsPeriod> {
  @override
  AnalyticsPeriod build() {
    final today = ref.watch(todayProvider);
    return AnalyticsPeriod.month(today, today);
  }

  void set(AnalyticsPeriod period) => state = period;

  /// The month [delta] months from the shown one (or from the start of a
  /// custom range).
  void shiftMonth(int delta) {
    final s = state.start;
    state = AnalyticsPeriod.month(
      DateTime(s.year, s.month + delta),
      ref.read(todayProvider),
    );
  }
}

final analyticsPeriodProvider =
    NotifierProvider<AnalyticsPeriodNotifier, AnalyticsPeriod>(
      AnalyticsPeriodNotifier.new,
    );

/// The display currency of Аналітика and of the Операції totals; null is the
/// user's own display currency (the server's default, `GET /v1/me`).
class DisplayCurrencyNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void set(String? currency) => state = currency;
}

final displayCurrencyProvider =
    NotifierProvider<DisplayCurrencyNotifier, String?>(
      DisplayCurrencyNotifier.new,
    );

/// What every analytics read of the screen asks for: the scope of the
/// selected profile (CLI-11, DOM-63), the display currency and the period.
typedef AnalyticsQuery = ({
  String scope,
  String? currency,
  AnalyticsPeriod period,
});

final analyticsQueryProvider = Provider<AnalyticsQuery>(
  (ref) => (
    scope: capitalScope(ref.watch(selectedProfileProvider)),
    currency: ref.watch(displayCurrencyProvider),
    period: ref.watch(analyticsPeriodProvider),
  ),
);

/// `GET /v1/analytics/cash-flow` for the query, figures as the server
/// computed them (CLI-1); null while signed out.
final cashFlowProvider = FutureProvider<CashFlow?>((ref) async {
  if (ref.watch(authStateProvider) != AuthState.signedIn) return null;
  final transport = ref.watch(apiTransportProvider);
  final q = ref.watch(analyticsQueryProvider);
  return transport.call(
    (api) => api.analytics.getCashFlow(
      scope: q.scope,
      currency: q.currency,
      from: q.period.from,
      to: q.period.to,
      interval: q.period.monthly
          ? GetCashFlowInterval.month
          : GetCashFlowInterval.week,
    ),
  );
}, retry: noRetry);

/// `GET /v1/analytics/categories` for the query; null while signed out.
final categoryTotalsProvider = FutureProvider<CategoryTotals?>((ref) async {
  if (ref.watch(authStateProvider) != AuthState.signedIn) return null;
  final transport = ref.watch(apiTransportProvider);
  final q = ref.watch(analyticsQueryProvider);
  return transport.call(
    (api) => api.analytics.getCategoryTotals(
      scope: q.scope,
      currency: q.currency,
      from: q.period.from,
      to: q.period.to,
    ),
  );
}, retry: noRetry);

/// `GET /v1/analytics/capital/history` for the query; null while signed out.
final capitalHistoryProvider = FutureProvider<CapitalHistory?>((ref) async {
  if (ref.watch(authStateProvider) != AuthState.signedIn) return null;
  final transport = ref.watch(apiTransportProvider);
  final q = ref.watch(analyticsQueryProvider);
  return transport.call(
    (api) => api.analytics.getCapitalHistory(
      scope: q.scope,
      currency: q.currency,
      from: q.period.from,
      to: q.period.to,
      interval: q.period.monthly
          ? GetCapitalHistoryInterval.month
          : GetCapitalHistoryInterval.week,
    ),
  );
}, retry: noRetry);

/// The FOP profiles of the selected context: the selected profile when it
/// is a FOP, every non-archived FOP profile for «all profiles» (DOM-5).
final fopScopeProvider = FutureProvider<List<FinanceProfile>>((ref) async {
  final selected = ref.watch(selectedProfileProvider);
  final profiles = await ref.watch(financeProfilesProvider.future);
  return [
    for (final p in profiles)
      if (p.template == ProfileTemplate.fop &&
          (selected == null ? !p.archived : p.id == selected))
        p,
  ];
});

/// `GET /v1/analytics/fop-turnover` of one FOP profile for the calendar
/// year of the period's end, as of that day.
final fopTurnoverProvider = FutureProvider.family<FopTurnover, String>((
  ref,
  profileId,
) async {
  final transport = ref.watch(apiTransportProvider);
  final asOf = ref.watch(analyticsPeriodProvider.select((p) => p.to));
  return transport.call(
    (api) => api.analytics.getFopTurnover(profileId: profileId, asOf: asOf),
  );
}, retry: noRetry);

/// `GET /v1/transactions/totals` with exactly the filters of Операції and
/// the selected profile (API-32, the profile report); null while signed out.
final transactionTotalsProvider = FutureProvider<TransactionTotals?>((
  ref,
) async {
  if (ref.watch(authStateProvider) != AuthState.signedIn) return null;
  final transport = ref.watch(apiTransportProvider);
  final profileId = ref.watch(selectedProfileProvider);
  final filter = ref.watch(operationFilterProvider);
  final currency = ref.watch(displayCurrencyProvider);
  return transport.call(
    (api) => api.transactions.getTransactionTotals(
      profileId: profileId,
      accountId: filter.accountId,
      categoryId: filter.categoryId,
      kind: filter.kind,
      from: filter.from,
      to: filter.to,
      currency: currency,
    ),
  );
}, retry: noRetry);

/// Reads Аналітика and the Операції totals again after the ledger changed.
void refreshAnalytics(WidgetRef ref) {
  ref.invalidate(cashFlowProvider);
  ref.invalidate(categoryTotalsProvider);
  ref.invalidate(capitalHistoryProvider);
  ref.invalidate(fopTurnoverProvider);
  ref.invalidate(transactionTotalsProvider);
}
