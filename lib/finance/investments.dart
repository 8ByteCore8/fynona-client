import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;

import '../api/api.dart';
import '../auth/auth.dart';
import 'finance.dart';
import 'operations.dart';
import 'overview.dart';
import 'portfolio.dart';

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

/// The ids of the provisional trades of an instrument on an account: IBKR
/// trade confirmations the next Activity statement has not confirmed yet.
final provisionalTradesProvider = FutureProvider.autoDispose
    .family<Set<String>, ({String account, String instrument})>((
      ref,
      key,
    ) async {
      final transport = ref.watch(apiTransportProvider);
      final list = await transport.call(
        (api) => api.investments.listInvestmentOperations(
          account: key.account,
          instrument: key.instrument,
        ),
      );
      return {
        for (final o in list.items)
          if (o.provisional ?? false) o.id,
      };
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
  ref.invalidate(provisionalTradesProvider);
  ref.invalidate(pricesProvider);
  ref.invalidate(portfolioProvider);
  ref.invalidate(allAccountsProvider);
  ref.invalidate(accountsProvider);
  ref.invalidate(balancesProvider);
  ref.read(operationsProvider.notifier).reload();
  refreshOverview(ref);
}
