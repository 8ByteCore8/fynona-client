import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;

import '../api/api.dart';
import '../auth/auth.dart';
import 'finance.dart';
import 'operations.dart';
import 'overview.dart';

/// Whether [account] keeps instruments: a `broker_cash` or `wallet` account
/// (DOM-4).
bool isCustody(Account account) =>
    account.kind == AccountKind.brokerCash ||
    account.kind == AccountKind.wallet;

/// The instruments the user sees, reference ones included, by name (DOM-70);
/// empty while signed out.
final instrumentsProvider = FutureProvider<List<Instrument>>((ref) async {
  if (ref.watch(authStateProvider) != AuthState.signedIn) return const [];
  final transport = ref.watch(apiTransportProvider);
  final list = await transport.call((api) => api.investments.listInstruments());
  return list.items;
}, retry: noRetry);

/// The holdings of the custody accounts of a profile (`null`: every
/// profile), valued by the server in a display currency (`null`: the
/// user's), DOM-71 and DOM-73.
final holdingsProvider = FutureProvider.autoDispose
    .family<HoldingList, ({String? profile, String? currency})>((
      ref,
      scope,
    ) async {
      final transport = ref.watch(apiTransportProvider);
      return transport.call(
        (api) => api.investments.listHoldings(
          profile: scope.profile,
          currency: scope.currency,
        ),
      );
    }, retry: noRetry);

/// The open FIFO lots and the sales of one instrument on one custody
/// account, as the server derived them (DOM-71).
final lotsProvider = FutureProvider.autoDispose
    .family<LotReport, ({String account, String instrument})>((ref, key) async {
      final transport = ref.watch(apiTransportProvider);
      return transport.call(
        (api) => api.investments.listLots(
          account: key.account,
          instrument: key.instrument,
        ),
      );
    }, retry: noRetry);

/// The stored prices of an instrument, oldest first (DOM-73).
final pricesProvider = FutureProvider.autoDispose
    .family<List<PriceSnapshot>, String>((ref, instrument) async {
      final transport = ref.watch(apiTransportProvider);
      final list = await transport.call(
        (api) => api.investments.listPrices(instrument: instrument),
      );
      return list.items;
    }, retry: noRetry);

/// Whether the server prices [instrument] itself, so a manual price is
/// refused (DOM-62, DOM-73): bank metals by the NBU, BTC, ETH and TRX by
/// the crypto providers, USDT and USDC by the global settings.
bool providerPriced(Instrument instrument) => switch (instrument.class2) {
  InstrumentClass.metal => const {
    'XAU',
    'XAG',
    'XPT',
    'XPD',
  }.contains(instrument.ticker),
  InstrumentClass.crypto => const {
    'BTC',
    'ETH',
    'TRX',
    'USDT',
    'USDC',
  }.contains(instrument.ticker),
  _ => false,
};

/// Reads everything an investment operation, a price or an account's
/// commodity set changes.
void refreshInvestments(WidgetRef ref) {
  ref.invalidate(instrumentsProvider);
  ref.invalidate(holdingsProvider);
  ref.invalidate(lotsProvider);
  ref.invalidate(pricesProvider);
  ref.invalidate(allAccountsProvider);
  ref.invalidate(accountsProvider);
  ref.invalidate(balancesProvider);
  ref.read(operationsProvider.notifier).reload();
  refreshOverview(ref);
}

BigInt _at(WireDecimal d, int scale) =>
    d.unscaledValue * BigInt.from(10).pow(scale - d.scale);

WireDecimal _wire(BigInt value, int scale) {
  final digits = value.abs().toString().padLeft(scale + 1, '0');
  final point = digits.length - scale;
  return WireDecimal.parse(
    [
      if (value.isNegative) '-',
      digits.substring(0, point),
      if (scale > 0) '.${digits.substring(point)}',
    ].join(),
  );
}

/// The exact sum of [values] at their largest scale; nothing is rounded.
WireDecimal sumDecimals(Iterable<WireDecimal> values) {
  final list = values.toList();
  final scale = list.fold(0, (s, d) => d.scale > s ? d.scale : s);
  return _wire(list.fold(BigInt.zero, (sum, d) => sum + _at(d, scale)), scale);
}

/// [a] − [b] exactly, at the larger scale of the two.
WireDecimal subtractDecimals(WireDecimal a, WireDecimal b) {
  final scale = a.scale > b.scale ? a.scale : b.scale;
  return _wire(_at(a, scale) - _at(b, scale), scale);
}

/// The unrealized profit or loss of [holding]: its value less the cost of
/// its open lots in the same currency, exact; null while unpriced or when
/// no lot was bought in the price currency.
Money? unrealizedPnl(Holding holding) {
  final value = holding.value;
  if (value == null || holding.instrumentId == null) return null;
  final cost = holding.costBasis
      .where((m) => m.currency == value.currency)
      .firstOrNull;
  if (cost == null) return null;
  return Money(
    amount: subtractDecimals(value.amount, cost.amount),
    currency: value.currency,
  );
}

/// One part of the structure of assets: an instrument class, or `null` for
/// money, and its sum in the display currency.
typedef AssetPart = ({InstrumentClass? assetClass, WireDecimal amount});

/// The structure of assets of a [capital] (CLI-51): money (the total less
/// the holdings part, as the server split it) and each instrument class
/// with the sum of its holdings' display values. Holdings without a price
/// or a rate are left out, like from the total (DOM-63). Classes keep the
/// contract's order.
List<AssetPart> assetStructure(
  Capital capital,
  List<Holding> holdings,
  Map<String, Instrument> instruments,
) {
  final byClass = <InstrumentClass, List<WireDecimal>>{};
  for (final h in holdings) {
    final instrument = instruments[h.instrumentId];
    final value = h.displayValue;
    if (instrument == null || value == null) continue;
    if (value.currency != capital.total.currency) continue;
    (byClass[instrument.class2] ??= []).add(value.amount);
  }
  final order = [
    for (final v in InstrumentClassValue.values) InstrumentClassKnown(v),
  ];
  return [
    (
      assetClass: null,
      amount: subtractDecimals(
        capital.total.amount,
        capital.holdingsTotal.amount,
      ),
    ),
    for (final c in [
      ...order.where(byClass.containsKey),
      ...byClass.keys.where((k) => !order.contains(k)),
    ])
      (assetClass: c, amount: sumDecimals(byClass[c]!)),
  ];
}

/// The integer weights of [amounts] in tenths of a percent of their
/// positive sum, for drawing; a negative amount weighs nothing.
List<int> weightsOf(List<WireDecimal> amounts) {
  final scale = amounts.fold(0, (s, d) => d.scale > s ? d.scale : s);
  final values = [for (final a in amounts) _at(a, scale)];
  final total = values
      .where((v) => v > BigInt.zero)
      .fold(BigInt.zero, (s, v) => s + v);
  if (total == BigInt.zero) return [for (final _ in values) 0];
  return [
    for (final v in values)
      v > BigInt.zero ? (v * BigInt.from(1000) ~/ total).toInt() : 0,
  ];
}
