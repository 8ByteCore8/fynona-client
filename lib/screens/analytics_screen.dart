import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../finance/analytics.dart';
import '../finance/finance.dart';
import '../finance/operations.dart';
import '../l10n/gen/app_localizations.dart';
import '../shell/profile_switcher.dart';
import '../shell/router.dart';
import 'auth/auth_widgets.dart';
import 'profiles/profile_labels.dart';

const analyticsListKey = ValueKey('analytics-list');
const analyticsHeaderKey = ValueKey('analytics-header');
const analyticsPeriodKey = ValueKey('analytics-period');
const analyticsPrevKey = ValueKey('analytics-prev');
const analyticsNextKey = ValueKey('analytics-next');
const analyticsCurrencyKey = ValueKey('analytics-currency');
const analyticsReportKey = ValueKey('analytics-report');
const analyticsCashFlowKey = ValueKey('analytics-cash-flow');
const analyticsFlowSummaryKey = ValueKey('analytics-flow-summary');
const analyticsCategoriesKey = ValueKey('analytics-categories');
const analyticsCapitalKey = ValueKey('analytics-capital');
const analyticsFopKey = ValueKey('analytics-fop');
const analyticsExpenseKey = ValueKey('analytics-expense');
const analyticsIncomeKey = ValueKey('analytics-income');
const analyticsColumnsKey = ValueKey('analytics-columns');

ValueKey<String> analyticsCurrencyOptionKey(String? code) =>
    ValueKey('analytics-currency-${code ?? 'default'}');
ValueKey<String> analyticsEmptyKey(String section) =>
    ValueKey('analytics-empty-$section');
ValueKey<String> analyticsPartialKey(String section) =>
    ValueKey('analytics-partial-$section');
ValueKey<String> analyticsRetryKey(String section) =>
    ValueKey('analytics-retry-$section');
ValueKey<String> flowBucketKey(int i) => ValueKey('analytics-bucket-$i');
ValueKey<String> capitalPointKey(int i) => ValueKey('analytics-point-$i');
ValueKey<String> categoryRowKey(String id) =>
    ValueKey('analytics-category-$id');
ValueKey<String> fopTurnoverKey(String profileId) =>
    ValueKey('analytics-fop-$profileId');

/// Missing rates or prices named in a partial notice before the rest is
/// only counted.
const _listedMissing = 4;

/// Widest one column of Аналітика grows.
const _maxColumnWidth = 720.0;

/// Аналітика (CLI-51): the cash flow, the categories, the capital trend and,
/// for FOP profiles, the turnover against the group limit, all for the
/// profile context of the switcher (CLI-11), a period (the current month by
/// default) and a display currency. Every figure is the server's (CLI-1):
/// amounts are shown as sent and only size the charts. Wide windows show
/// the categories beside the charts.
class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sizeClass = WindowSizeClass.of(MediaQuery.sizeOf(context).width);
    final wide = !sizeClass.usesBottomBar;
    final charts = const [_CashFlow(), _CapitalTrend(), _FopTurnover()];
    final Widget body = sizeClass.index >= WindowSizeClass.expanded.index
        ? Row(
            key: analyticsColumnsKey,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Column(children: charts)),
              const Expanded(child: _Categories()),
            ],
          )
        : Align(
            alignment: AlignmentDirectional.topStart,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: _maxColumnWidth),
              child: Column(
                children: [charts[0], const _Categories(), ...charts.skip(1)],
              ),
            ),
          );
    return RefreshIndicator(
      onRefresh: () async {
        refreshAnalytics(ref);
        await ref.read(cashFlowProvider.future).catchError((Object _) => null);
      },
      child: CustomScrollView(
        key: analyticsListKey,
        slivers: [
          FynonaSliverHeader(
            surfaceKey: analyticsHeaderKey,
            wide: wide,
            title: const ProfileSwitcher(),
            summary: const _PeriodRow(),
          ),
          SliverToBoxAdapter(child: body),
          SliverPadding(
            padding: EdgeInsetsDirectional.only(
              bottom:
                  MediaQuery.paddingOf(context).bottom + FynonaTokens.space24,
            ),
          ),
        ],
      ),
    );
  }
}

/// A month in the app's language, e.g. «листопад 2026».
String _monthName(BuildContext context, DateTime month) =>
    DateFormat.yMMMM(Localizations.localeOf(context).toLanguageTag())
        .format(month);

/// The period as a title: the month, or the first and last day.
String periodLabel(BuildContext context, AnalyticsPeriod period) => period.month
    ? _monthName(context, period.start)
    : '${formatDay(context, period.from)} – ${formatDay(context, period.to)}';

/// The one compact row of the header: the previous and next month around
/// the period (a tap on it picks a custom range), the display currency and,
/// for one profile, its report on Операції (owner Q2).
class _PeriodRow extends ConsumerWidget {
  const _PeriodRow();

  Future<void> _pickRange(BuildContext context, WidgetRef ref) async {
    final period = ref.read(analyticsPeriodProvider);
    final today = ref.read(todayProvider);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: today,
      initialDateRange: DateTimeRange(start: period.start, end: period.end),
    );
    if (picked == null) return;
    ref
        .read(analyticsPeriodProvider.notifier)
        .set(AnalyticsPeriod.range(picked.start, picked.end, today));
  }

  void _openReport(BuildContext context, WidgetRef ref) {
    final period = ref.read(analyticsPeriodProvider);
    ref
        .read(operationFilterProvider.notifier)
        .set(OperationFilter(from: period.from, to: period.to));
    context.go(operationsPath);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final period = ref.watch(analyticsPeriodProvider);
    final today = ref.watch(todayProvider);
    final currency = ref.watch(displayCurrencyProvider);
    final profile = ref.watch(selectedProfileProvider);
    final notifier = ref.read(analyticsPeriodProvider.notifier);
    final label = periodLabel(context, period);
    return Row(
      children: [
        IconButton(
          key: analyticsPrevKey,
          tooltip: l.analyticsPrevMonth,
          visualDensity: VisualDensity.compact,
          padding: EdgeInsetsDirectional.zero,
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: () => notifier.shiftMonth(-1),
        ),
        Expanded(
          child: Semantics(
            button: true,
            label: l.analyticsPeriodLabel(label),
            excludeSemantics: true,
            child: InkWell(
              key: analyticsPeriodKey,
              onTap: () => _pickRange(context, ref),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: FynonaTypography.headerLabel.copyWith(
                  color: c.contentPrimary,
                ),
              ),
            ),
          ),
        ),
        IconButton(
          key: analyticsNextKey,
          tooltip: l.analyticsNextMonth,
          visualDensity: VisualDensity.compact,
          padding: EdgeInsetsDirectional.zero,
          icon: const Icon(Icons.chevron_right_rounded),
          onPressed: period.hasNext(today)
              ? () => notifier.shiftMonth(1)
              : null,
        ),
        PopupMenuButton<String>(
          key: analyticsCurrencyKey,
          tooltip: l.analyticsCurrency,
          initialValue: currency ?? '',
          onSelected: (code) => ref
              .read(displayCurrencyProvider.notifier)
              .set(code.isEmpty ? null : code),
          itemBuilder: (context) => [
            PopupMenuItem(
              key: analyticsCurrencyOptionKey(null),
              value: '',
              child: Text(l.analyticsCurrencyDefault),
            ),
            for (final code in manualCurrencies)
              PopupMenuItem(
                key: analyticsCurrencyOptionKey(code),
                value: code,
                child: Text(code),
              ),
          ],
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: FynonaTokens.space8,
            ),
            child: Text(
              currency ?? l.analyticsCurrencyDefault,
              style: FynonaTypography.headerLabel.copyWith(
                color: c.contentSecondary,
              ),
            ),
          ),
        ),
        if (profile != null)
          IconButton(
            key: analyticsReportKey,
            tooltip: l.analyticsProfileReport,
            visualDensity: VisualDensity.compact,
            padding: EdgeInsetsDirectional.zero,
            icon: const Icon(Icons.receipt_long_rounded),
            onPressed: () => _openReport(context, ref),
          ),
      ],
    );
  }
}

/// A titled block of Аналітика with the states every read shares: a
/// spinner while it loads, the failure with a retry, else [content].
class AnalyticsSection<T> extends StatelessWidget {
  const AnalyticsSection({
    super.key,
    required this.name,
    required this.title,
    required this.value,
    required this.onRetry,
    required this.content,
  });

  final String name;
  final String title;
  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(T value) content;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final Widget body = switch (value) {
      AsyncData(:final value) => content(value),
      AsyncError(:final error) => Row(
        children: [
          Expanded(child: AuthMessage(problemText(l, error), error: true)),
          TextButton(
            key: analyticsRetryKey(name),
            onPressed: onRetry,
            child: Text(l.commonRetry),
          ),
        ],
      ),
      _ => const Padding(
        padding: EdgeInsetsDirectional.all(FynonaTokens.space8),
        child: Center(child: CircularProgressIndicator()),
      ),
    };
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: FynonaTokens.spaceContentInset,
        end: FynonaTokens.spaceContentInset,
        top: FynonaTokens.space16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: FynonaTypography.sectionTitle.copyWith(
                color: c.contentPrimary,
              ),
            ),
          ),
          const SizedBox(height: FynonaTokens.space8),
          body,
        ],
      ),
    );
  }
}

/// The text of an empty period, so no zero pretends to be data.
class _Empty extends StatelessWidget {
  const _Empty({required this.name, required this.text});

  final String name;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.symmetric(
      vertical: FynonaTokens.space8,
    ),
    child: Text(
      text,
      key: analyticsEmptyKey(name),
      style: FynonaTypography.body.copyWith(
        color: context.fynonaColors.contentSecondary,
      ),
    ),
  );
}

/// [items] joined, the first few named and the rest counted.
String _shortList(AppLocalizations l, List<String> items) {
  final distinct = items.toSet().toList();
  if (distinct.length <= _listedMissing) return distinct.join(', ');
  return l.analyticsListMore(
    distinct.take(_listedMissing).join(', '),
    '${distinct.length - _listedMissing}',
  );
}

/// The non-blocking note of a `partial` answer (DOM-61): which rates and
/// prices were missing on which dates, so the figures above are read as
/// incomplete.
class PartialNotice extends StatelessWidget {
  const PartialNotice({
    super.key,
    this.rates = const [],
    this.prices = const [],
  });

  final List<MissingRate> rates;
  final List<MissingPrice> prices;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final lines = [
      if (rates.isNotEmpty)
        l.analyticsPartialRates(
          _shortList(l, [
            for (final r in rates)
              '${r.currency.value} ${formatDay(context, r.date)}',
          ]),
        ),
      if (prices.isNotEmpty)
        l.analyticsPartialPrices(
          _shortList(l, [
            for (final p in prices)
              '${p.commodity.value} ${formatDay(context, p.date)}',
          ]),
        ),
    ];
    return Container(
      margin: const EdgeInsetsDirectional.only(top: FynonaTokens.space8),
      padding: const EdgeInsetsDirectional.all(FynonaTokens.space8),
      decoration: BoxDecoration(
        color: c.statusWarningContainer,
        borderRadius: BorderRadius.circular(FynonaTokens.radiusSmall),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            size: FynonaTokens.sizeIconSm,
            color: c.statusWarning,
          ),
          const SizedBox(width: FynonaTokens.space8),
          Expanded(
            child: Text(
              lines.join('\n'),
              style: FynonaTypography.caption.copyWith(color: c.contentPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

/// The size of [money] for a chart: its unscaled digits. All figures of one
/// answer share the display currency's scale, so this only draws (CLI-1).
int _weight(Money money) => money.amount.unscaledValue.toInt();

bool _isZero(Money money) => money.amount.unscaledValue == BigInt.zero;

/// A bucket's short axis label and its full name for a screen reader.
(String, String) _bucketNames(
  BuildContext context,
  String from,
  String to,
  bool monthly,
) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  final start = DateTime.parse(from);
  if (monthly) {
    return (DateFormat.MMM(locale).format(start), _monthName(context, start));
  }
  return (
    DateFormat.Md(locale).format(start),
    '${formatDay(context, from)} – ${formatDay(context, to)}',
  );
}

class _CashFlow extends ConsumerWidget {
  const _CashFlow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return AnalyticsSection<CashFlow?>(
      key: analyticsCashFlowKey,
      name: 'cash-flow',
      title: l.analyticsCashFlow,
      value: ref.watch(cashFlowProvider),
      onRetry: () => ref.invalidate(cashFlowProvider),
      content: (flow) =>
          flow == null ? const SizedBox.shrink() : CashFlowView(flow: flow),
    );
  }
}

/// The cash flow of one answer: the summary, the bars per bucket, the
/// inter-profile part and a partial notice.
class CashFlowView extends StatelessWidget {
  const CashFlowView({super.key, required this.flow});

  final CashFlow flow;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final total = flow.total;
    final empty = flow.buckets.every(
      (b) => _isZero(b.inflow) && _isZero(b.outflow),
    );
    final monthly = flow.interval == CashFlowInterval.month;
    final interIn = total.interProfileIn;
    final interOut = total.interProfileOut;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (empty)
          _Empty(name: 'cash-flow', text: l.analyticsEmpty)
        else ...[
          Text(
            l.analyticsFlowSummary(
              formatMoney(total.inflow),
              formatMoney(total.outflow),
              formatMoney(total.net),
            ),
            key: analyticsFlowSummaryKey,
            style: FynonaTypography.body.copyWith(color: c.contentPrimary),
          ),
          const SizedBox(height: FynonaTokens.space8),
          FlowBars(
            bucketKey: flowBucketKey,
            buckets: [
              for (final b in flow.buckets)
                () {
                  final (short, full) = _bucketNames(
                    context,
                    b.from,
                    b.to,
                    monthly,
                  );
                  return FlowBucket(
                    label: short,
                    inflow: _weight(b.inflow),
                    outflow: _weight(b.outflow),
                    net: _weight(b.net),
                    semanticsLabel: l.analyticsBucketLabel(
                      full,
                      formatMoney(b.inflow),
                      formatMoney(b.outflow),
                      formatMoney(b.net),
                    ),
                  );
                }(),
            ],
          ),
        ],
        if (interIn != null &&
            interOut != null &&
            !(_isZero(interIn) && _isZero(interOut)))
          Padding(
            padding: const EdgeInsetsDirectional.only(top: FynonaTokens.space8),
            child: Text(
              l.analyticsInterProfile(
                formatMoney(interIn),
                formatMoney(interOut),
              ),
              style: FynonaTypography.caption.copyWith(
                color: c.contentSecondary,
              ),
            ),
          ),
        if (flow.partial)
          PartialNotice(
            key: analyticsPartialKey('cash-flow'),
            rates: flow.missingRates,
          ),
      ],
    );
  }
}

class _CapitalTrend extends ConsumerWidget {
  const _CapitalTrend();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return AnalyticsSection<CapitalHistory?>(
      key: analyticsCapitalKey,
      name: 'capital',
      title: l.analyticsCapitalTrend,
      value: ref.watch(capitalHistoryProvider),
      onRetry: () => ref.invalidate(capitalHistoryProvider),
      content: (history) => history == null
          ? const SizedBox.shrink()
          : CapitalTrendView(history: history),
    );
  }
}

/// The capital trend of one answer: the last total, the line and a
/// partial notice.
class CapitalTrendView extends StatelessWidget {
  const CapitalTrendView({super.key, required this.history});

  final CapitalHistory history;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final monthly = history.interval == CapitalHistoryInterval.month;
    final points = history.points;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (points.isEmpty)
          _Empty(name: 'capital', text: l.analyticsCapitalEmpty)
        else ...[
          Text(
            l.analyticsCapitalLast(formatMoney(points.last.total)),
            style: FynonaTypography.body.copyWith(color: c.contentPrimary),
          ),
          const SizedBox(height: FynonaTokens.space8),
          TrendLine(
            pointKey: capitalPointKey,
            points: [
              for (final p in points)
                TrendPoint(
                  label: _bucketNames(context, p.date, p.date, monthly).$1,
                  weight: _weight(p.total),
                  semanticsLabel: l.analyticsPointLabel(
                    formatDay(context, p.date),
                    formatMoney(p.total),
                  ),
                ),
            ],
          ),
        ],
        if (history.partial)
          PartialNotice(
            key: analyticsPartialKey('capital'),
            rates: history.missingRates,
            prices: history.missingPrices,
          ),
      ],
    );
  }
}

/// Income or expense per category as a tree: the top level first, a parent
/// opens to its children (DOM-30). The figures are the server's `total`
/// (own plus subcategories, exact).
class _Categories extends ConsumerStatefulWidget {
  const _Categories();

  @override
  ConsumerState<_Categories> createState() => _CategoriesState();
}

class _CategoriesState extends ConsumerState<_Categories> {
  // Above the section's spinner, so a reload keeps the user's choice.
  final _choice = CategoriesChoice();

  @override
  void dispose() {
    _choice.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AnalyticsSection<CategoryTotals?>(
      key: analyticsCategoriesKey,
      name: 'categories',
      title: l.analyticsCategories,
      value: ref.watch(categoryTotalsProvider),
      onRetry: () => ref.invalidate(categoryTotalsProvider),
      content: (totals) => totals == null
          ? const SizedBox.shrink()
          : CategoriesView(totals: totals, choice: _choice),
    );
  }
}

/// The user's choice in a category tree: income or expense and the opened
/// parents. Kept by a widget above the loading branch, it survives a reload
/// of the totals.
class CategoriesChoice extends ChangeNotifier {
  bool _income = false;
  final _open = <String>{};

  bool get income => _income;
  bool isOpen(String id) => _open.contains(id);

  set income(bool value) {
    if (_income == value) return;
    _income = value;
    notifyListeners();
  }

  void toggle(String id) {
    if (!_open.remove(id)) _open.add(id);
    notifyListeners();
  }
}

/// The category tree of one answer with the expense and income switch;
/// the choice is [choice] when given, else its own.
class CategoriesView extends StatefulWidget {
  const CategoriesView({super.key, required this.totals, this.choice});

  final CategoryTotals totals;
  final CategoriesChoice? choice;

  @override
  State<CategoriesView> createState() => _CategoriesViewState();
}

class _CategoriesViewState extends State<CategoriesView> {
  CategoriesChoice? _own;

  CategoriesChoice get _choice =>
      widget.choice ?? (_own ??= CategoriesChoice());

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: _choice, builder: _tree);

  Widget _tree(BuildContext context, Widget? _) {
    final l = AppLocalizations.of(context);
    final totals = widget.totals;
    final choice = _choice;
    final income = choice.income;
    Money figure(CategoryTotal t) => income ? t.total.inflow : t.total.outflow;
    final shown = [
      for (final t in totals.items)
        if (!_isZero(figure(t))) t,
    ];
    final ids = {for (final t in shown) t.categoryId};
    final children = <String?, List<CategoryTotal>>{};
    for (final t in shown) {
      final parent = ids.contains(t.parentId) ? t.parentId : null;
      (children[parent] ??= []).add(t);
    }
    final visible = <(CategoryTotal, int)>[];
    void walk(String? parent, int depth) {
      for (final t in children[parent] ?? const <CategoryTotal>[]) {
        visible.add((t, depth));
        if (choice.isOpen(t.categoryId)) walk(t.categoryId, depth + 1);
      }
    }

    walk(null, 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: FynonaTokens.space8,
          children: [
            ChoiceChip(
              key: analyticsExpenseKey,
              label: Text(l.analyticsExpense),
              selected: !income,
              onSelected: (_) => choice.income = false,
            ),
            ChoiceChip(
              key: analyticsIncomeKey,
              label: Text(l.analyticsIncome),
              selected: income,
              onSelected: (_) => choice.income = true,
            ),
          ],
        ),
        const SizedBox(height: FynonaTokens.space8),
        if (visible.isEmpty)
          _Empty(name: 'categories', text: l.analyticsEmpty)
        else
          CategoryBars(
            rowKey: (i) => categoryRowKey(visible[i].$1.categoryId),
            rows: [
              for (final (t, depth) in visible)
                CategoryBar(
                  label: t.name,
                  value: formatMoney(figure(t)),
                  weight: _weight(figure(t)),
                  depth: depth,
                  expandable: children.containsKey(t.categoryId),
                  expanded: choice.isOpen(t.categoryId),
                  semanticsLabel: l.analyticsCategoryLabel(
                    t.name,
                    formatMoney(figure(t)),
                  ),
                ),
            ],
            onToggle: (i) => choice.toggle(visible[i].$1.categoryId),
          ),
        if (totals.partial)
          PartialNotice(
            key: analyticsPartialKey('categories'),
            rates: totals.missingRates,
          ),
      ],
    );
  }
}

/// The FOP turnover of each FOP profile in the context against its group
/// limit (DOM-5), for the year of the period's end; nothing for other
/// profiles.
class _FopTurnover extends ConsumerWidget {
  const _FopTurnover();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final profiles = ref.watch(fopScopeProvider).value ?? const [];
    if (profiles.isEmpty) return const SizedBox.shrink();
    return Column(
      key: analyticsFopKey,
      children: [
        for (final p in profiles)
          AnalyticsSection<FopTurnover>(
            key: fopTurnoverKey(p.id),
            name: 'fop-${p.id}',
            title: l.analyticsFopTurnover,
            value: ref.watch(fopTurnoverProvider(p.id)),
            onRetry: () => ref.invalidate(fopTurnoverProvider(p.id)),
            content: (t) => FopTurnoverView(name: p.name, turnover: t),
          ),
      ],
    );
  }
}

/// The turnover of the FOP profile [name] against its group limit.
class FopTurnoverView extends StatelessWidget {
  const FopTurnoverView({
    super.key,
    required this.name,
    required this.turnover,
  });

  final String name;
  final FopTurnover turnover;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final t = turnover;
    final limit = t.limit;
    final percent = t.percent;
    final regime = t.regime;
    final Widget body;
    if (limit == null || percent == null || regime == null) {
      body = Text(switch (t.reason) {
        FopTurnoverReason.notFop => l.analyticsFopNotFop(name),
        FopTurnoverReason.noLimit => l.analyticsFopNoLimit(name),
        FopTurnoverReason.noLimitVersion => l.analyticsFopNoLimitVersion(name),
        _ => l.analyticsFopNoRegime(name),
      }, style: FynonaTypography.body.copyWith(color: c.contentSecondary));
    } else {
      final state = switch (t.status) {
        FopTurnoverStatus.exceeded => LimitState.exceeded,
        FopTurnoverStatus.warning => LimitState.warning,
        _ => LimitState.ok,
      };
      final stateText = switch (state) {
        LimitState.ok => l.analyticsFopOk,
        LimitState.warning => l.analyticsFopWarning,
        LimitState.exceeded => l.analyticsFopExceeded,
      };
      final revenue = formatMoney(t.revenue);
      final limitText = formatMoney(limit.annualLimit);
      final regimeText = regimeLabel(l, regime);
      body = LimitProgress(
        title: l.analyticsFopTitle(name, regimeText),
        value: l.analyticsPercent('$percent'),
        // `percent` has two decimals (contract), so its digits are
        // hundredths of a percent: basis points.
        basisPoints: percent.unscaledValue.toInt(),
        state: state,
        detail: [
          l.analyticsFopDetail(revenue, limitText),
          if (state != LimitState.ok) stateText,
        ].join(' · '),
        semanticsLabel: l.analyticsFopLabel(
          name,
          regimeText,
          revenue,
          limitText,
          '$percent',
          stateText,
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        body,
        if (t.partial)
          PartialNotice(
            key: analyticsPartialKey('fop-${t.profileId}'),
            rates: t.missingRates,
          ),
      ],
    );
  }
}
