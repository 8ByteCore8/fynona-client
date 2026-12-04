import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../account/account.dart' show newIdempotencyKey;
import '../../api/api.dart';
import '../../api/live.dart';
import '../../finance/connections.dart';
import '../../finance/finance.dart';
import '../../finance/investments.dart';
import '../../finance/links.dart';
import '../../finance/operations.dart';
import '../../finance/overview.dart';
import '../../finance/wallet_discovery.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shell/router.dart';
import '../account/account_widgets.dart';
import '../auth/auth_widgets.dart';
import '../profiles/profile_labels.dart';
import 'connection_dialogs.dart';

/// Key of the Підключення header surface (work-zone tests measure it).
const connectionsHeaderKey = ValueKey('connections-header');

/// Key of the Підключення scroll view.
const connectionsListKey = ValueKey('connections-list');

const connectionsAddKey = ValueKey('connections-add');
const connectionsEmptyKey = ValueKey('connections-empty');
const connectionsMasterKey = ValueKey('connections-master');
const connectionDetailKey = ValueKey('connection-detail');
const connectionStatusKey = ValueKey('connection-status');
const connectionSyncKey = ValueKey('connection-sync');
const connectionReauthKey = ValueKey('connection-reauth');
const connectionConfirmsKey = ValueKey('connection-confirms');
const connectionAccountsKey = ValueKey('connection-accounts');
const connectionDeleteKey = ValueKey('connection-delete');
const syncRunKey = ValueKey('sync-run');

ValueKey<String> connectionTileKey(String id) => ValueKey('connection-$id');
ValueKey<String> discoveredAccountKey(String id) =>
    ValueKey('discovered-account-$id');
ValueKey<String> waitingBadgeKey(String id) => ValueKey('waiting-$id');

/// How often an open sync run is read again while the live socket is down
/// (API-33); with the socket open, its events say when.
const syncPollInterval = Duration(seconds: 2);

/// The name of a connection status (INT-14); an unknown one shows its code.
String connectionStatusLabel(AppLocalizations l, ConnectionStatus status) =>
    switch (status) {
      ConnectionStatusKnown(:final value) => switch (value) {
        ConnectionStatusValue.active => l.connectionStatusActive,
        ConnectionStatusValue.needsReauth => l.connectionStatusNeedsReauth,
        ConnectionStatusValue.rateLimited => l.connectionStatusRateLimited,
        ConnectionStatusValue.error => l.connectionStatusError,
        ConnectionStatusValue.disabled => l.connectionStatusDisabled,
      },
      ConnectionStatusUnknown(:final rawValue) => rawValue,
    };

/// What a connection status means and what it needs from the user.
String connectionStatusHint(AppLocalizations l, ConnectionStatus status) =>
    switch (status) {
      ConnectionStatusKnown(:final value) => switch (value) {
        ConnectionStatusValue.active => l.connectionStatusActiveHint,
        ConnectionStatusValue.needsReauth => l.connectionStatusNeedsReauthHint,
        ConnectionStatusValue.rateLimited => l.connectionStatusRateLimitedHint,
        ConnectionStatusValue.error => l.connectionStatusErrorHint,
        ConnectionStatusValue.disabled => l.connectionStatusDisabledHint,
      },
      ConnectionStatusUnknown() => l.connectionStatusUnknownHint,
    };

IconData _statusIcon(ConnectionStatus status) => switch (status) {
  ConnectionStatus.active => Icons.check_circle_outline_rounded,
  ConnectionStatus.needsReauth => Icons.key_rounded,
  ConnectionStatus.rateLimited => Icons.hourglass_top_rounded,
  ConnectionStatus.error => Icons.error_outline_rounded,
  _ => Icons.block_rounded,
};

/// Reloads what a connection's accounts and operations feed.
void _refreshLedger(WidgetRef ref) {
  ref.invalidate(allAccountsProvider);
  ref.invalidate(accountsProvider);
  ref.read(operationsProvider.notifier).reload();
  ref.read(linksProvider.notifier).reload();
  ref.read(reconciliationProvider.notifier).reload();
  ref.invalidate(unmatchedReceiptsProvider);
  ref.invalidate(holdingsProvider);
  ref.invalidate(lotsProvider);
  ref.invalidate(provisionalTradesProvider);
  refreshDiscoveredAssets(ref);
  refreshOverview(ref);
}

/// Picks a connector and connects it (DOM-21); [connector] skips the
/// catalog, e.g. to enter credentials again; [investmentOnly] offers only
/// the investment connectors. Then the discovered accounts are assigned.
/// Returns the new connection.
Future<Connection?> connectFlow(
  BuildContext context,
  WidgetRef ref, {
  ConnectorManifest? connector,
  bool investmentOnly = false,
}) async {
  final chosen =
      connector ??
      await showConnectorPicker(context, investmentOnly: investmentOnly);
  if (chosen == null || !context.mounted) return null;
  final connection = await showConnectDialog(context, chosen);
  if (connection == null) return null;
  ref.invalidate(connectionsProvider);
  if (context.mounted) await showAssignDialog(context, connection.id);
  ref.invalidate(connectionAccountsProvider(connection.id));
  _refreshLedger(ref);
  return connection;
}

/// Ще → Підключення (CLI-12, DOM-20…DOM-23): the user's connections with
/// their status and the way to connect another. A compact window opens a
/// connection on its own screen; wider ones show the list and the chosen
/// connection side by side (CLI-13). The list follows the work-zone rule
/// (CLI-20, CLI-21): one collapsing header.
class ConnectionsScreen extends ConsumerStatefulWidget {
  const ConnectionsScreen({super.key});

  @override
  ConsumerState<ConnectionsScreen> createState() => _ConnectionsScreenState();
}

class _ConnectionsScreenState extends ConsumerState<ConnectionsScreen> {
  /// The connection in the detail pane of a wide window.
  String? _selected;

  void _open(String id, bool wide) {
    if (wide) {
      setState(() => _selected = id);
    } else {
      context.go(connectionPath(id));
    }
  }

  Future<void> _connect(bool wide) async {
    final connection = await connectFlow(context, ref);
    if (connection != null && mounted) _open(connection.id, wide);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colors = context.fynonaColors;
    final sizeClass = WindowSizeClass.of(MediaQuery.sizeOf(context).width);
    final wide = !sizeClass.usesBottomBar;
    final list = _ConnectionList(
      wide: wide,
      selected: wide ? _selected : null,
      onOpen: (id) => _open(id, wide),
      onConnect: () => _connect(wide),
    );
    final selected = _selected;
    // The tiles paint their ink on this Material, also inside a route
    // transition.
    return Material(
      type: MaterialType.transparency,
      child: !wide ? list : _masterDetail(l, colors, sizeClass, list, selected),
    );
  }

  Widget _masterDetail(
    AppLocalizations l,
    FynonaColors colors,
    WindowSizeClass sizeClass,
    Widget list,
    String? selected,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          key: connectionsMasterKey,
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
                    l.connectionsSelectHint,
                    style: FynonaTypography.body.copyWith(
                      color: colors.contentSecondary,
                    ),
                  ),
                )
              : ListView(
                  key: connectionDetailKey,
                  padding: const EdgeInsetsDirectional.only(
                    bottom: FynonaTokens.space24,
                  ),
                  children: [
                    ConnectionDetails(
                      key: ValueKey(selected),
                      id: selected,
                      onDeleted: () => setState(() => _selected = null),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _ConnectionList extends ConsumerWidget {
  const _ConnectionList({
    required this.wide,
    required this.selected,
    required this.onOpen,
    required this.onConnect,
  });

  final bool wide;
  final String? selected;
  final ValueChanged<String> onOpen;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final c = context.fynonaColors;
    final connections = ref.watch(connectionsProvider);
    final catalog = ref.watch(connectorsProvider).value;
    return CustomScrollView(
      key: connectionsListKey,
      slivers: [
        FynonaSliverHeader(
          surfaceKey: connectionsHeaderKey,
          wide: wide,
          title: Row(
            children: [
              BackButton(onPressed: () => context.go(morePath)),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    l.moreConnections,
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
            ListTile(
              key: connectionsAddKey,
              leading: const Icon(Icons.add_link_rounded),
              title: Text(l.connectionsAdd),
              onTap: onConnect,
            ),
            switch (connections) {
              AsyncData(:final value) when value.isEmpty => SectionBody(
                key: connectionsEmptyKey,
                child: Text(l.connectionsEmpty),
              ),
              AsyncData(:final value) => Column(
                children: [
                  for (final item in value)
                    ListTile(
                      key: connectionTileKey(item.id),
                      leading: Icon(_statusIcon(item.status)),
                      title: Text(connectorName(catalog, item.connector)),
                      subtitle: Text(connectionStatusLabel(l, item.status)),
                      trailing: _positionsConnector(catalog, item.connector)
                          ? _WaitingBadge(connection: item.id)
                          : null,
                      selected: item.id == selected,
                      onTap: () => onOpen(item.id),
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
                      onPressed: () => ref.invalidate(connectionsProvider),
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

/// Whether [connector] brings instruments, so its wallets can find tokens.
bool _positionsConnector(List<ConnectorManifest>? catalog, String connector) =>
    catalog?.where((c) => c.id == connector).any(isInvestmentConnector) ??
    false;

/// The number of found tokens of a connection's wallets that wait for a
/// decision (INT-6); nothing while there are none.
class _WaitingBadge extends ConsumerWidget {
  const _WaitingBadge({required this.connection});

  final String connection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waiting = ref.watch(waitingAssetsProvider(connection)).value ?? 0;
    if (waiting == 0) return const SizedBox.shrink();
    return Semantics(
      label: AppLocalizations.of(context).discoveredWaiting(waiting),
      excludeSemantics: true,
      child: Badge.count(
        key: waitingBadgeKey(connection),
        count: waiting,
        backgroundColor: context.fynonaColors.statusWarning,
      ),
    );
  }
}

/// One connection on its own screen (compact windows).
class ConnectionScreen extends ConsumerWidget {
  const ConnectionScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final connection = ref.watch(connectionProvider(id)).value;
    final catalog = ref.watch(connectorsProvider).value;
    return SettingsPage(
      title: connection == null
          ? l.moreConnections
          : connectorName(catalog, connection.connector),
      children: [
        ConnectionDetails(id: id, onDeleted: () => context.go(connectionsPath)),
      ],
    );
  }
}

/// A connection: its status with a human text and the action it needs
/// (INT-14), «Синхронізувати» with the state of the run (INT-12, API-33),
/// its discovered accounts and their assignment (DOM-21) and deletion
/// (DOM-23).
class ConnectionDetails extends ConsumerStatefulWidget {
  const ConnectionDetails({
    super.key,
    required this.id,
    required this.onDeleted,
  });

  final String id;
  final VoidCallback onDeleted;

  @override
  ConsumerState<ConnectionDetails> createState() => _ConnectionDetailsState();
}

class _ConnectionDetailsState extends ConsumerState<ConnectionDetails> {
  SyncRun? _run;
  Object? _syncError;
  _RunWatch? _watch;

  void _refresh() {
    ref.invalidate(connectionProvider(widget.id));
    ref.invalidate(connectionsProvider);
  }

  @override
  void dispose() {
    _watch?.cancel();
    super.dispose();
  }

  /// Starts a sync and reads the run whenever a live event says it changed;
  /// while the socket is down it reads it every [syncPollInterval] instead
  /// (INT-12, API-33, CLI-6).
  Future<void> _sync() async {
    final transport = ref.read(apiTransportProvider);
    setState(() => _syncError = null);
    // Listen before the run exists, so none of its events is missed.
    final watch = _watch = _RunWatch(ref.read(liveEventsProvider));
    try {
      var run = await transport.call(
        (api) => api.connections.createSyncRun(
          id: widget.id,
          idempotencyKey: newIdempotencyKey(),
        ),
      );
      if (!mounted) return;
      setState(() => _run = run);
      while (syncRunOpen(run)) {
        await watch.changed(run.id);
        if (!mounted) return;
        final id = run.id;
        run = await transport.call((api) => api.connections.getSyncRun(id: id));
        if (!mounted) return;
        setState(() => _run = run);
      }
      _refreshLedger(ref);
    } on Object catch (e) {
      if (mounted) setState(() => _syncError = e);
    } finally {
      watch.cancel();
      if (mounted) _refresh();
    }
  }

  /// New credentials for the same connection (INT-14); credentials of
  /// another customer can become a new connection instead.
  /// [confirmations] asks for an IBKR Trade Confirmation Query ID with them.
  Future<void> _reauth(
    Connection connection, {
    bool confirmations = false,
  }) async {
    final catalog = await ref.read(connectorsProvider.future);
    final connector = catalog
        .where((c) => c.id == connection.connector)
        .firstOrNull;
    if (connector == null || !mounted) return;
    final result = await showReauthDialog(
      context,
      connector,
      connection.id,
      confirmations: confirmations,
    );
    if (result == null || !mounted) return;
    if (result.connectNew) {
      await connectFlow(context, ref, connector: connector);
      return;
    }
    _refresh();
    ref.invalidate(connectionAccountsProvider(widget.id));
  }

  Future<void> _assign() async {
    final saved = await showAssignDialog(context, widget.id);
    ref.invalidate(connectionAccountsProvider(widget.id));
    if (saved ?? false) _refreshLedger(ref);
  }

  Future<void> _delete(String name) async {
    final l = AppLocalizations.of(context);
    final deleteData = await showDeleteConnectionDialog(context, name);
    if (deleteData == null || !mounted) return;
    try {
      await ref
          .read(apiTransportProvider)
          .call(
            (api) => api.connections.deleteConnection(
              id: widget.id,
              deleteData: deleteData,
              idempotencyKey: newIdempotencyKey(),
            ),
          );
    } on Object catch (e) {
      if (mounted) showNotice(context, problemText(l, e));
      return;
    }
    ref.invalidate(connectionsProvider);
    _refreshLedger(ref);
    widget.onDeleted();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final value = ref.watch(connectionProvider(widget.id));
    return switch (value) {
      AsyncData(:final value) => _body(context, l, value),
      AsyncError(:final error) => SectionBody(
        child: Row(
          children: [
            Expanded(child: AuthMessage(problemText(l, error), error: true)),
            TextButton(onPressed: _refresh, child: Text(l.commonRetry)),
          ],
        ),
      ),
      _ => const Padding(
        padding: EdgeInsetsDirectional.all(FynonaTokens.space16),
        child: Center(child: CircularProgressIndicator()),
      ),
    };
  }

  Widget _body(BuildContext context, AppLocalizations l, Connection c) {
    final colors = context.fynonaColors;
    final catalog = ref.watch(connectorsProvider).value;
    final name = connectorName(catalog, c.connector);
    // The connection's credentials are never returned (SEC-32): any IBKR
    // connection of a server that reads confirmations offers to add them.
    final confirms =
        c.connector == ibkrConnectorId &&
        c.status != ConnectionStatus.disabled &&
        catalog
                ?.where((m) => m.id == c.connector)
                .firstOrNull
                ?.freshIntervalSeconds !=
            null;
    final run = _run;
    final syncing = run != null && syncRunOpen(run);
    final lastSync = c.lastSyncAt;
    final nextSync = c.nextSyncAt;
    final secondary = FynonaTypography.body.copyWith(
      color: colors.contentSecondary,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          key: connectionStatusKey,
          leading: Icon(_statusIcon(c.status)),
          title: Semantics(
            header: true,
            child: Text(
              name,
              style: FynonaTypography.sectionTitle.copyWith(
                color: colors.contentPrimary,
              ),
            ),
          ),
          // Status changes arrive live (INT-14); screen readers hear them.
          subtitle: Semantics(
            liveRegion: true,
            child: Text(connectionStatusLabel(l, c.status)),
          ),
        ),
        SectionBody(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(connectionStatusHint(l, c.status), style: secondary),
              const SizedBox(height: FynonaTokens.space4),
              Text(
                lastSync == null
                    ? l.connectionNeverSynced
                    : l.connectionLastSync(formatDateTime(context, lastSync)),
                style: secondary,
              ),
              if (nextSync != null)
                Text(
                  l.connectionNextSync(formatDateTime(context, nextSync)),
                  style: secondary,
                ),
              const SizedBox(height: FynonaTokens.space12),
              Wrap(
                spacing: FynonaTokens.space8,
                runSpacing: FynonaTokens.space8,
                children: [
                  if (c.status == ConnectionStatus.needsReauth)
                    FilledButton.icon(
                      key: connectionReauthKey,
                      icon: const Icon(Icons.key_rounded),
                      label: Text(l.connectionReauth),
                      onPressed: () => _reauth(c),
                    ),
                  OutlinedButton.icon(
                    key: connectionSyncKey,
                    icon: const Icon(Icons.sync_rounded),
                    label: Text(l.connectionSync),
                    onPressed:
                        syncing ||
                            c.status == ConnectionStatus.needsReauth ||
                            c.status == ConnectionStatus.disabled
                        ? null
                        : _sync,
                  ),
                  if (confirms)
                    OutlinedButton.icon(
                      key: connectionConfirmsKey,
                      icon: const Icon(Icons.bolt_rounded),
                      label: Text(l.connectionAddConfirms),
                      onPressed: () => _reauth(c, confirmations: true),
                    ),
                  OutlinedButton.icon(
                    key: connectionAccountsKey,
                    icon: const Icon(Icons.account_balance_wallet_outlined),
                    label: Text(l.assignEdit),
                    onPressed: _assign,
                  ),
                  OutlinedButton.icon(
                    key: connectionDeleteKey,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.error,
                    ),
                    icon: const Icon(Icons.link_off_rounded),
                    label: Text(l.commonDelete),
                    onPressed: () => _delete(name),
                  ),
                ],
              ),
              if (run != null || _syncError != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    top: FynonaTokens.space12,
                  ),
                  child: _SyncRunView(run: run, error: _syncError),
                ),
            ],
          ),
        ),
        SectionTitle(l.assignTitle),
        _DiscoveredAccounts(id: widget.id),
      ],
    );
  }
}

/// Tells when a sync run may have changed: a live event of the run (or a
/// `resync`), or, while the socket is down, the next poll.
final class _RunWatch {
  _RunWatch(this._live) {
    _events = _live?.events.listen((event) {
      if (event.isResync) {
        _resynced = true;
      } else if (event.kind == 'sync_run' && event.resourceId != null) {
        _touched.add(event.resourceId!);
      } else {
        return;
      }
      _wake();
    });
    _connection = _live?.connectedChanges.listen((_) => _wake());
  }

  final EventStream? _live;
  StreamSubscription<LiveEvent>? _events;
  StreamSubscription<bool>? _connection;
  final _touched = <String>{};
  bool _resynced = false;
  Completer<void>? _signal;

  void _wake() {
    final signal = _signal;
    if (signal != null && !signal.isCompleted) signal.complete();
  }

  /// Completes once run [id] may have changed.
  Future<void> changed(String id) async {
    while (true) {
      if (_touched.remove(id) || _resynced) {
        _resynced = false;
        return;
      }
      final live = _live;
      if (live == null || !live.connected) {
        await Future<void>.delayed(syncPollInterval);
        return;
      }
      final signal = _signal = Completer<void>();
      await signal.future;
      if (_events == null) return;
    }
  }

  void cancel() {
    unawaited(_events?.cancel());
    unawaited(_connection?.cancel());
    _events = null;
    _wake();
  }
}

class _SyncRunView extends StatelessWidget {
  const _SyncRunView({required this.run, required this.error});

  final SyncRun? run;
  final Object? error;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final error = this.error;
    if (error != null) return AuthMessage(problemText(l, error), error: true);
    final run = this.run!;
    final open = syncRunOpen(run);
    final text = switch (run.status) {
      SyncRunStatus.queued => l.syncQueued,
      SyncRunStatus.running when run.counts.fetched > 0 => l.syncProgress(
        run.counts.fetched,
        run.counts.posted,
      ),
      SyncRunStatus.running => l.syncRunning,
      SyncRunStatus.succeeded => l.syncSucceeded(
        run.counts.posted,
        run.counts.duplicates,
      ),
      _ => l.syncFailed(run.errorCode ?? run.status.toJson()),
    };
    return Semantics(
      key: syncRunKey,
      liveRegion: true,
      child: Row(
        children: [
          if (open)
            const SizedBox.square(
              dimension: FynonaTokens.space16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          if (open) const SizedBox(width: FynonaTokens.space8),
          Expanded(
            child: AuthMessage(text, error: run.status == SyncRunStatus.failed),
          ),
        ],
      ),
    );
  }
}

class _DiscoveredAccounts extends ConsumerWidget {
  const _DiscoveredAccounts({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final accounts = ref.watch(connectionAccountsProvider(id));
    final profiles = ref.watch(financeProfilesProvider).value ?? const [];
    String state(ConnectionAccount a) => switch (a.state) {
      ConnectionAccountState.assigned =>
        profiles.where((p) => p.id == a.profileId).firstOrNull?.name ??
            l.connectionMark,
      ConnectionAccountState.ignored => l.assignIgnore,
      _ => l.assignHint,
    };
    return switch (accounts) {
      AsyncData(:final value) when value.isEmpty => SectionBody(
        child: Text(l.assignNone),
      ),
      AsyncData(:final value) => Column(
        children: [
          for (final a in value)
            ListTile(
              key: discoveredAccountKey(a.id),
              leading: Icon(switch (a.kind) {
                ConnectionAccountKind.card => Icons.credit_card_rounded,
                ConnectionAccountKind.acquiring => Icons.qr_code_2_rounded,
                ConnectionAccountKind.cash => Icons.point_of_sale_rounded,
                ConnectionAccountKind.brokerCash =>
                  Icons.candlestick_chart_outlined,
                ConnectionAccountKind.wallet =>
                  Icons.account_balance_wallet_outlined,
                _ => Icons.account_balance_rounded,
              }),
              title: Text(a.name),
              subtitle: Text([a.currency, state(a)].join(' · ')),
            ),
        ],
      ),
      AsyncError(:final error) => SectionBody(
        child: Row(
          children: [
            Expanded(child: AuthMessage(problemText(l, error), error: true)),
            TextButton(
              onPressed: () => ref.invalidate(connectionAccountsProvider(id)),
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
