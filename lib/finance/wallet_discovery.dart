import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;

import '../account/account.dart' show newIdempotencyKey;
import '../api/api.dart';
import 'connections.dart';
import 'investments.dart';
import 'overview.dart' show noRetry;

/// The tokens a sync found on the connected wallet [account] that wait for
/// the user's decision (INT-6): state `discovered`, by symbol. The server
/// hides those whose balance is zero.
final discoveredAssetsProvider = FutureProvider.autoDispose
    .family<List<DiscoveredAsset>, String>(
      (ref, account) =>
          _assets(ref, account, ListDiscoveredAssetsState.discovered),
      retry: noRetry,
    );

/// The tokens of the connected wallet [account] the user ignored; later
/// syncs never offer them again until they are returned (INT-6).
final ignoredAssetsProvider = FutureProvider.autoDispose
    .family<List<DiscoveredAsset>, String>(
      (ref, account) =>
          _assets(ref, account, ListDiscoveredAssetsState.ignored),
      retry: noRetry,
    );

Future<List<DiscoveredAsset>> _assets(
  Ref ref,
  String account,
  ListDiscoveredAssetsState state,
) async {
  final transport = ref.watch(apiTransportProvider);
  final list = await transport.call(
    (api) => api.connections.listDiscoveredAssets(id: account, state: state),
  );
  return list.items;
}

/// How many discovered tokens of the wallets connection [connection] feeds
/// wait for a decision: its assigned `wallet` accounts, summed.
final waitingAssetsProvider = FutureProvider.autoDispose.family<int, String>((
  ref,
  connection,
) async {
  final accounts = await ref.watch(
    connectionAccountsProvider(connection).future,
  );
  var waiting = 0;
  for (final a in accounts) {
    final account = a.accountId;
    if (a.kind != ConnectionAccountKind.wallet || account == null) continue;
    waiting += (await ref.watch(discoveredAssetsProvider(account).future))
        .length;
  }
  return waiting;
}, retry: noRetry);

/// Moves the discovered asset [asset] of the wallet [account] to [state]:
/// `confirmed` tracks it (its instrument joins the account's commodities),
/// `ignored` hides it, `discovered` returns an ignored one (INT-6).
Future<DiscoveredAsset> setDiscoveredAssetState(
  ApiTransport transport, {
  required String account,
  required String asset,
  required DiscoveredAssetUpdateState state,
}) => transport.call(
  (api) => api.connections.updateDiscoveredAsset(
    id: account,
    assetId: asset,
    idempotencyKey: newIdempotencyKey(),
    body: DiscoveredAssetUpdate(state: state),
  ),
);

/// [setDiscoveredAssetState], then reads the wallet's tokens again and
/// everything a tracked token changes: the holdings and the account's
/// commodities.
Future<DiscoveredAsset> decideDiscoveredAsset(
  WidgetRef ref, {
  required String account,
  required String asset,
  required DiscoveredAssetUpdateState state,
}) async {
  final updated = await setDiscoveredAssetState(
    ref.read(apiTransportProvider),
    account: account,
    asset: asset,
    state: state,
  );
  refreshDiscoveredAssets(ref);
  refreshInvestments(ref);
  return updated;
}

/// Reads the wallets' discovered and ignored tokens again.
void refreshDiscoveredAssets(WidgetRef ref) {
  ref.invalidate(discoveredAssetsProvider);
  ref.invalidate(ignoredAssetsProvider);
  ref.invalidate(waitingAssetsProvider);
}

/// The name of the chain [network] (as the server names it); an unknown one
/// shows its code.
String chainName(String network) => switch (network) {
  'bitcoin' => 'Bitcoin',
  'ethereum' => 'Ethereum',
  'tron' => 'Tron',
  _ => network,
};
