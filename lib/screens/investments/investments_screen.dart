import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../finance/connections.dart' show offersInvestmentConnectors;
import '../../finance/finance.dart';
import '../../finance/investments.dart';
import '../../finance/operations.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shell/router.dart';
import '../account/account_widgets.dart';
import '../auth/auth_widgets.dart';
import '../connections/connections_screen.dart' show connectFlow;
import '../profiles/profile_labels.dart';
import 'discovered_assets.dart';
import 'investment_dialogs.dart';
import 'investment_labels.dart';
import 'portfolio_screen.dart';

/// Key of the Інвестиції scroll view.
const investmentsListKey = ValueKey('investments-list');
const investmentsHeaderKey = ValueKey('investments-header');
const investmentsEmptyKey = ValueKey('investments-empty');
const investmentsMasterKey = ValueKey('investments-master');
const investmentsDetailKey = ValueKey('investments-detail');
const investmentsAddOperationKey = ValueKey('investments-add-operation');
const investmentsConnectedKey = ValueKey('investments-connected');
const investmentsHoldingsEmptyKey = ValueKey('investments-holdings-empty');
const investmentsConnectKey = ValueKey('investments-connect');
const investmentsConnectHintKey = ValueKey('investments-connect-hint');
const reconciliationKey = ValueKey('reconciliation');

ValueKey<String> custodyAccountKey(String id) => ValueKey('custody-$id');
ValueKey<String> holdingKey(String accountId, String commodity) =>
    ValueKey('holding-$accountId-$commodity');
ValueKey<String> unpricedKey(String commodity) =>
    ValueKey('unpriced-$commodity');
ValueKey<String> reconRowKey(String accountId, String commodity) =>
    ValueKey('recon-$accountId-$commodity');
ValueKey<String> reconMismatchKey(String accountId, String commodity) =>
    ValueKey('recon-mismatch-$accountId-$commodity');
ValueKey<String> provisionalQuantityKey(String accountId, String commodity) =>
    ValueKey('provisional-$accountId-$commodity');
ValueKey<String> lotKey(String operationId) => ValueKey('lot-$operationId');
ValueKey<String> saleKey(String operationId) => ValueKey('sale-$operationId');
ValueKey<String> oversoldKey(String operationId) =>
    ValueKey('oversold-$operationId');
ValueKey<String> priceRowKey(String instrumentId, int index) =>
    ValueKey('price-$instrumentId-$index');
ValueKey<String> addPriceKey(String instrumentId) =>
    ValueKey('add-price-$instrumentId');

/// The open custody accounts of investment profiles (DOM-4), by profile.
final custodyAccountsProvider = FutureProvider<List<(FinanceProfile, Account)>>(
  (ref) async {
    final profiles = await ref.watch(financeProfilesProvider.future);
    final accounts = await ref.watch(allAccountsProvider.future);
    return [
      for (final p in profiles)
        if (!p.archived && p.template == ProfileTemplate.investment)
          for (final a in accounts)
            if (a.profileId == p.id && !a.archived && isCustody(a)) (p, a),
    ];
  },
);

/// Ще → Інвестиції (CLI-12): the custody accounts of the investment
/// profiles, each with its holdings, lots and prices. A compact window opens
/// an account on its own screen; wider ones show the list and the chosen
/// account side by side (CLI-13).
class InvestmentsScreen extends ConsumerStatefulWidget {
  const InvestmentsScreen({super.key});

  @override
  ConsumerState<InvestmentsScreen> createState() => _InvestmentsScreenState();
}

class _InvestmentsScreenState extends ConsumerState<InvestmentsScreen> {
  /// The account, or with [_portfolio] the investment profile, in the
  /// detail pane of a wide window.
  String? _selected;
  bool _portfolio = false;

  void _open(String id, bool wide) {
    if (wide) {
      setState(() {
        _selected = id;
        _portfolio = false;
      });
    } else {
      context.go(custodyAccountPath(id));
    }
  }

  void _openPortfolio(String profileId, bool wide) {
    if (wide) {
      setState(() {
        _selected = profileId;
        _portfolio = true;
      });
    } else {
      context.go(portfolioPath(profileId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = context.fynonaColors;
    final sizeClass = WindowSizeClass.of(MediaQuery.sizeOf(context).width);
    final wide = !sizeClass.usesBottomBar;
    final selected = _selected;
    final list = _AccountList(
      wide: wide,
      selected: wide && !_portfolio ? selected : null,
      selectedPortfolio: wide && _portfolio ? selected : null,
      onOpen: (id) => _open(id, wide),
      onOpenPortfolio: (id) => _openPortfolio(id, wide),
    );
    return Material(
      type: MaterialType.transparency,
      child: !wide
          ? list
          : Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  key: investmentsMasterKey,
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
                            l.investmentsSelectHint,
                            style: FynonaTypography.body.copyWith(
                              color: colors.contentSecondary,
                            ),
                          ),
                        )
                      : ListView(
                          key: investmentsDetailKey,
                          padding: const EdgeInsetsDirectional.only(
                            bottom: FynonaTokens.space24,
                          ),
                          children: [
                            if (_portfolio)
                              PortfolioDetails(
                                key: ValueKey('portfolio-$selected'),
                                id: selected,
                              )
                            else
                              CustodyAccountDetails(
                                key: ValueKey(selected),
                                id: selected,
                              ),
                          ],
                        ),
                ),
              ],
            ),
    );
  }
}

class _AccountList extends ConsumerWidget {
  const _AccountList({
    required this.wide,
    required this.selected,
    required this.selectedPortfolio,
    required this.onOpen,
    required this.onOpenPortfolio,
  });

  final bool wide;
  final String? selected;
  final String? selectedPortfolio;
  final ValueChanged<String> onOpen;
  final ValueChanged<String> onOpenPortfolio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final accounts = ref.watch(custodyAccountsProvider);
    final connectable = offersInvestmentConnectors(
      profiles: ref.watch(financeProfilesProvider).value ?? const [],
      selected: ref.watch(selectedProfileProvider),
    );
    return CustomScrollView(
      key: investmentsListKey,
      slivers: [
        FynonaSliverHeader(
          surfaceKey: investmentsHeaderKey,
          wide: wide,
          title: Row(
            children: [
              BackButton(onPressed: () => context.go(morePath)),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    l.moreInvestments,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: FynonaTypography.title.copyWith(
                      color: c.contentPrimary,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SliverList.list(
          children: [
            if (connectable)
              ListTile(
                key: investmentsConnectKey,
                leading: const Icon(Icons.add_link_rounded),
                title: Text(l.investmentsConnect),
                onTap: () async {
                  final connection = await connectFlow(
                    context,
                    ref,
                    investmentOnly: true,
                  );
                  if (connection != null) refreshInvestments(ref);
                },
              )
            else
              SectionBody(
                key: investmentsConnectHintKey,
                child: Text(l.investmentsConnectHint),
              ),
            for (final profile
                in ref.watch(financeProfilesProvider).value ??
                    const <FinanceProfile>[])
              if (!profile.archived &&
                  profile.template == ProfileTemplate.investment)
                ListTile(
                  key: portfolioTileKey(profile.id),
                  leading: const Icon(Icons.donut_large_rounded),
                  title: Text(l.portfolioOf(profile.name)),
                  subtitle: Text(l.portfolioSubtitle),
                  selected: profile.id == selectedPortfolio,
                  onTap: () => onOpenPortfolio(profile.id),
                ),
            switch (accounts) {
              AsyncData(:final value) when value.isEmpty => SectionBody(
                key: investmentsEmptyKey,
                child: Text(l.investmentsEmpty),
              ),
              AsyncData(:final value) => Column(
                children: [
                  for (final (profile, account) in value)
                    ListTile(
                      key: custodyAccountKey(account.id),
                      leading: Icon(kindIcon(account.kind)),
                      title: Text(account.name),
                      subtitle: Text(
                        [profile.name, kindLabel(l, account.kind)].join(' · '),
                      ),
                      selected: account.id == selected,
                      onTap: () => onOpen(account.id),
                    ),
                ],
              ),
              AsyncError(:final error) => SectionBody(
                child: Row(
                  children: [
                    Expanded(
                      child: AuthMessage(problemText(l, error), error: true),
                    ),
                    TextButton(
                      onPressed: () {
                        ref.invalidate(financeProfilesProvider);
                        ref.invalidate(allAccountsProvider);
                      },
                      child: Text(l.commonRetry),
                    ),
                  ],
                ),
              ),
              _ => const Padding(
                padding: EdgeInsetsDirectional.all(FynonaTokens.space16),
                child: Center(child: CircularProgressIndicator()),
              ),
            },
          ],
        ),
        SliverPadding(
          padding: EdgeInsetsDirectional.only(
            bottom: MediaQuery.paddingOf(context).bottom + FynonaTokens.space24,
          ),
        ),
      ],
    );
  }
}

/// One custody account on its own screen (compact windows).
class CustodyAccountScreen extends ConsumerWidget {
  const CustodyAccountScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final account = ref
        .watch(allAccountsProvider)
        .value
        ?.where((a) => a.id == id)
        .firstOrNull;
    return SettingsPage(
      title: account?.name ?? l.moreInvestments,
      children: [CustodyAccountDetails(id: id)],
    );
  }
}

/// A custody account: the way to add a manual operation (manual accounts
/// only, DOM-16) and its holdings as the server valued them; a connected
/// wallet also shows the tokens its syncs found (INT-6).
class CustodyAccountDetails extends ConsumerWidget {
  const CustodyAccountDetails({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final account = ref
        .watch(allAccountsProvider)
        .value
        ?.where((a) => a.id == id)
        .firstOrNull;
    if (account == null) {
      return const Padding(
        padding: EdgeInsetsDirectional.all(FynonaTokens.space16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    final instruments = {
      for (final i
          in ref.watch(instrumentsProvider).value ?? const <Instrument>[])
        i.id: i,
    };
    final holdings = ref.watch(
      holdingsProvider((profile: null, currency: null)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isManual(account))
          ListTile(
            key: investmentsAddOperationKey,
            leading: const Icon(Icons.add_rounded),
            title: Text(l.investmentsAddOperation),
            onTap: () async {
              final booked = await showInvestmentOperationDialog(
                context,
                account: account,
              );
              if (booked != null) refreshInvestments(ref);
            },
          )
        else
          SectionBody(
            key: investmentsConnectedKey,
            child: Text(
              l.investmentsConnected,
              style: FynonaTypography.body.copyWith(color: c.contentSecondary),
            ),
          ),
        SectionTitle(l.investmentsHoldings),
        switch (holdings) {
          AsyncData(:final value) => _Holdings(
            items: [
              for (final h in value.items)
                if (h.accountId == id) h,
            ],
            instruments: instruments,
            estimated: account.kind == AccountKind.wallet,
          ),
          AsyncError(:final error) => SectionBody(
            child: Row(
              children: [
                Expanded(
                  child: AuthMessage(problemText(l, error), error: true),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(holdingsProvider),
                  child: Text(l.commonRetry),
                ),
              ],
            ),
          ),
          _ => const Padding(
            padding: EdgeInsetsDirectional.all(FynonaTokens.space16),
            child: Center(child: CircularProgressIndicator()),
          ),
        },
        if (!isManual(account) && account.kind == AccountKind.wallet)
          DiscoveredAssets(account: id),
        if (!isManual(account))
          if (holdings.value case final value?)
            _Reconciliation(
              items: [
                for (final h in value.items)
                  if (h.accountId == id) h,
              ],
              instruments: instruments,
            ),
      ],
    );
  }
}

/// The book quantity of each commodity of a connected custody account next
/// to the quantity its source (a broker statement, the chain) last
/// reported, when, and the difference; a non-zero one is highlighted with
/// what usually causes it (INT-5, INT-6).
class _Reconciliation extends StatelessWidget {
  const _Reconciliation({required this.items, required this.instruments});

  final List<Holding> items;
  final Map<String, Instrument> instruments;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final body = FynonaTypography.body.copyWith(color: c.contentPrimary);
    final caption = FynonaTypography.caption.copyWith(
      color: c.contentSecondary,
    );
    return Column(
      key: reconciliationKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l.reconTitle),
        if (items.isEmpty)
          SectionBody(child: Text(l.reconNoReport, style: caption)),
        for (final h in items)
          MergeSemantics(
            key: reconRowKey(h.accountId, h.commodity),
            child: SectionBody(
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  vertical: FynonaTokens.space4,
                ),
                child: _reconLines(context, l, c, h, body, caption),
              ),
            ),
          ),
      ],
    );
  }

  Widget _reconLines(
    BuildContext context,
    AppLocalizations l,
    FynonaColors c,
    Holding h,
    TextStyle body,
    TextStyle caption,
  ) {
    final name = holdingName(instruments[h.instrumentId], h.commodity);
    final reported = h.reportedQuantity;
    final difference = h.difference;
    final reportedAt = h.reportedAt;
    if (reported == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name, style: body),
          Text(
            l.investmentsQuantity('${h.quantity} ${h.commodity}'),
            style: caption,
          ),
          Text(l.reconNoReport, style: caption),
        ],
      );
    }
    final mismatch =
        difference != null && difference.unscaledValue != BigInt.zero;
    final provisional = h.provisionalQuantity;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, style: body),
        Text(l.reconRow('${h.quantity}', '$reported'), style: caption),
        if (provisional != null)
          Text(
            l.reconProvisional('$provisional ${h.commodity}'),
            style: caption,
          ),
        if (reportedAt != null)
          Text(
            l.reconReportedAt(formatDateTime(context, reportedAt)),
            style: caption,
          ),
        if (!mismatch)
          Text(l.reconMatch, style: caption)
        else
          Padding(
            key: reconMismatchKey(h.accountId, h.commodity),
            padding: const EdgeInsetsDirectional.only(top: FynonaTokens.space2),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.statusWarningContainer,
                borderRadius: BorderRadius.circular(FynonaTokens.radiusTag),
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.all(FynonaTokens.space4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.reconDifference('$difference ${h.commodity}'),
                      style: body.copyWith(color: c.statusWarning),
                    ),
                    Text(
                      l.reconMismatchHint,
                      style: caption.copyWith(color: c.statusWarning),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Holdings extends StatelessWidget {
  const _Holdings({
    required this.items,
    required this.instruments,
    required this.estimated,
  });

  final List<Holding> items;
  final Map<String, Instrument> instruments;

  /// The cost of a wallet's lots is estimated (DOM-74).
  final bool estimated;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (items.isEmpty) {
      return SectionBody(
        key: investmentsHoldingsEmptyKey,
        child: Text(l.investmentsHoldingsEmpty),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final h in items)
          _HoldingTile(
            holding: h,
            instrument: instruments[h.instrumentId],
            estimated: estimated,
          ),
      ],
    );
  }
}

/// One holding: quantity, price with its source and day (or «no price»),
/// value in the display currency, cost basis and the server's unrealized
/// result (in the cost currency, and in the display one when it differs). An
/// instrument opens to its lots, sales and prices.
class _HoldingTile extends StatelessWidget {
  const _HoldingTile({
    required this.holding,
    required this.instrument,
    required this.estimated,
  });

  final Holding holding;
  final Instrument? instrument;
  final bool estimated;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final h = holding;
    final price = h.price;
    final display = h.displayValue;
    final pnl = h.unrealizedPnl;
    final displayPnl = h.displayUnrealizedPnl;
    final provisional = h.provisionalQuantity;
    final caption = FynonaTypography.caption.copyWith(
      color: c.contentSecondary,
    );
    final lines = [
      l.investmentsQuantity('${h.quantity} ${h.commodity}'),
      if (price != null)
        l.investmentsPrice(
          formatMoney(price),
          priceSourceLabel(l, h.priceSource ?? ''),
          formatDay(context, h.priceAsOf ?? ''),
        ),
      if (display != null) l.investmentsValue(formatMoney(display)),
      if (h.costBasis.isNotEmpty)
        [
          l.investmentsCostBasis(h.costBasis.map(formatMoney).join(' · ')),
          if (estimated) l.investmentsEstimated,
        ].join(' · '),
      if (pnl != null)
        l.investmentsPnl(
          [
            formatMoney(pnl),
            if (displayPnl != null && displayPnl.currency != pnl.currency)
              formatMoney(displayPnl),
          ].join(' · '),
        ),
    ];
    final subtitle = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final line in lines) Text(line, style: caption),
        if (provisional != null)
          Text(
            l.investmentsProvisionalQuantity('$provisional ${h.commodity}'),
            key: provisionalQuantityKey(h.accountId, h.commodity),
            style: caption,
          ),
        if (price == null && h.instrumentId != null)
          Padding(
            key: unpricedKey(h.commodity),
            padding: const EdgeInsetsDirectional.only(top: FynonaTokens.space2),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.statusWarningContainer,
                borderRadius: BorderRadius.circular(FynonaTokens.radiusTag),
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: FynonaTokens.space4,
                ),
                child: Text(
                  l.investmentsUnpriced,
                  style: FynonaTypography.caption.copyWith(
                    color: c.statusWarning,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
    final instrument = this.instrument;
    final title = Text(holdingName(instrument, h.commodity));
    if (instrument == null) {
      return ListTile(
        key: holdingKey(h.accountId, h.commodity),
        title: title,
        subtitle: subtitle,
      );
    }
    return ExpansionTile(
      key: holdingKey(h.accountId, h.commodity),
      title: title,
      subtitle: subtitle,
      childrenPadding: const EdgeInsetsDirectional.only(
        bottom: FynonaTokens.space8,
      ),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _HoldingDetails(accountId: h.accountId, instrument: instrument),
      ],
    );
  }
}

/// The open lots and sales of an instrument on an account (FIFO, DOM-71)
/// and its prices, with a manual price for an instrument no provider
/// prices (DOM-73).
class _HoldingDetails extends ConsumerWidget {
  const _HoldingDetails({required this.accountId, required this.instrument});

  final String accountId;
  final Instrument instrument;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final body = FynonaTypography.body.copyWith(color: c.contentPrimary);
    final caption = FynonaTypography.caption.copyWith(
      color: c.contentSecondary,
    );
    final lots = ref.watch(
      lotsProvider((account: accountId, instrument: instrument.id)),
    );
    final prices = ref.watch(pricesProvider(instrument.id));
    final provisional =
        ref
            .watch(
              provisionalTradesProvider((
                account: accountId,
                instrument: instrument.id,
              )),
            )
            .value ??
        const <String>{};
    Widget row(Key key, String text, {String? note, bool warn = false}) =>
        MergeSemantics(
          key: key,
          child: SectionBody(
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                vertical: FynonaTokens.space2,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(text, style: body),
                  if (note != null)
                    Text(
                      note,
                      style: warn
                          ? caption.copyWith(color: c.statusWarning)
                          : caption,
                    ),
                ],
              ),
            ),
          ),
        );
    Widget failed(Object error, VoidCallback retry) => SectionBody(
      child: Row(
        children: [
          Expanded(child: AuthMessage(problemText(l, error), error: true)),
          TextButton(onPressed: retry, child: Text(l.commonRetry)),
        ],
      ),
    );
    const loading = LinearProgressIndicator();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l.investmentsLots),
        ...switch (lots) {
          AsyncData(:final value) => [
            if (value.lots.isEmpty)
              SectionBody(child: Text(l.investmentsLotsEmpty, style: caption)),
            for (final lot in value.lots)
              row(
                lotKey(lot.operationId),
                [
                  l.investmentsLot(
                    formatDateTime(context, lot.acquiredAt),
                    lot.quantity.toString(),
                    formatMoney(lot.unitCost),
                    formatMoney(lot.cost),
                  ),
                  if (lot.estimatedCost) l.investmentsEstimated,
                  if (lot.provisional ?? false) l.investmentsProvisional,
                ].join(' · '),
                note: (lot.provisional ?? false)
                    ? l.investmentsProvisionalHint
                    : lot.estimatedCost
                    ? l.investmentsEstimatedHint
                    : null,
              ),
            if (value.sales.isNotEmpty) SectionTitle(l.investmentsSales),
            for (final sale in value.sales)
              row(
                saleKey(sale.operationId),
                [
                  l.investmentsSale(
                    formatDateTime(context, sale.soldAt),
                    sale.quantity.toString(),
                    formatMoney(sale.proceeds),
                  ),
                  if (provisional.contains(sale.operationId))
                    l.investmentsProvisional,
                ].join(' · '),
                note: sale.oversold
                    ? l.investmentsOversold(
                        sale.oversoldQuantity?.toString() ?? '',
                      )
                    : provisional.contains(sale.operationId)
                    ? l.investmentsProvisionalHint
                    : sale.realizedPnl.isEmpty
                    ? null
                    : l.investmentsRealized(
                        sale.realizedPnl.map(formatMoney).join(' · '),
                      ),
                warn: sale.oversold,
              ),
          ],
          AsyncError(:final error) => [
            failed(error, () {
              ref.invalidate(lotsProvider);
              ref.invalidate(provisionalTradesProvider);
            }),
          ],
          _ => [loading],
        },
        SectionTitle(l.investmentsPrices),
        ...switch (prices) {
          AsyncData(:final value) => [
            if (value.isEmpty)
              SectionBody(
                child: Text(l.investmentsPricesEmpty, style: caption),
              ),
            for (final (i, p) in value.reversed.indexed)
              row(
                priceRowKey(instrument.id, i),
                l.investmentsPriceRow(
                  formatDay(context, p.asOf),
                  formatMoney(p.price),
                  priceSourceLabel(l, p.source),
                ),
              ),
          ],
          AsyncError(:final error) => [
            failed(error, () => ref.invalidate(pricesProvider)),
          ],
          _ => [loading],
        },
        if (providerPriced(instrument))
          SectionBody(child: Text(l.investmentsProviderPriced, style: caption))
        else
          ListTile(
            key: addPriceKey(instrument.id),
            leading: const Icon(Icons.price_change_outlined),
            title: Text(l.investmentsAddPrice),
            onTap: () async {
              final stored = await showPriceDialog(
                context,
                instrument: instrument,
              );
              if (stored != null) refreshInvestments(ref);
            },
          ),
      ],
    );
  }
}
