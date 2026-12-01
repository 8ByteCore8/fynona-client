import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';

import '../api/api.dart';
import '../auth/auth.dart';
import 'finance.dart';
import 'investments.dart';
import 'operations.dart';

/// Rows of «Останні операції» on Огляд (CLI-23).
final recentOperationsCount = FynonaTokens.layoutRecentOperations.toInt();

/// No automatic re-run of a failed provider: the transport already retried
/// (API-60), and the screen offers a retry button.
Duration? noRetry(int retryCount, Object error) => null;

/// The scope of `/v1/analytics/capital` for the selected profile: `all` or
/// the profile id (DOM-63).
String capitalScope(String? profileId) => profileId ?? 'all';

/// The current capital of the selected profile context in the user's display
/// currency, exactly as the server computed it (CLI-1, DOM-61, DOM-63); null
/// while signed out. A rate provider that cannot be reached is `503`
/// `rates.unavailable`.
final capitalProvider = FutureProvider<Capital?>((ref) async {
  if (ref.watch(authStateProvider) != AuthState.signedIn) return null;
  final transport = ref.watch(apiTransportProvider);
  final scope = capitalScope(ref.watch(selectedProfileProvider));
  return transport.call((api) => api.analytics.getCapital(scope: scope));
}, retry: noRetry);

/// Whether [error] is the server's «no rates now» (`503 rates.unavailable`).
bool isRatesUnavailable(Object? error) =>
    error is ApiProblemException && error.code == 'rates.unavailable';

/// The newest operations of the selected profile context (CLI-23).
final recentOperationsProvider = FutureProvider<List<Transaction>>((ref) async {
  if (ref.watch(authStateProvider) != AuthState.signedIn) return const [];
  final transport = ref.watch(apiTransportProvider);
  final profileId = ref.watch(selectedProfileProvider);
  final page = await transport.call(
    (api) => api.transactions.listTransactions(
      profileId: profileId,
      limit: recentOperationsCount,
    ),
  );
  return page.items;
}, retry: noRetry);

/// The balances of every open money account of the selected profile context
/// as the server computed them, each in its own currency: what Огляд shows
/// when there are no rates to convert with. Nothing is added up or
/// converted here (CLI-1).
final accountBalancesProvider = FutureProvider<List<(Account, List<Money>)>>((
  ref,
) async {
  final transport = ref.watch(apiTransportProvider);
  final selected = ref.watch(selectedProfileProvider);
  final profiles = await ref.watch(financeProfilesProvider.future);
  final open = {
    for (final p in profiles)
      if (selected == null ? !p.archived : p.id == selected) p.id,
  };
  final accounts = [
    for (final a in await ref.watch(allAccountsProvider.future))
      if (!a.archived && open.contains(a.profileId)) a,
  ];
  return Future.wait([
    for (final a in accounts)
      transport
          .call((api) => api.accounts.getAccountBalances(id: a.id))
          .then((list) => (a, list.items)),
  ]);
}, retry: noRetry);

/// Reads Огляд again after something changed the ledger.
void refreshOverview(WidgetRef ref) {
  ref.invalidate(capitalProvider);
  ref.invalidate(recentOperationsProvider);
  ref.invalidate(accountBalancesProvider);
  ref.invalidate(holdingsProvider);
}
