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

/// The display name of the connector [id]: the catalog's name, else the id.
String connectorName(List<ConnectorManifest>? catalog, String id) =>
    catalog?.where((c) => c.id == id).firstOrNull?.name ?? id;
