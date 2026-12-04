import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;

import '../api/api.dart';
import '../auth/auth.dart';
import 'analytics.dart';
import 'finance.dart';
import 'overview.dart';

/// The widget types of the catalog this build draws (CLI-51); a type a
/// newer server adds is kept in the layout but not shown.
const dashboardWidgetTypes = [
  'capital',
  'capital_trend',
  'cash_flow',
  'categories',
  'latest_transactions',
  'fop_turnover',
  'portfolio_structure',
  'unreconciled',
  'connections_status',
];

/// Whether this build draws widgets of [type].
bool isKnownDashboardWidget(String type) => dashboardWidgetTypes.contains(type);

/// The scope of `/v1/dashboard` for the switcher: `all` or the profile id.
final dashboardScopeProvider = Provider<String>(
  (ref) => capitalScope(ref.watch(selectedProfileProvider)),
);

/// The layout of one scope with its version (CLI-50). One entry per scope
/// stays in memory like the rest of the app's data, so switching profiles
/// or losing the network keeps the last layout of every scope shown.
class DashboardLayoutNotifier extends AsyncNotifier<Versioned<Dashboard>?> {
  DashboardLayoutNotifier(this.scope);

  final String scope;

  @override
  Future<Versioned<Dashboard>?> build() async {
    if (ref.watch(authStateProvider) != AuthState.signedIn) return null;
    return ref.watch(apiTransportProvider).getVersionedDashboard(scope);
  }

  /// Saves [widgets] in display order against [etag], the version they were
  /// derived from, so a layout reloaded meanwhile answers `412` instead of
  /// being overwritten. False when the layout changed elsewhere: it is read
  /// again and the caller tells the user.
  Future<bool> save(
    List<DashboardWidget> widgets, {
    required String? etag,
  }) async {
    try {
      final saved = await ref
          .read(apiTransportProvider)
          .updateVersionedDashboard(
            scope,
            DashboardUpdate(widgets: widgets),
            etag: etag,
          );
      state = AsyncData(saved);
      return true;
    } on ApiProblemException catch (e) {
      if (e.code != 'precondition.failed') rethrow;
      ref.invalidateSelf();
      return false;
    }
  }
}

final dashboardLayoutProvider =
    AsyncNotifierProvider.family<
      DashboardLayoutNotifier,
      Versioned<Dashboard>?,
      String
    >(DashboardLayoutNotifier.new, retry: noRetry);

/// `GET /v1/dashboard/widgets`: the widget types with the scopes they
/// apply to.
final dashboardCatalogProvider = FutureProvider<List<DashboardWidgetKind>>((
  ref,
) async {
  if (ref.watch(authStateProvider) != AuthState.signedIn) return const [];
  final transport = ref.watch(apiTransportProvider);
  final list = await transport.call(
    (api) => api.analytics.listDashboardWidgets(),
  );
  return list.items;
}, retry: noRetry);

/// The scope kind of the switcher for the catalog: `all` or the template
/// of the selected profile; null while profiles load.
final dashboardScopeKindProvider = Provider<String?>((ref) {
  final selected = ref.watch(selectedProfileProvider);
  if (selected == null) return 'all';
  final profiles = ref.watch(financeProfilesProvider).value;
  return profiles
      ?.where((p) => p.id == selected)
      .firstOrNull
      ?.template
      .toJson();
});

/// The widget types the user may add to the shown scope: those of the
/// catalog this build draws that apply to the scope's kind.
final dashboardAddableProvider = Provider<List<String>>((ref) {
  final kind = ref.watch(dashboardScopeKindProvider);
  final catalog = ref.watch(dashboardCatalogProvider).value ?? const [];
  if (kind == null) return const [];
  return [
    for (final k in catalog)
      if (isKnownDashboardWidget(k.type) &&
          k.scopes.any((s) => s.toJson() == kind))
        k.type,
  ];
});

/// The period of a widget's `period` setting, ending today (Kyiv): the
/// current month by default, else the three or twelve calendar months up
/// to today.
AnalyticsPeriod dashboardPeriod(
  DashboardWidgetSettingsPeriod? period,
  DateTime today,
) => switch (period) {
  DashboardWidgetSettingsPeriodKnown(
    value: DashboardWidgetSettingsPeriodValue.quarter,
  ) =>
    AnalyticsPeriod.range(DateTime(today.year, today.month - 2), today, today),
  DashboardWidgetSettingsPeriodKnown(
    value: DashboardWidgetSettingsPeriodValue.year,
  ) =>
    AnalyticsPeriod.range(DateTime(today.year, today.month - 11), today, today),
  _ => AnalyticsPeriod.month(today, today),
};

/// What one widget reads: the scope, its currency (null is the user's
/// display currency) and its period.
typedef DashboardQuery = ({String scope, String? currency, String period});

/// The query of [widget] in [scope].
DashboardQuery dashboardQuery(String scope, DashboardWidget widget) => (
  scope: scope,
  currency: widget.settings?.currency,
  period: widget.settings?.period?.toJson() ?? 'month',
);

AnalyticsPeriod _period(Ref ref, DashboardQuery q) => dashboardPeriod(
  DashboardWidgetSettingsPeriod.fromJson(q.period),
  ref.watch(todayProvider),
);

/// `GET /v1/analytics/capital` of a widget.
final dashboardCapitalProvider = FutureProvider.family<Capital, DashboardQuery>(
  (ref, q) => ref
      .watch(apiTransportProvider)
      .call(
        (api) => api.analytics.getCapital(scope: q.scope, currency: q.currency),
      ),
  retry: noRetry,
);

/// `GET /v1/analytics/cash-flow` of a widget.
final dashboardCashFlowProvider =
    FutureProvider.family<CashFlow, DashboardQuery>((ref, q) {
      final period = _period(ref, q);
      return ref
          .watch(apiTransportProvider)
          .call(
            (api) => api.analytics.getCashFlow(
              scope: q.scope,
              currency: q.currency,
              from: period.from,
              to: period.to,
              interval: period.monthly
                  ? GetCashFlowInterval.month
                  : GetCashFlowInterval.week,
            ),
          );
    }, retry: noRetry);

/// `GET /v1/analytics/categories` of a widget.
final dashboardCategoriesProvider =
    FutureProvider.family<CategoryTotals, DashboardQuery>((ref, q) {
      final period = _period(ref, q);
      return ref
          .watch(apiTransportProvider)
          .call(
            (api) => api.analytics.getCategoryTotals(
              scope: q.scope,
              currency: q.currency,
              from: period.from,
              to: period.to,
            ),
          );
    }, retry: noRetry);

/// `GET /v1/analytics/capital/history` of a widget.
final dashboardCapitalHistoryProvider =
    FutureProvider.family<CapitalHistory, DashboardQuery>((ref, q) {
      final period = _period(ref, q);
      return ref
          .watch(apiTransportProvider)
          .call(
            (api) => api.analytics.getCapitalHistory(
              scope: q.scope,
              currency: q.currency,
              from: period.from,
              to: period.to,
              interval: period.monthly
                  ? GetCapitalHistoryInterval.month
                  : GetCapitalHistoryInterval.week,
            ),
          );
    }, retry: noRetry);

/// `GET /v1/analytics/fop-turnover` of a FOP profile as of today.
final dashboardFopTurnoverProvider = FutureProvider.family<FopTurnover, String>(
  (ref, profileId) {
    final today = AnalyticsPeriod.month(
      ref.watch(todayProvider),
      ref.watch(todayProvider),
    ).to;
    return ref
        .watch(apiTransportProvider)
        .call(
          (api) =>
              api.analytics.getFopTurnover(profileId: profileId, asOf: today),
        );
  },
  retry: noRetry,
);

/// Most unreconciled postings one widget counts; more read as «200+».
const dashboardUnreconciledLimit = 200;

/// The unreconciled postings of [scope] (DOM-43), counted up to
/// [dashboardUnreconciledLimit], and whether there are more.
final dashboardUnreconciledProvider =
    FutureProvider.family<({int count, bool more}), String>((ref, scope) async {
      final page = await ref
          .watch(apiTransportProvider)
          .call(
            (api) => api.links.listReconciliation(
              profileId: scope == 'all' ? null : scope,
              limit: dashboardUnreconciledLimit,
            ),
          );
      return (count: page.items.length, more: page.nextCursor != null);
    }, retry: noRetry);

/// Reads the dashboard and its widgets again.
void refreshDashboard(WidgetRef ref) {
  ref.invalidate(dashboardLayoutProvider);
  ref.invalidate(dashboardCatalogProvider);
  invalidateDashboardData(ref);
}

/// Reads the figures of every widget again after the ledger changed.
void invalidateDashboardData(WidgetRef ref) {
  ref.invalidate(dashboardCapitalProvider);
  ref.invalidate(dashboardCashFlowProvider);
  ref.invalidate(dashboardCategoriesProvider);
  ref.invalidate(dashboardCapitalHistoryProvider);
  ref.invalidate(dashboardFopTurnoverProvider);
  ref.invalidate(dashboardUnreconciledProvider);
}
