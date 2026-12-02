import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../account/account.dart' show newIdempotencyKey;
import '../../api/api.dart';
import '../../finance/finance.dart';
import '../../finance/investments.dart';
import '../../finance/portfolio.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shell/router.dart';
import '../account/account_widgets.dart';
import '../auth/auth_widgets.dart';
import '../operations/operation_dialogs.dart' show amountWire;
import '../profiles/profile_labels.dart';
import 'investment_labels.dart';

const portfolioAllocationEmptyKey = ValueKey('portfolio-allocation-empty');
const portfolioCashKey = ValueKey('portfolio-cash');
const portfolioTargetsEmptyKey = ValueKey('portfolio-targets-empty');
const portfolioEditTargetsKey = ValueKey('portfolio-edit-targets');
const targetsBasisKey = ValueKey('targets-basis');
const targetsSumKey = ValueKey('targets-sum');
const targetsSaveKey = ValueKey('targets-save');
const targetsErrorKey = ValueKey('targets-error');
const calculatorKey = ValueKey('calculator');
const calculatorModeKey = ValueKey('calculator-mode');
const calculatorAmountKey = ValueKey('calculator-amount');
const calculatorRunKey = ValueKey('calculator-run');
const calculatorNoteKey = ValueKey('calculator-note');
const calculatorNeedsTargetsKey = ValueKey('calculator-needs-targets');
const calculatorUpgradeKey = ValueKey('calculator-upgrade');
const calculatorPlansKey = ValueKey('calculator-plans');
const calculatorBalancedKey = ValueKey('calculator-balanced');
const calculatorCashLeftKey = ValueKey('calculator-cash-left');

ValueKey<String> portfolioTileKey(String profileId) =>
    ValueKey('portfolio-$profileId');
ValueKey<String> allocationRowKey(int index) =>
    ValueKey('portfolio-allocation-$index');
ValueKey<String> portfolioUnpricedKey(String commodity) =>
    ValueKey('portfolio-unpriced-$commodity');
ValueKey<String> targetRowKey(int index) => ValueKey('portfolio-target-$index');

/// The weight field of a class (its wire code) or an instrument (its id).
ValueKey<String> targetWeightKey(String id) => ValueKey('target-weight-$id');
ValueKey<String> tradeKey(int index) => ValueKey('calculator-trade-$index');

/// The portfolio of one investment profile on its own screen (compact
/// windows; CLI-13).
class PortfolioScreen extends ConsumerWidget {
  const PortfolioScreen({super.key, required this.id});

  /// The investment profile.
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final profile = ref
        .watch(financeProfilesProvider)
        .value
        ?.where((p) => p.id == id)
        .firstOrNull;
    return SettingsPage(
      title: profile == null ? l.portfolioTitle : l.portfolioOf(profile.name),
      children: [PortfolioDetails(id: id)],
    );
  }
}

/// The portfolio of an investment profile (DOM-75): its current allocation
/// against the targets, as the server valued and weighed it, the holdings
/// left out, the targets and the rebalancing calculator.
class PortfolioDetails extends ConsumerWidget {
  const PortfolioDetails({super.key, required this.id});

  /// The investment profile.
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final portfolio = ref.watch(portfolioProvider(id));
    final instruments = {
      for (final i
          in ref.watch(instrumentsProvider).value ?? const <Instrument>[])
        i.id: i,
    };
    return switch (portfolio) {
      AsyncData(:final value) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Allocation(portfolio: value, instruments: instruments),
          _Targets(portfolio: value, instruments: instruments),
          _Calculator(portfolio: value, instruments: instruments),
        ],
      ),
      AsyncError(:final error) => SectionBody(
        child: Row(
          children: [
            Expanded(child: AuthMessage(problemText(l, error), error: true)),
            TextButton(
              onPressed: () => ref.invalidate(portfolioProvider(id)),
              child: Text(l.commonRetry),
            ),
          ],
        ),
      ),
      _ => const Padding(
        padding: EdgeInsetsDirectional.all(FynonaTokens.space16),
        child: Center(child: CircularProgressIndicator()),
      ),
    };
  }
}

/// How a target, an allocation item or a trade is named: its class, else
/// its instrument, else its commodity code.
String _nameOf(
  AppLocalizations l,
  Map<String, Instrument> instruments, {
  InstrumentClass? assetClass,
  String? instrumentId,
  String? commodity,
}) {
  if (assetClass != null) return instrumentClassLabel(l, assetClass);
  return holdingName(instruments[instrumentId], commodity ?? '');
}

/// A percent drawn as a filled share of a bar; the bar is decoration only.
class _PercentBar extends StatelessWidget {
  const _PercentBar({required this.percent, required this.color});

  final WireDecimal percent;
  final Color color;

  @override
  Widget build(BuildContext context) {
    var full = 100;
    for (var i = 0; i < percent.scale; i++) {
      full *= 10;
    }
    final filled = percent.unscaledValue.toInt().clamp(0, full);
    return ClipRRect(
      borderRadius: BorderRadius.circular(FynonaTokens.radiusBar),
      child: SizedBox(
        height: FynonaTokens.space4,
        child: Row(
          children: [
            if (filled > 0)
              Expanded(
                flex: filled,
                child: ColoredBox(color: color),
              ),
            if (full - filled > 0)
              Expanded(
                flex: full - filled,
                child: ColoredBox(color: context.fynonaColors.chartOutflow),
              ),
          ],
        ),
      ),
    );
  }
}

/// The current allocation against the targets: per item its value, its
/// weight now and its target, each drawn as a bar; then the money outside
/// the weights and the holdings without a price or a rate. Every figure is
/// the server's (the weights add up to 100.00 there).
class _Allocation extends StatelessWidget {
  const _Allocation({required this.portfolio, required this.instruments});

  final Portfolio portfolio;
  final Map<String, Instrument> instruments;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final caption = FynonaTypography.caption.copyWith(
      color: c.contentSecondary,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l.portfolioAllocation),
        SectionBody(
          child: Text(
            l.portfolioTotal(
              formatMoney(portfolio.total),
              formatDay(context, portfolio.date),
            ),
            style: caption,
          ),
        ),
        if (portfolio.allocation.isEmpty)
          SectionBody(
            key: portfolioAllocationEmptyKey,
            child: Text(l.portfolioAllocationEmpty),
          ),
        for (final (i, item) in portfolio.allocation.indexed)
          _allocationRow(context, l, c, i, item),
        SectionBody(
          key: portfolioCashKey,
          child: Padding(
            padding: const EdgeInsetsDirectional.only(top: FynonaTokens.space8),
            child: Text(
              l.portfolioCash(formatMoney(portfolio.cash)),
              style: caption,
            ),
          ),
        ),
        if (portfolio.unpriced.isNotEmpty) ...[
          SectionTitle(l.portfolioUnpriced),
          for (final u in portfolio.unpriced)
            SectionBody(
              key: portfolioUnpricedKey(u.commodity),
              child: Text(
                l.portfolioUnpricedRow(
                  holdingName(instruments[u.instrumentId], u.commodity),
                  '${u.quantity} ${u.commodity}',
                  switch (u.reason) {
                    UnpricedHoldingReasonKnown(
                      value: UnpricedHoldingReasonValue.noRate,
                    ) =>
                      l.portfolioNoRate,
                    _ => l.portfolioNoPrice,
                  },
                ),
                style: caption.copyWith(color: c.statusWarning),
              ),
            ),
        ],
      ],
    );
  }

  Widget _allocationRow(
    BuildContext context,
    AppLocalizations l,
    FynonaColors c,
    int index,
    AllocationItem item,
  ) {
    final name = _nameOf(
      l,
      instruments,
      assetClass: item.class2,
      instrumentId: item.instrumentId,
      commodity: item.commodity,
    );
    final value = formatMoney(item.value);
    final current = '${item.weight}';
    final target = '${item.targetWeight}';
    final caption = FynonaTypography.caption.copyWith(
      color: c.contentSecondary,
    );
    return Semantics(
      key: allocationRowKey(index),
      container: true,
      label: item.targeted
          ? l.portfolioRowLabel(name, value, current, target)
          : l.portfolioRowLabelNoTarget(name, value, current),
      excludeSemantics: true,
      child: SectionBody(
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            vertical: FynonaTokens.space4,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: FynonaTokens.space8,
                children: [
                  Text(
                    name,
                    style: FynonaTypography.body.copyWith(
                      color: c.contentPrimary,
                    ),
                  ),
                  Text(
                    value,
                    style: FynonaTypography.rowTitle.copyWith(
                      color: c.contentPrimary,
                    ),
                  ),
                ],
              ),
              Text(l.portfolioCurrent(current), style: caption),
              _PercentBar(percent: item.weight, color: c.chartSeries1),
              Text(
                item.targeted ? l.portfolioTarget(target) : l.portfolioNoTarget,
                style: caption,
              ),
              if (item.targeted)
                _PercentBar(percent: item.targetWeight, color: c.chartSeries2),
            ],
          ),
        ),
      ),
    );
  }
}

/// The saved targets and the way to change them; every plan may (DOM-75).
class _Targets extends ConsumerWidget {
  const _Targets({required this.portfolio, required this.instruments});

  final Portfolio portfolio;
  final Map<String, Instrument> instruments;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l.portfolioTargets),
        if (portfolio.targets.isEmpty)
          SectionBody(
            key: portfolioTargetsEmptyKey,
            child: Text(l.portfolioTargetsEmpty),
          ),
        for (final (i, t) in portfolio.targets.indexed)
          MergeSemantics(
            key: targetRowKey(i),
            child: SectionBody(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _nameOf(
                        l,
                        instruments,
                        assetClass: t.class2,
                        instrumentId: t.instrumentId,
                        commodity: t.commodity,
                      ),
                    ),
                  ),
                  Text(l.portfolioPercent('${t.weight}')),
                ],
              ),
            ),
          ),
        ListTile(
          key: portfolioEditTargetsKey,
          leading: const Icon(Icons.tune_rounded),
          title: Text(l.portfolioEditTargets),
          onTap: () async {
            final saved = await showTargetsDialog(
              context,
              portfolio: portfolio,
            );
            if (saved != null) {
              ref.invalidate(portfolioProvider(portfolio.profileId));
            }
          },
        ),
      ],
    );
  }
}

/// The target editor of [portfolio] (DOM-75): by instrument class or by
/// instrument, a weight in percent per row, the live exact sum, and saving
/// only at exactly 100 % (or with every row empty, which clears the
/// targets). The server's refusal shows under the form. Returns the
/// portfolio the server answered.
Future<Portfolio?> showTargetsDialog(
  BuildContext context, {
  required Portfolio portfolio,
}) => showDialog<Portfolio>(
  context: context,
  builder: (_) => _TargetsDialog(portfolio: portfolio),
);

class _TargetsDialog extends ConsumerStatefulWidget {
  const _TargetsDialog({required this.portfolio});

  final Portfolio portfolio;

  @override
  ConsumerState<_TargetsDialog> createState() => _TargetsDialogState();
}

class _TargetsDialogState extends ConsumerState<_TargetsDialog> {
  late bool _byInstrument =
      widget.portfolio.basis ==
      const PortfolioBasisKnown(PortfolioBasisValue.instrument);

  /// The weight text of each class (by its wire code) and each instrument
  /// (by its id), kept across a switch of the basis.
  final _weights = <String, TextEditingController>{};
  bool _busy = false;
  Object? _error;
  String? _sentBody;
  String _key = newIdempotencyKey();

  @override
  void initState() {
    super.initState();
    for (final t in widget.portfolio.targets) {
      final id = t.instrumentId ?? t.class2?.toJson();
      if (id != null) _controller(id).text = '${t.weight}';
    }
  }

  @override
  void dispose() {
    for (final c in _weights.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _controller(String id) =>
      _weights.putIfAbsent(id, TextEditingController.new);

  /// The instruments of the profile that may get a target: those held and
  /// those already targeted.
  List<(String, String)> _instrumentRows(AppLocalizations l) {
    final instruments = {
      for (final i
          in ref.watch(instrumentsProvider).value ?? const <Instrument>[])
        i.id: i,
    };
    final held = ref
        .watch(
          holdingsProvider((
            profile: widget.portfolio.profileId,
            currency: null,
          )),
        )
        .value;
    final rows = <String, String>{};
    for (final h in held?.items ?? const <Holding>[]) {
      if (h.instrumentId case final id?) {
        rows[id] = holdingName(instruments[id], h.commodity);
      }
    }
    for (final t in widget.portfolio.targets) {
      if (t.instrumentId case final id?) {
        rows[id] ??= holdingName(instruments[id], t.commodity ?? '');
      }
    }
    return [for (final e in rows.entries) (e.key, e.value)];
  }

  List<(String, String)> _classRows(AppLocalizations l) => [
    for (final v in InstrumentClassValue.values)
      (
        InstrumentClassKnown(v).toJson(),
        instrumentClassLabel(l, InstrumentClassKnown(v)),
      ),
  ];

  /// Whether [text] is a weight the server takes: above 0, at most 100,
  /// at most four decimals; empty is no target.
  bool _valid(String text) {
    final weight = parseWeight(text);
    return weight != null &&
        weight.unscaledValue > BigInt.zero &&
        weight.compareTo(WireDecimal.parse('100')) <= 0;
  }

  Future<void> _save(List<(String, String)> rows) async {
    final targets = [
      for (final (id, _) in rows)
        if (_controller(id).text.trim().isNotEmpty)
          PortfolioTargetInput(
            class2: _byInstrument ? null : InstrumentClass.fromJson(id),
            instrumentId: _byInstrument ? id : null,
            weight: parseWeight(_controller(id).text)!,
          ),
    ];
    final body = PortfolioTargetsUpdate(targets: targets);
    final encoded = jsonEncode(body.toJson());
    if (encoded != _sentBody) {
      _sentBody = encoded;
      _key = newIdempotencyKey();
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final saved = await ref
          .read(apiTransportProvider)
          .call(
            (api) => api.investments.setPortfolioTargets(
              id: widget.portfolio.profileId,
              idempotencyKey: _key,
              body: body,
            ),
          );
      if (mounted) Navigator.pop(context, saved);
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final rows = _byInstrument ? _instrumentRows(l) : _classRows(l);
    final texts = [
      for (final (id, _) in rows)
        if (_controller(id).text.trim().isNotEmpty) _controller(id).text,
    ];
    final valid = texts.every(_valid);
    final sum = valid ? weightSum(texts.map((t) => parseWeight(t)!)) : null;
    final clears = texts.isEmpty && widget.portfolio.targets.isNotEmpty;
    final canSave =
        !_busy && (clears || (sum != null && isFullAllocation(sum)));
    final error = _error;
    return AlertDialog(
      title: Text(l.portfolioEditTargets),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<bool>(
              key: targetsBasisKey,
              initialValue: _byInstrument,
              isExpanded: true,
              decoration: InputDecoration(labelText: l.portfolioBasis),
              items: [
                DropdownMenuItem(
                  value: false,
                  child: Text(l.portfolioBasisClass),
                ),
                DropdownMenuItem(
                  value: true,
                  child: Text(l.portfolioBasisInstrument),
                ),
              ],
              onChanged: (v) => setState(() => _byInstrument = v ?? false),
            ),
            if (rows.isEmpty)
              Padding(
                padding: const EdgeInsetsDirectional.only(
                  top: FynonaTokens.space8,
                ),
                child: Text(l.portfolioNoInstruments),
              ),
            for (final (id, name) in rows)
              TextFormField(
                key: targetWeightKey(id),
                controller: _controller(id),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: name,
                  suffixText: l.portfolioPercentSign,
                  errorText:
                      _controller(id).text.trim().isEmpty ||
                          _valid(_controller(id).text)
                      ? null
                      : l.portfolioWeightInvalid,
                  errorMaxLines: 3,
                ),
                onChanged: (_) => setState(() {}),
              ),
            const SizedBox(height: FynonaTokens.space8),
            Semantics(
              liveRegion: true,
              child: Text(
                key: targetsSumKey,
                [
                  l.portfolioSum(sum == null ? '—' : '$sum'),
                  if (!clears && (sum == null || !isFullAllocation(sum)))
                    l.portfolioSumNeeded,
                ].join(' · '),
                style: FynonaTypography.body.copyWith(
                  color: canSave || _busy ? c.contentPrimary : c.statusWarning,
                ),
              ),
            ),
            if (error != null)
              KeyedSubtree(
                key: targetsErrorKey,
                child: AuthMessage(problemText(l, error), error: true),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(l.commonCancel),
        ),
        FilledButton(
          key: targetsSaveKey,
          onPressed: canSave ? () => _save(rows) : null,
          child: Text(l.commonSave),
        ),
      ],
    );
  }
}

/// The rebalancing calculator (DOM-75): a mode (rebalance, deposit or
/// withdraw with an amount) and the server's suggested trades. It says
/// plainly that nothing is executed and taxes are ignored (DOM-76). Without
/// `investments.rebalance` the server's `402` turns it into an upgrade note
/// (MON-1); the targets stay editable.
class _Calculator extends ConsumerStatefulWidget {
  const _Calculator({required this.portfolio, required this.instruments});

  final Portfolio portfolio;
  final Map<String, Instrument> instruments;

  @override
  ConsumerState<_Calculator> createState() => _CalculatorState();
}

class _CalculatorState extends ConsumerState<_Calculator> with AuthFormState {
  RebalanceCalculationRequestMode _mode =
      RebalanceCalculationRequestMode.rebalance;
  final _amount = TextEditingController();
  RebalanceCalculation? _result;
  EntitlementExceededException? _upgrade;
  String? _sentBody;
  String _key = newIdempotencyKey();

  bool get _withAmount => _mode != RebalanceCalculationRequestMode.rebalance;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _run() => submit(() async {
    setState(() {
      _result = null;
      _upgrade = null;
    });
    final body = RebalanceCalculationRequest(
      mode: _mode,
      amount: _withAmount ? WireDecimal.parse(amountWire(_amount.text)) : null,
    );
    final encoded = jsonEncode(body.toJson());
    if (encoded != _sentBody) {
      _sentBody = encoded;
      _key = newIdempotencyKey();
    }
    try {
      final result = await ref
          .read(apiTransportProvider)
          .call(
            (api) => api.investments.createRebalanceCalculation(
              id: widget.portfolio.profileId,
              idempotencyKey: _key,
              body: body,
            ),
          );
      if (mounted) setState(() => _result = result);
    } on EntitlementExceededException catch (e) {
      if (mounted) setState(() => _upgrade = e);
    }
  });

  String _modeLabel(AppLocalizations l, RebalanceCalculationRequestMode mode) =>
      switch (mode) {
        RebalanceCalculationRequestModeKnown(:final value) => switch (value) {
          RebalanceCalculationRequestModeValue.rebalance =>
            l.calculatorRebalance,
          RebalanceCalculationRequestModeValue.deposit => l.calculatorDeposit,
          RebalanceCalculationRequestModeValue.withdraw => l.calculatorWithdraw,
        },
        RebalanceCalculationRequestModeUnknown(:final rawValue) => rawValue,
      };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final caption = FynonaTypography.caption.copyWith(
      color: c.contentSecondary,
    );
    final noTargets = widget.portfolio.targets.isEmpty;
    final result = _result;
    final upgrade = _upgrade;
    return Column(
      key: calculatorKey,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(l.calculatorTitle),
        SectionBody(
          key: calculatorNoteKey,
          child: Text(l.calculatorNote, style: caption),
        ),
        if (noTargets)
          SectionBody(
            key: calculatorNeedsTargetsKey,
            child: Text(l.calculatorNeedsTargets),
          )
        else
          SectionBody(
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<RebalanceCalculationRequestMode>(
                    key: calculatorModeKey,
                    initialValue: _mode,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: l.calculatorMode),
                    items: [
                      for (final v
                          in RebalanceCalculationRequestModeValue.values)
                        DropdownMenuItem(
                          value: RebalanceCalculationRequestModeKnown(v),
                          child: Text(
                            _modeLabel(
                              l,
                              RebalanceCalculationRequestModeKnown(v),
                            ),
                          ),
                        ),
                    ],
                    onChanged: busy
                        ? null
                        : (v) => setState(() {
                            _mode = v ?? _mode;
                            _result = null;
                          }),
                  ),
                  if (_withAmount)
                    TextFormField(
                      key: calculatorAmountKey,
                      controller: _amount,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: l.calculatorAmount,
                        suffixText: widget.portfolio.currency,
                      ),
                      validator: (v) =>
                          RegExp(r'^[0-9]+(\.[0-9]+)?$')
                              .hasMatch(amountWire(v ?? ''))
                          ? null
                          : l.operationAmountInvalid,
                    ),
                  const SizedBox(height: FynonaTokens.space8),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FilledButton(
                      key: calculatorRunKey,
                      onPressed: busy ? null : _run,
                      child: Text(l.calculatorRun),
                    ),
                  ),
                  if (error case final error?)
                    AuthMessage(problemText(l, error), error: true),
                ],
              ),
            ),
          ),
        if (upgrade != null)
          SectionBody(
            key: calculatorUpgradeKey,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(
                top: FynonaTokens.space8,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: c.statusWarningContainer,
                  borderRadius: BorderRadius.circular(FynonaTokens.radiusTag),
                ),
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(FynonaTokens.space8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.calculatorUpgrade,
                        style: FynonaTypography.body.copyWith(
                          color: c.statusWarning,
                        ),
                      ),
                      TextButton(
                        key: calculatorPlansKey,
                        onPressed: () => context.go(subscriptionPath),
                        child: Text(l.planOfferSeePlans),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (result != null) ..._resultRows(context, l, c, result),
      ],
    );
  }

  List<Widget> _resultRows(
    BuildContext context,
    AppLocalizations l,
    FynonaColors c,
    RebalanceCalculation result,
  ) {
    final caption = FynonaTypography.caption.copyWith(
      color: c.contentSecondary,
    );
    return [
      SectionTitle(l.calculatorTrades(_modeLabelOf(l, result.mode))),
      if (result.trades.isEmpty)
        SectionBody(
          key: calculatorBalancedKey,
          child: Text(l.calculatorBalanced),
        ),
      for (final (i, t) in result.trades.indexed)
        MergeSemantics(
          key: tradeKey(i),
          child: SectionBody(
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                vertical: FynonaTokens.space4,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (t.side ==
                            const RebalanceTradeSideKnown(
                              RebalanceTradeSideValue.sell,
                            )
                        ? l.calculatorSell
                        : l.calculatorBuy)(
                      '${t.quantity}',
                      holdingName(
                        widget.instruments[t.instrumentId],
                        t.commodity,
                      ),
                      formatMoney(t.amount),
                    ),
                    style: FynonaTypography.body.copyWith(
                      color: c.contentPrimary,
                    ),
                  ),
                  Text(l.calculatorPrice(formatMoney(t.price)), style: caption),
                ],
              ),
            ),
          ),
        ),
      SectionBody(
        key: calculatorCashLeftKey,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(top: FynonaTokens.space8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l.calculatorTotals(
                  formatMoney(result.total),
                  formatMoney(result.totalAfter),
                ),
                style: caption,
              ),
              Text(
                l.calculatorCashLeft(formatMoney(result.cashLeft)),
                style: caption,
              ),
              for (final t in result.targets)
                if (!t.reachable)
                  Text(
                    l.calculatorUnreachable(
                      _nameOf(
                        l,
                        widget.instruments,
                        assetClass: t.class2,
                        instrumentId: t.instrumentId,
                        commodity: t.commodity,
                      ),
                    ),
                    style: caption.copyWith(color: c.statusWarning),
                  ),
            ],
          ),
        ),
      ),
    ];
  }

  String _modeLabelOf(AppLocalizations l, RebalanceCalculationMode mode) =>
      _modeLabel(l, RebalanceCalculationRequestMode.fromJson(mode.toJson()));
}
