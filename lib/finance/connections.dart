import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;

import '../api/api.dart';
import '../auth/auth.dart';

/// The connectors this server runs (INT-1, INT-2); empty while signed out.
final connectorsProvider = FutureProvider.autoDispose<List<ConnectorManifest>>((
  ref,
) async {
  if (ref.watch(authStateProvider) != AuthState.signedIn) return const [];
  final transport = ref.watch(apiTransportProvider);
  final list = await transport.call((api) => api.connections.listConnectors());
  return list.items;
});

/// The user's connections, oldest first, never their credentials (SEC-32);
/// empty while signed out.
final connectionsProvider = FutureProvider<List<Connection>>((ref) async {
  if (ref.watch(authStateProvider) != AuthState.signedIn) return const [];
  final transport = ref.watch(apiTransportProvider);
  final list = await transport.call((api) => api.connections.listConnections());
  return list.items;
});

/// One connection with its status (INT-14).
final connectionProvider = FutureProvider.autoDispose
    .family<Connection, String>(
      (ref, id) => ref
          .watch(apiTransportProvider)
          .call((api) => api.connections.getConnection(id: id)),
    );

/// The provider accounts a connection discovered and their assignment
/// (DOM-21), in discovery order.
final connectionAccountsProvider = FutureProvider.autoDispose
    .family<List<ConnectionAccount>, String>((ref, id) async {
      final transport = ref.watch(apiTransportProvider);
      final list = await transport.call(
        (api) => api.connections.listConnectionAccounts(id: id),
      );
      return list.items;
    });

/// Whether a sync run is still waiting or working.
bool syncRunOpen(SyncRun run) =>
    run.status == SyncRunStatus.queued || run.status == SyncRunStatus.running;

/// Whether [connector] brings instruments (INT-5, INT-6): it declares
/// `positions`, like `ibkr_flex` and the `onchain_*` wallets. Only an
/// investment profile takes its accounts.
bool isInvestmentConnector(ConnectorManifest connector) =>
    connector.capabilities.contains('positions');

/// Whether investment connectors are offered: an investment profile is
/// chosen, or, with every profile shown, the user has one (DOM-4).
bool offersInvestmentConnectors({
  required List<FinanceProfile> profiles,
  required String? selected,
}) {
  bool investment(FinanceProfile p) =>
      !p.archived && p.template == ProfileTemplate.investment;
  final chosen = profiles.where((p) => p.id == selected).firstOrNull;
  return chosen == null ? profiles.any(investment) : investment(chosen);
}

/// The catalog the user picks from: investment connectors only while
/// [offersInvestmentConnectors]; [investmentOnly] keeps only them, for
/// Інвестиції.
List<ConnectorManifest> catalogFor(
  List<ConnectorManifest> catalog, {
  required List<FinanceProfile> profiles,
  required String? selected,
  bool investmentOnly = false,
}) {
  final offer = offersInvestmentConnectors(
    profiles: profiles,
    selected: selected,
  );
  return [
    for (final c in catalog)
      if (isInvestmentConnector(c) ? offer : !investmentOnly) c,
  ];
}

/// The display name of the connector [id]: the catalog's name, else the id.
String connectorName(List<ConnectorManifest>? catalog, String id) =>
    catalog?.where((c) => c.id == id).firstOrNull?.name ?? id;
