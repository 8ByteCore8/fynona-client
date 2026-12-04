import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../finance/connections.dart';
import '../finance/dashboard.dart';
import '../finance/finance.dart';
import '../finance/operations.dart';
import '../finance/overview.dart';
import '../l10n/gen/app_localizations.dart';
import '../shell/router.dart';
import 'account/account_widgets.dart';
import 'analytics_screen.dart';
import 'auth/auth_widgets.dart';
import 'operations_screen.dart';
import 'overview_screen.dart';
import 'profiles/profile_labels.dart';

const dashboardKey = ValueKey('dashboard');
const dashboardEditKey = ValueKey('dashboard-edit');
const dashboardDoneKey = ValueKey('dashboard-done');
const dashboardAddKey = ValueKey('dashboard-add');
const dashboardEmptyKey = ValueKey('dashboard-empty');
const dashboardRetryKey = ValueKey('dashboard-retry');
const dashboardEditListKey = ValueKey('dashboard-edit-list');

/// The widget at [index] of the scope's layout (unknown types included).
ValueKey<String> dashboardWidgetKey(int index) =>
    ValueKey('dashboard-widget-$index');

/// The edit row of the widget at [index] of the layout.
ValueKey<String> dashboardEditRowKey(int index) =>
    ValueKey('dashboard-row-$index');
ValueKey<String> dashboardMoveUpKey(int index) =>
    ValueKey('dashboard-up-$index');
ValueKey<String> dashboardMoveDownKey(int index) =>
    ValueKey('dashboard-down-$index');
ValueKey<String> dashboardRemoveKey(int index) =>
    ValueKey('dashboard-remove-$index');

/// A widget type in the add sheet.
ValueKey<String> dashboardCatalogKey(String type) =>
    ValueKey('dashboard-catalog-$type');

/// The «Відкрити» link of the widget at [index].
ValueKey<String> dashboardOpenKey(int index) =>
    ValueKey('dashboard-open-$index');

/// An operation row of the latest operations widget at [index].
ValueKey<String> dashboardOperationKey(int index, String id) =>
    ValueKey('dashboard-op-$index-$id');

/// A part of the portfolio structure widget at [index].
ValueKey<String> dashboardStructureKey(int index, int part) =>
    ValueKey('dashboard-structure-$index-$part');

/// The name of a widget type of the catalog.
String dashboardWidgetTitle(AppLocalizations l, String type) => switch (type) {
  'capital' => l.overviewCapital,
  'capital_trend' => l.analyticsCapitalTrend,
  'cash_flow' => l.analyticsCashFlow,
  'categories' => l.analyticsCategories,
  'latest_transactions' => l.overviewRecent,
  'fop_turnover' => l.analyticsFopTurnover,
  'portfolio_structure' => l.dashboardPortfolio,
  'unreconciled' => l.dashboardUnreconciled,
  'connections_status' => l.dashboardConnections,
  _ => type,
};

/// The widgets of the scope's dashboard under the V1 part of Огляд (CLI-23,
/// CLI-50), in the server's order; types this build does not draw are
/// skipped. The edit mode adds, removes and reorders widgets and saves the
/// whole layout against its version.
class DashboardSection extends ConsumerStatefulWidget {
  const DashboardSection({super.key});

  @override
  ConsumerState<DashboardSection> createState() => _DashboardSectionState();
}

class _DashboardSectionState extends ConsumerState<DashboardSection> {
  bool _editing = false;
  bool _saving = false;

  /// Saves [next], derived from the layout of version [etag].
  Future<void> _save(
    String scope,
    String? etag,
    List<DashboardWidget> next,
  ) async {
    if (!mounted) return;
    final l = AppLocalizations.of(context);
    setState(() => _saving = true);
    try {
      final saved = await ref
          .read(dashboardLayoutProvider(scope).notifier)
          .save(next, etag: etag);
      if (!saved && mounted) showNotice(context, l.dashboardConflict);
    } on Object catch (e) {
      if (mounted) showNotice(context, problemText(l, e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final scope = ref.watch(dashboardScopeProvider);
    final layout = ref.watch(dashboardLayoutProvider(scope));
    // The last layout read stays shown when a reload fails (offline).
    final widgets = layout.value?.value.widgets;
    final Widget body;
    if (widgets == null) {
      body = switch (layout) {
        AsyncError(:final error) => Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: FynonaTokens.spaceContentInset,
          ),
          child: Row(
            children: [
              Expanded(child: AuthMessage(problemText(l, error), error: true)),
              TextButton(
                key: dashboardRetryKey,
                onPressed: () => ref.invalidate(dashboardLayoutProvider(scope)),
                child: Text(l.commonRetry),
              ),
            ],
          ),
        ),
        AsyncData() => const SizedBox.shrink(),
        _ => const Padding(
          padding: EdgeInsetsDirectional.all(FynonaTokens.space16),
          child: Center(child: CircularProgressIndicator()),
        ),
      };
    } else if (_editing) {
      // The widgets and the version they belong to travel together, so a
      // change made from a layout replaced meanwhile is refused (412).
      final etag = layout.value?.etag;
      body = _EditList(
        widgets: widgets,
        saving: _saving,
        onChanged: (next) => _save(scope, etag, next),
      );
    } else {
      final shown = [
        for (var i = 0; i < widgets.length; i++)
          if (isKnownDashboardWidget(widgets[i].type)) i,
      ];
      body = shown.isEmpty
          ? Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: FynonaTokens.spaceContentInset,
                vertical: FynonaTokens.space8,
              ),
              child: Text(
                l.dashboardEmpty,
                key: dashboardEmptyKey,
                style: FynonaTypography.body.copyWith(
                  color: c.contentSecondary,
                ),
              ),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final i in shown)
                  DashboardTile(
                    key: dashboardWidgetKey(i),
                    index: i,
                    scope: scope,
                    widget: widgets[i],
                  ),
              ],
            );
    }
    return Column(
      key: dashboardKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(
            start: FynonaTokens.spaceContentInset,
            end: FynonaTokens.space8,
            top: FynonaTokens.space16,
          ),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    l.dashboardWidgets,
                    style: FynonaTypography.sectionTitle.copyWith(
                      color: c.contentPrimary,
                    ),
                  ),
                ),
              ),
              if (widgets != null)
                _editing
                    ? IconButton(
                        key: dashboardDoneKey,
                        tooltip: l.dashboardDone,
                        icon: const Icon(Icons.check_rounded),
                        onPressed: () => setState(() => _editing = false),
                      )
                    : IconButton(
                        key: dashboardEditKey,
                        tooltip: l.dashboardEdit,
                        icon: const Icon(Icons.tune_rounded),
                        onPressed: () => setState(() => _editing = true),
                      ),
            ],
          ),
        ),
        body,
      ],
    );
  }
}

/// The edit mode: the drawn widgets of the layout with drag handles, move
/// up and down and remove actions, and the way to add a widget. A type this
/// build does not draw keeps its place in what is saved.
class _EditList extends ConsumerWidget {
  const _EditList({
    required this.widgets,
    required this.saving,
    required this.onChanged,
  });

  final List<DashboardWidget> widgets;
  final bool saving;

  /// Saves a layout derived from [widgets] with the version they came
  /// with, also when the add sheet returns after a reload.
  final ValueChanged<List<DashboardWidget>> onChanged;

  /// The layout with the drawn widgets in [order] and every other one in
  /// its slot.
  List<DashboardWidget> _withShown(
    List<int> slots,
    List<DashboardWidget> order,
  ) {
    final next = [...widgets];
    for (var j = 0; j < slots.length; j++) {
      next[slots[j]] = order[j];
    }
    return next;
  }

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final types = ref.read(dashboardAddableProvider);
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: FynonaTokens.spaceContentInset,
                ),
                child: Semantics(
                  header: true,
                  child: Text(
                    l.dashboardAdd,
                    style: FynonaTypography.sectionTitle.copyWith(
                      color: context.fynonaColors.contentPrimary,
                    ),
                  ),
                ),
              ),
              for (final type in types)
                ListTile(
                  key: dashboardCatalogKey(type),
                  title: Text(dashboardWidgetTitle(l, type)),
                  onTap: () => Navigator.pop(context, type),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) {
      onChanged([...widgets, DashboardWidget(type: picked)]);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    // Read the catalog while editing, so the add sheet opens at once.
    final addable = ref.watch(dashboardAddableProvider);
    final slots = [
      for (var i = 0; i < widgets.length; i++)
        if (isKnownDashboardWidget(widgets[i].type)) i,
    ];
    final shown = [for (final i in slots) widgets[i]];
    void move(int from, int to) {
      final order = [...shown];
      order.insert(to, order.removeAt(from));
      onChanged(_withShown(slots, order));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ReorderableListView.builder(
          key: dashboardEditListKey,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          buildDefaultDragHandles: false,
          itemCount: shown.length,
          onReorderItem: (from, to) {
            if (!saving) move(from, to);
          },
          itemBuilder: (context, j) {
            final name = dashboardWidgetTitle(l, shown[j].type);
            final i = slots[j];
            return Padding(
              key: dashboardEditRowKey(i),
              padding: const EdgeInsetsDirectional.only(
                start: FynonaTokens.space8,
                end: FynonaTokens.space8,
              ),
              child: Row(
                children: [
                  ReorderableDragStartListener(
                    index: j,
                    enabled: !saving,
                    child: Padding(
                      padding: const EdgeInsetsDirectional.all(
                        FynonaTokens.space8,
                      ),
                      child: Icon(
                        Icons.drag_indicator_rounded,
                        color: c.contentSecondary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      name,
                      style: FynonaTypography.rowTitle.copyWith(
                        color: c.contentPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    key: dashboardMoveUpKey(i),
                    tooltip: l.dashboardMoveUp(name),
                    icon: const Icon(Icons.arrow_upward_rounded),
                    onPressed: saving || j == 0 ? null : () => move(j, j - 1),
                  ),
                  IconButton(
                    key: dashboardMoveDownKey(i),
                    tooltip: l.dashboardMoveDown(name),
                    icon: const Icon(Icons.arrow_downward_rounded),
                    onPressed: saving || j == shown.length - 1
                        ? null
                        : () => move(j, j + 1),
                  ),
                  IconButton(
                    key: dashboardRemoveKey(i),
                    tooltip: l.dashboardRemove(name),
                    icon: const Icon(Icons.remove_circle_outline_rounded),
                    onPressed: saving
                        ? null
                        : () => onChanged([...widgets]..removeAt(i)),
                  ),
                ],
              ),
            );
          },
        ),
        Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: FynonaTokens.space8,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: dashboardAddKey,
              icon: const Icon(Icons.add_rounded),
              label: Text(l.dashboardAdd),
              onPressed: saving || addable.isEmpty
                  ? null
                  : () => _add(context, ref),
            ),
          ),
        ),
      ],
    );
  }
}

/// One drawn widget: its block with the states every read shares and a
/// screen-reader summary of what it shows.
class DashboardTile extends ConsumerWidget {
  const DashboardTile({
    super.key,
    required this.index,
    required this.scope,
    required this.widget,
  });

  /// The widget's place in the layout.
  final int index;
  final String scope;
  final DashboardWidget widget;

  String _periodTitle(AppLocalizations l, String title) =>
      l.dashboardTitlePeriod(title, switch (widget.settings?.period) {
        DashboardWidgetSettingsPeriodKnown(
          value: DashboardWidgetSettingsPeriodValue.quarter,
        ) =>
          l.dashboardPeriodQuarter,
        DashboardWidgetSettingsPeriodKnown(
          value: DashboardWidgetSettingsPeriodValue.year,
        ) =>
          l.dashboardPeriodYear,
        _ => l.dashboardPeriodMonth,
      });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final q = dashboardQuery(scope, widget);
    final name = 'dashboard-$index';
    final title = dashboardWidgetTitle(l, widget.type);
    final body = FynonaTypography.body.copyWith(color: c.contentPrimary);

    Widget section<T>(
      String title,
      AsyncValue<T> value,
      VoidCallback onRetry,
      String? Function(T value) summary,
      Widget Function(T value) content,
    ) {
      final text = value.hasValue ? summary(value.requireValue) : null;
      return Semantics(
        container: true,
        explicitChildNodes: true,
        label: text == null ? title : l.dashboardWidgetLabel(title, text),
        child: AnalyticsSection<T>(
          name: name,
          title: title,
          value: value,
          onRetry: onRetry,
          content: content,
        ),
      );
    }

    Widget open(String path) => Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton(
        key: dashboardOpenKey(index),
        onPressed: () => context.go(path),
        child: Text(l.dashboardOpen),
      ),
    );

    // The capital of the switcher's scope in the display currency is the
    // one the top of Огляд already reads.
    AsyncValue<Capital?> capital() => q.currency == null
        ? ref.watch(capitalProvider)
        : ref.watch(dashboardCapitalProvider(q));
    void retryCapital() => q.currency == null
        ? refreshOverview(ref)
        : ref.invalidate(dashboardCapitalProvider(q));

    switch (widget.type) {
      case 'capital':
        return section<Capital?>(
          title,
          capital(),
          retryCapital,
          (capital) => capital == null ? null : formatMoney(capital.total),
          (capital) => capital == null
              ? const SizedBox.shrink()
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formatMoney(capital.total),
                      style: FynonaTypography.rowTitle.copyWith(
                        color: c.contentPrimary,
                      ),
                    ),
                    if (capital.items.length > 1)
                      Text(
                        capital.items.map(formatMoney).join(' · '),
                        style: body,
                      ),
                    Text(
                      l.overviewRatesDate(formatDay(context, capital.date)),
                      style: FynonaTypography.caption.copyWith(
                        color: c.contentSecondary,
                      ),
                    ),
                  ],
                ),
        );
      case 'capital_trend':
        final provider = dashboardCapitalHistoryProvider(q);
        return section<CapitalHistory>(
          _periodTitle(l, title),
          ref.watch(provider),
          () => ref.invalidate(provider),
          (h) => h.points.isEmpty
              ? null
              : l.analyticsCapitalLast(formatMoney(h.points.last.total)),
          (h) => CapitalTrendView(history: h),
        );
      case 'cash_flow':
        final provider = dashboardCashFlowProvider(q);
        return section<CashFlow>(
          _periodTitle(l, title),
          ref.watch(provider),
          () => ref.invalidate(provider),
          (f) => l.analyticsFlowSummary(
            formatMoney(f.total.inflow),
            formatMoney(f.total.outflow),
            formatMoney(f.total.net),
          ),
          (f) => CashFlowView(flow: f),
        );
      case 'categories':
        final provider = dashboardCategoriesProvider(q);
        return section<CategoryTotals>(
          _periodTitle(l, title),
          ref.watch(provider),
          () => ref.invalidate(provider),
          (t) {
            final ids = {for (final x in t.items) x.categoryId};
            final top = [
              for (final x in t.items)
                if (!ids.contains(x.parentId) &&
                    x.total.outflow.amount.unscaledValue != BigInt.zero)
                  x,
            ];
            if (top.isEmpty) return null;
            top.sort(
              (a, b) => b.total.outflow.amount.unscaledValue.compareTo(
                a.total.outflow.amount.unscaledValue,
              ),
            );
            return l.dashboardCategoriesSummary(
              top.first.name,
              formatMoney(top.first.total.outflow),
            );
          },
          (t) => CategoriesView(totals: t),
        );
      case 'latest_transactions':
        final accounts = {
          for (final a
              in ref.watch(allAccountsProvider).value ?? const <Account>[])
            a.id: a.name,
        };
        final categories = {
          for (final cat
              in ref.watch(categoriesProvider).value ?? const <Category>[])
            cat.id: cat.name,
        };
        return section<List<Transaction>>(
          title,
          ref.watch(recentOperationsProvider),
          () => ref.invalidate(recentOperationsProvider),
          (list) => l.dashboardRecentSummary('${list.length}'),
          (list) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (list.isEmpty)
                Text(
                  l.operationsEmpty,
                  style: body.copyWith(color: c.contentSecondary),
                ),
              for (final t in list)
                OperationRow(
                  key: dashboardOperationKey(index, t.id),
                  operation: t,
                  accountName: accounts[t.accountId],
                  categoryName: categories[t.categoryId],
                  onTap: () => context.go(operationPath(t.id)),
                ),
              open(operationsPath),
            ],
          ),
        );
      case 'fop_turnover':
        // FOP turnover applies to one FOP profile only (the server's
        // catalog); nothing to show for «all profiles».
        if (scope == 'all') return const SizedBox.shrink();
        final provider = dashboardFopTurnoverProvider(scope);
        final profile = ref
            .watch(financeProfilesProvider)
            .value
            ?.where((p) => p.id == scope)
            .firstOrNull;
        return section<FopTurnover>(
          title,
          ref.watch(provider),
          () => ref.invalidate(provider),
          (t) => t.percent == null ? null : l.analyticsPercent('${t.percent}'),
          (t) => FopTurnoverView(name: profile?.name ?? '', turnover: t),
        );
      case 'portfolio_structure':
        return section<Capital?>(
          title,
          capital(),
          retryCapital,
          (capital) => capital == null ? null : formatMoney(capital.total),
          (capital) => capital == null
              ? const SizedBox.shrink()
              : CapitalStructure(
                  capital: capital,
                  sliceKey: (part) => dashboardStructureKey(index, part),
                ),
        );
      case 'unreconciled':
        final provider = dashboardUnreconciledProvider(scope);
        String text(({int count, bool more}) u) => u.count == 0
            ? l.dashboardUnreconciledNone
            : l.dashboardUnreconciledCount(
                u.more ? '${u.count}+' : '${u.count}',
              );
        return section<({int count, bool more})>(
          title,
          ref.watch(provider),
          () => ref.invalidate(provider),
          text,
          (u) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text(u), style: body),
              open(reconciliationPath),
            ],
          ),
        );
      case 'connections_status':
        String text(List<Connection> list) {
          if (list.isEmpty) return l.dashboardConnectionsNone;
          var active = 0;
          var attention = 0;
          for (final x in list) {
            switch (x.status) {
              case ConnectionStatusKnown(value: ConnectionStatusValue.active):
                active++;
              case ConnectionStatusKnown(value: ConnectionStatusValue.disabled):
                break;
              default:
                attention++;
            }
          }
          return l.dashboardConnectionsSummary('$active', '$attention');
        }
        return section<List<Connection>>(
          title,
          ref.watch(connectionsProvider),
          () => ref.invalidate(connectionsProvider),
          text,
          (list) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(text(list), style: body),
              open(connectionsPath),
            ],
          ),
        );
    }
    return const SizedBox.shrink();
  }
}
