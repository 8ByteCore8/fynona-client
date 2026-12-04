import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../finance/analytics.dart';
import '../finance/operations.dart';
import '../finance/overview.dart';
import '../l10n/gen/app_localizations.dart';
import '../shell/profile_switcher.dart';
import '../shell/router.dart';
import 'analytics_screen.dart' show PartialNotice;
import 'auth/auth_widgets.dart';
import 'exports_screen.dart' show openNewExport;
import 'operations/operation_detail.dart';
import 'operations/operation_dialogs.dart';
import 'operations/operation_labels.dart';
import 'profiles/profile_labels.dart';

/// Key of the Операції header surface (work-zone tests measure it).
const operationsHeaderKey = ValueKey('operations-header');

/// Key of the Операції scroll view.
const operationsListKey = ValueKey('operations-list');

const operationsFilterKey = ValueKey('operations-filter');
const operationCreateKey = ValueKey('operation-create');
const operationImportKey = ValueKey('operation-import');
const operationExportKey = ValueKey('operation-export');
const operationsMasterKey = ValueKey('operations-master');
const operationsEmptyKey = ValueKey('operations-empty');
const operationsRetryKey = ValueKey('operations-retry');
const operationsTotalsKey = ValueKey('operations-totals');
const operationsTotalsPartialKey = ValueKey('operations-totals-partial');

ValueKey<String> operationTileKey(String id) => ValueKey('operation-$id');
ValueKey<String> operationDayKey(String day) => ValueKey('operation-day-$day');

/// Rows left below the last built one when the next page is asked for.
const _prefetchRows = 15;

/// Операції (CLI-20…CLI-22): a collapsing header with the profile switcher
/// and one row of filters, then the operations of the profile context by
/// local date, read page by page. Wider windows show the chosen operation
/// beside the list (CLI-13).
class OperationsScreen extends ConsumerStatefulWidget {
  const OperationsScreen({super.key});

  @override
  ConsumerState<OperationsScreen> createState() => _OperationsScreenState();
}

class _OperationsScreenState extends ConsumerState<OperationsScreen> {
  /// The operation in the detail pane of a wide window.
  String? _selected;

  void _open(String id, bool wide) {
    if (wide) {
      setState(() => _selected = id);
    } else {
      context.go(operationPath(id));
    }
  }

  Future<void> _create(bool wide) async {
    final created = await showOperationEditor(context);
    if (created == null || !mounted) return;
    ref.read(operationsProvider.notifier).reload();
    refreshOverview(ref);
    refreshAnalytics(ref);
    if (wide) setState(() => _selected = created.id);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = context.fynonaColors;
    final sizeClass = WindowSizeClass.of(MediaQuery.sizeOf(context).width);
    final wide = !sizeClass.usesBottomBar;
    final list = _OperationsList(
      wide: wide,
      selected: wide ? _selected : null,
      onOpen: (id) => _open(id, wide),
      onCreate: () => _create(wide),
    );
    if (!wide) return list;
    final selected = _selected;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          key: operationsMasterKey,
          width: sizeClass == WindowSizeClass.medium
              ? FynonaTokens.sizeMasterPaneMedium
              : FynonaTokens.sizeMasterPane,
          child: list,
        ),
        const VerticalDivider(width: 1),
        Expanded(
          child: selected == null
              ? Center(
                  child: Text(
                    l.operationsSelectHint,
                    style: FynonaTypography.body.copyWith(
                      color: colors.contentSecondary,
                    ),
                  ),
                )
              : ListView(
                  key: operationDetailKey,
                  padding: const EdgeInsetsDirectional.only(
                    bottom: FynonaTokens.space24,
                  ),
                  children: [
                    OperationDetails(
                      key: ValueKey(selected),
                      id: selected,
                      onDeleted: () => setState(() => _selected = null),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

/// A day header or an operation in the list.
typedef _Entry = ({String? day, Transaction? operation});

class _OperationsList extends ConsumerWidget {
  const _OperationsList({
    required this.wide,
    required this.selected,
    required this.onOpen,
    required this.onCreate,
  });

  final bool wide;
  final String? selected;
  final ValueChanged<String> onOpen;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(operationsProvider);
    final accounts = {
      for (final a in ref.watch(allAccountsProvider).value ?? const <Account>[])
        a.id: a.name,
    };
    final categories = {
      for (final c in ref.watch(categoriesProvider).value ?? const <Category>[])
        c.id: c.name,
    };
    final entries = <_Entry>[];
    String? day;
    for (final t in page.items) {
      if (t.localDate != day) {
        day = t.localDate;
        entries.add((day: day, operation: null));
      }
      entries.add((day: null, operation: t));
    }
    void loadMore() {
      if (!page.loading && page.hasMore && page.error == null) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => ref.read(operationsProvider.notifier).loadMore(),
        );
      }
    }

    return CustomScrollView(
      key: operationsListKey,
      slivers: [
        FynonaSliverHeader(
          surfaceKey: operationsHeaderKey,
          wide: wide,
          title: const ProfileSwitcher(),
          summary: _FilterRow(onCreate: onCreate),
        ),
        const SliverToBoxAdapter(child: _TotalsBar()),
        SliverList.builder(
          itemCount: entries.length + 1,
          itemBuilder: (context, i) {
            if (i >= entries.length - _prefetchRows) loadMore();
            if (i == entries.length) return _Footer(page: page);
            final (:day, :operation) = entries[i];
            if (operation == null) return _DayHeader(day: day!);
            return OperationRow(
              key: operationTileKey(operation.id),
              operation: operation,
              accountName: accounts[operation.accountId],
              categoryName: categories[operation.categoryId],
              selected: operation.id == selected,
              onTap: () => onOpen(operation.id),
            );
          },
        ),
        SliverPadding(
          padding: EdgeInsetsDirectional.only(
            bottom: MediaQuery.paddingOf(context).bottom,
          ),
        ),
      ],
    );
  }
}

/// The one compact row above the list: the filters (opening the sheet with
/// all of them) and a new manual operation (CLI-21).
class _FilterRow extends ConsumerWidget {
  const _FilterRow({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final count = ref.watch(operationFilterProvider).count;
    final style = FynonaTypography.headerLabel.copyWith(
      color: count == 0 ? c.contentSecondary : c.contentPrimary,
    );
    return Row(
      children: [
        Expanded(
          child: Semantics(
            button: true,
            child: InkWell(
              key: operationsFilterKey,
              onTap: () => showOperationFilterSheet(context),
              child: Row(
                children: [
                  Icon(
                    Icons.filter_list_rounded,
                    size: FynonaTokens.sizeAvatarIcon,
                    color: style.color,
                  ),
                  const SizedBox(width: FynonaTokens.space4),
                  Flexible(
                    child: Text(
                      count == 0
                          ? l.operationsFilterNone
                          : l.operationsFilterCount(count),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: style,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        IconButton(
          key: operationExportKey,
          tooltip: l.exportAction,
          visualDensity: VisualDensity.compact,
          padding: EdgeInsetsDirectional.zero,
          icon: const Icon(Icons.download_rounded),
          onPressed: () => openNewExport(context, ref),
        ),
        IconButton(
          key: operationImportKey,
          tooltip: l.importTitle,
          visualDensity: VisualDensity.compact,
          padding: EdgeInsetsDirectional.zero,
          icon: const Icon(Icons.upload_file_rounded),
          onPressed: () => context.go(importPath),
        ),
        IconButton(
          key: operationCreateKey,
          tooltip: l.operationCreate,
          visualDensity: VisualDensity.compact,
          padding: EdgeInsetsDirectional.zero,
          icon: const Icon(Icons.add_rounded),
          onPressed: onCreate,
        ),
      ],
    );
  }
}

/// The totals of what the filters select, over all pages, as the server
/// summed them (API-32; with a profile and a period this is the profile
/// report, owner Q2): the count and, per currency, money in, money out and
/// the net; with several currencies also all of them in the display
/// currency. It scrolls with the list, so the work zone stays the list's
/// (CLI-20…CLI-22). Nothing while it loads, fails or selects nothing: the
/// list itself says so.
class _TotalsBar extends ConsumerWidget {
  const _TotalsBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final totals = ref.watch(transactionTotalsProvider).value;
    if (totals == null || totals.count == 0) return const SizedBox.shrink();
    final caption = FynonaTypography.caption.copyWith(
      color: c.contentSecondary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final display = totals.display;
    final lines = [
      for (final t in totals.items)
        l.operationsTotalsLine(
          t.currency.value,
          '${t.inflow}',
          '${t.outflow}',
          '${t.net}',
        ),
      if (totals.items.length > 1)
        l.operationsTotalsDisplay(
          formatMoney(display.inflow),
          formatMoney(display.outflow),
          formatMoney(display.net),
        ),
    ];
    return Padding(
      key: operationsTotalsKey,
      padding: const EdgeInsetsDirectional.only(
        start: FynonaTokens.spaceGutter + FynonaTokens.spaceRowInline,
        end: FynonaTokens.spaceGutter + FynonaTokens.spaceRowInline,
        top: FynonaTokens.space8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.operationsTotalsCount(totals.count),
            style: FynonaTypography.rowTitle.copyWith(color: c.contentPrimary),
          ),
          for (final line in lines) Text(line, style: caption),
          if (totals.partial && totals.items.length > 1)
            PartialNotice(
              key: operationsTotalsPartialKey,
              rates: totals.missingRates,
            ),
        ],
      ),
    );
  }
}

class _DayHeader extends StatelessWidget {
  const _DayHeader({required this.day});

  final String day;

  @override
  Widget build(BuildContext context) => Padding(
    key: operationDayKey(day),
    padding: const EdgeInsetsDirectional.only(
      start: FynonaTokens.spaceGutter + FynonaTokens.spaceRowInline,
      end: FynonaTokens.spaceGutter + FynonaTokens.spaceRowInline,
      top: FynonaTokens.space16,
      bottom: FynonaTokens.space4,
    ),
    child: Semantics(
      header: true,
      child: Text(
        formatDay(context, day),
        style: FynonaTypography.caption.copyWith(
          color: context.fynonaColors.contentSecondary,
        ),
      ),
    ),
  );
}

/// Under the last row: a spinner while a page loads, the failure with a
/// retry, or the empty text.
class _Footer extends ConsumerWidget {
  const _Footer({required this.page});

  final OperationsPage page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final error = page.error;
    final Widget child;
    if (error != null) {
      child = Row(
        children: [
          Expanded(child: AuthMessage(problemText(l, error), error: true)),
          TextButton(
            key: operationsRetryKey,
            onPressed: ref.read(operationsProvider.notifier).loadMore,
            child: Text(l.commonRetry),
          ),
        ],
      );
    } else if (page.hasMore) {
      child = const Center(child: CircularProgressIndicator());
    } else if (page.items.isEmpty) {
      child = Text(
        key: operationsEmptyKey,
        l.operationsEmpty,
        textAlign: TextAlign.center,
        style: FynonaTypography.body.copyWith(
          color: context.fynonaColors.contentSecondary,
        ),
      );
    } else {
      return const SizedBox(height: FynonaTokens.space24);
    }
    return Padding(
      padding: const EdgeInsetsDirectional.all(FynonaTokens.space16),
      child: child,
    );
  }
}

/// One operation in a list: the kind, the title, category and account, and
/// the signed amount exactly as the server sent it (CLI-1). Read as one node.
class OperationRow extends StatelessWidget {
  const OperationRow({
    super.key,
    required this.operation,
    required this.accountName,
    required this.categoryName,
    required this.onTap,
    this.selected = false,
  });

  final Transaction operation;
  final String? accountName;
  final String? categoryName;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final subtitle = [
      ?categoryName,
      ?accountName,
      if (operation.status == OperationStatus.pending) l.operationPending,
    ].join(' · ');
    final amount = Text(
      formatMoney(operation.amount),
      style: FynonaTypography.rowTitle.copyWith(
        color: amountColor(c, operation.amount),
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    // Large text puts the amount under the title instead of beside it, so
    // nothing is cut (CLI-41).
    final stacked =
        MediaQuery.textScalerOf(context).scale(1) >
        FynonaTokens.textScaleMaxHeader;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: selected,
        child: Material(
          color: selected ? c.surfaceContainerHigh : Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal:
                    FynonaTokens.spaceGutter + FynonaTokens.spaceRowInline,
                vertical: FynonaTokens.spaceRowBlock,
              ),
              child: Row(
                children: [
                  Container(
                    width: FynonaTokens.sizeAvatar,
                    height: FynonaTokens.sizeAvatar,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: c.surfaceContainerHigh,
                    ),
                    child: Icon(
                      operationKindIcon(operation.kind),
                      size: FynonaTokens.sizeAvatarIcon,
                      color: c.contentSecondary,
                    ),
                  ),
                  const SizedBox(width: FynonaTokens.spaceRowGap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          operationTitle(
                            l,
                            operation,
                            categoryName: categoryName,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: FynonaTypography.rowTitle.copyWith(
                            color: c.contentPrimary,
                          ),
                        ),
                        if (stacked) amount,
                        if (subtitle.isNotEmpty)
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FynonaTypography.caption.copyWith(
                              color: c.contentSecondary,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (!stacked) ...[
                    const SizedBox(width: FynonaTokens.spaceRowGap),
                    amount,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
