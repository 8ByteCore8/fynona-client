import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../finance/dashboard.dart';
import '../finance/operations.dart';
import '../finance/overview.dart';
import '../l10n/gen/app_localizations.dart';
import '../shell/profile_switcher.dart';
import '../shell/router.dart';
import 'auth/auth_widgets.dart';
import 'dashboard_view.dart';
import 'investments/investment_labels.dart';
import 'operations_screen.dart';
import 'profiles/profile_labels.dart';

/// Key of the Огляд scroll view.
const overviewListKey = ValueKey('overview-list');

/// Key of the capital block (the large balance).
const overviewCapitalKey = ValueKey('overview-capital');

/// Key of the capital amount text.
const overviewTotalKey = ValueKey('overview-total');

/// Key of the «no rates» note shown instead of a total.
const overviewRatesNoteKey = ValueKey('overview-rates-note');

/// Key of the holdings part of the total and of the unpriced note.
const overviewHoldingsKey = ValueKey('overview-holdings');
const overviewUnpricedKey = ValueKey('overview-unpriced');

/// Key of the structure of assets block.
const overviewStructureKey = ValueKey('overview-structure');

/// The row of one part of the structure of assets, by index.
ValueKey<String> structureRowKey(int index) =>
    ValueKey('overview-structure-$index');

const overviewRetryKey = ValueKey('overview-retry');
const overviewAllOperationsKey = ValueKey('overview-all-operations');
const overviewRecentEmptyKey = ValueKey('overview-recent-empty');

/// The row of one account balance in the «no rates» view.
ValueKey<String> overviewBalanceKey(String accountId) =>
    ValueKey('overview-balance-$accountId');

/// The row of one recent operation.
ValueKey<String> recentOperationKey(String id) => ValueKey('recent-$id');

/// Widest the Огляд content grows on large windows.
const _maxContentWidth = 720.0;

/// Огляд, layout V1 (CLI-23): the capital of the selected profile context in
/// the display currency, as the server computed it, with the latest
/// operations under it. Without rates the server's balance of every account
/// is shown in its own currency with a note; the client never converts
/// (CLI-1).
class OverviewScreen extends ConsumerWidget {
  const OverviewScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wide = !WindowSizeClass.of(MediaQuery.sizeOf(context).width)
        .usesBottomBar;
    return RefreshIndicator(
      onRefresh: () async {
        refreshOverview(ref);
        refreshDashboard(ref);
        await ref.read(capitalProvider.future).catchError((Object _) => null);
      },
      child: CustomScrollView(
        key: overviewListKey,
        slivers: [
          FynonaSliverHeader(wide: wide, title: const ProfileSwitcher()),
          SliverToBoxAdapter(
            child: Align(
              alignment: AlignmentDirectional.topStart,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _maxContentWidth),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Capital(),
                    _Structure(),
                    _Recent(),
                    DashboardSection(),
                  ],
                ),
              ),
            ),
          ),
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

class _Capital extends ConsumerWidget {
  const _Capital();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final caption = FynonaTypography.caption.copyWith(
      color: c.contentSecondary,
    );
    final capital = ref.watch(capitalProvider);
    final Widget body = switch (capital) {
      AsyncData(value: final value?) => _Total(capital: value),
      AsyncData() => const SizedBox.shrink(),
      AsyncError(:final error) when isRatesUnavailable(error) =>
        const _NoRates(),
      AsyncError(:final error) => Row(
        children: [
          Expanded(child: AuthMessage(problemText(l, error), error: true)),
          TextButton(
            key: overviewRetryKey,
            onPressed: () => refreshOverview(ref),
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
      key: overviewCapitalKey,
      padding: const EdgeInsetsDirectional.only(
        start: FynonaTokens.spaceContentInset,
        end: FynonaTokens.spaceContentInset,
        top: FynonaTokens.space16,
        bottom: FynonaTokens.space8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.overviewCapital, style: caption),
          const SizedBox(height: FynonaTokens.space4),
          body,
        ],
      ),
    );
  }
}

/// The total, the per-currency sums it was built from when there are
/// several, and the date of the rates.
class _Total extends StatelessWidget {
  const _Total({required this.capital});

  final Capital capital;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final caption = FynonaTypography.caption.copyWith(
      color: c.contentSecondary,
    );
    final total = formatMoney(capital.total);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: l.overviewCapitalLabel(total),
          excludeSemantics: true,
          child: Text(
            total,
            key: overviewTotalKey,
            style: FynonaTypography.hero.copyWith(color: c.contentPrimary),
          ),
        ),
        if (capital.items.length > 1)
          Text(capital.items.map(formatMoney).join(' · '), style: caption),
        if (capital.holdingsTotal.amount.unscaledValue != BigInt.zero)
          Text(
            l.overviewHoldingsPart(formatMoney(capital.holdingsTotal)),
            key: overviewHoldingsKey,
            style: caption,
          ),
        if (capital.unpriced > 0)
          Text(
            l.overviewUnpriced(capital.unpriced),
            key: overviewUnpricedKey,
            style: caption.copyWith(color: c.statusWarning),
          ),
        Text(
          l.overviewRatesDate(formatDay(context, capital.date)),
          style: caption,
        ),
      ],
    );
  }
}

/// «Структура активів» (CLI-51): money and each instrument class of the
/// capital, with their share, when the context holds instruments. The parts
/// are the server's `money_total` and `classes`, which add up to the total
/// exactly (DOM-63); their amounts at the currency's scale only size the bar
/// and the rounded share.
class _Structure extends ConsumerWidget {
  const _Structure();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final capital = ref.watch(capitalProvider).value;
    if (capital == null ||
        (capital.holdingsTotal.amount.unscaledValue == BigInt.zero &&
            capital.unpriced == 0)) {
      return const SizedBox.shrink();
    }
    return Padding(
      key: overviewStructureKey,
      padding: const EdgeInsetsDirectional.only(
        start: FynonaTokens.spaceContentInset,
        end: FynonaTokens.spaceContentInset,
        bottom: FynonaTokens.space16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              l.overviewStructure,
              style: FynonaTypography.sectionTitle.copyWith(
                color: c.contentPrimary,
              ),
            ),
          ),
          const SizedBox(height: FynonaTokens.space8),
          CapitalStructure(capital: capital, sliceKey: structureRowKey),
        ],
      ),
    );
  }
}

/// The money part and each instrument class of [capital] with their share
/// (CLI-51), as the server split the total.
class CapitalStructure extends StatelessWidget {
  const CapitalStructure({
    super.key,
    required this.capital,
    required this.sliceKey,
  });

  final Capital capital;
  final Key Function(int index) sliceKey;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final parts = <(String, Money)>[
      (l.assetsMoney, capital.moneyTotal),
      for (final part in capital.classes)
        (instrumentClassLabel(l, part.class2), part.total),
    ];
    return Allocation(
      sliceKey: sliceKey,
      slices: [
        for (final (label, money) in parts)
          AllocationSlice(
            label: label,
            value: formatMoney(money),
            weight: money.amount.unscaledValue.toInt(),
          ),
      ],
      shareText: l.overviewShare,
      semanticsOf: (slice, percent) =>
          l.overviewStructureLabel(slice.label, slice.value, percent),
    );
  }
}

/// No rates now: the server's balance of each account in its own currency
/// and an honest note, with a retry.
class _NoRates extends ConsumerWidget {
  const _NoRates();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final balances = ref.watch(accountBalancesProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l.overviewRatesUnavailable,
                key: overviewRatesNoteKey,
                style: FynonaTypography.body.copyWith(color: c.contentPrimary),
              ),
            ),
            TextButton(
              key: overviewRetryKey,
              onPressed: () => refreshOverview(ref),
              child: Text(l.commonRetry),
            ),
          ],
        ),
        switch (balances) {
          AsyncData(:final value) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (account, money) in value)
                MergeSemantics(
                  key: overviewBalanceKey(account.id),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      vertical: FynonaTokens.space2,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            account.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: FynonaTypography.body.copyWith(
                              color: c.contentSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: FynonaTokens.spaceRowGap),
                        Text(
                          money.isEmpty
                              ? l.operationNoValue
                              : money.map(formatMoney).join(' · '),
                          style: FynonaTypography.rowTitle.copyWith(
                            color: c.contentPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          AsyncError(:final error) => AuthMessage(
            problemText(l, error),
            error: true,
          ),
          _ => const LinearProgressIndicator(),
        },
      ],
    );
  }
}

/// «Останні операції»: the newest operations of the context and the way to
/// all of them.
class _Recent extends ConsumerWidget {
  const _Recent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final accounts = {
      for (final a in ref.watch(allAccountsProvider).value ?? const <Account>[])
        a.id: a.name,
    };
    final categories = {
      for (final cat
          in ref.watch(categoriesProvider).value ?? const <Category>[])
        cat.id: cat.name,
    };
    final recent = ref.watch(recentOperationsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(
            start: FynonaTokens.spaceContentInset,
            end: FynonaTokens.space8,
          ),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    l.overviewRecent,
                    style: FynonaTypography.sectionTitle.copyWith(
                      color: c.contentPrimary,
                    ),
                  ),
                ),
              ),
              TextButton(
                key: overviewAllOperationsKey,
                onPressed: () => context.go(operationsPath),
                child: Text(l.overviewAllOperations),
              ),
            ],
          ),
        ),
        ...switch (recent) {
          AsyncData(:final value) when value.isEmpty => [
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: FynonaTokens.spaceContentInset,
                vertical: FynonaTokens.space8,
              ),
              child: Text(
                l.operationsEmpty,
                key: overviewRecentEmptyKey,
                style: FynonaTypography.body.copyWith(
                  color: c.contentSecondary,
                ),
              ),
            ),
          ],
          AsyncData(:final value) => [
            for (final t in value)
              OperationRow(
                key: recentOperationKey(t.id),
                operation: t,
                accountName: accounts[t.accountId],
                categoryName: categories[t.categoryId],
                onTap: () => context.go(operationPath(t.id)),
              ),
          ],
          AsyncError(:final error) => [
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: FynonaTokens.spaceContentInset,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: AuthMessage(problemText(l, error), error: true),
                  ),
                  TextButton(
                    onPressed: () => ref.invalidate(recentOperationsProvider),
                    child: Text(l.commonRetry),
                  ),
                ],
              ),
            ),
          ],
          _ => [
            const Padding(
              padding: EdgeInsetsDirectional.all(FynonaTokens.space16),
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
        },
      ],
    );
  }
}
