import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;

import '../api/live.dart';
import '../finance/analytics.dart';
import '../finance/connections.dart';
import '../finance/dashboard.dart';
import '../finance/exports.dart';
import '../finance/finance.dart';
import '../finance/investments.dart';
import '../finance/links.dart';
import '../finance/operations.dart';
import '../finance/overview.dart';
import '../finance/portfolio.dart';
import '../finance/wallet_discovery.dart';
import '../notifications/inbox.dart';

/// How long events are gathered before the screens refetch once: a sync
/// books many operations in a burst.
const liveCoalesceWindow = Duration(milliseconds: 300);

/// Kinds whose change moves the ledger: operations, balances and Огляд.
const _ledgerKinds = {'transaction', 'import', 'link', 'account', 'profile'};

/// Keeps the visible screens fresh from the live event stream (API-42,
/// CLI-6): an event invalidates the providers of its resource kind, so the
/// screens re-read it by REST; nothing is taken from the event itself
/// (CLI-1). A `resync` reloads everything. The stream runs while the app is
/// in the foreground and pauses in the background.
class LiveUpdates extends ConsumerStatefulWidget {
  const LiveUpdates({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<LiveUpdates> createState() => _LiveUpdatesState();
}

class _LiveUpdatesState extends ConsumerState<LiveUpdates> {
  late final AppLifecycleListener _lifecycle;
  EventStream? _stream;
  StreamSubscription<LiveEvent>? _events;
  Timer? _flush;
  final _kinds = <String>{};
  bool _resync = false;

  bool get _foreground => switch (WidgetsBinding.instance.lifecycleState) {
    AppLifecycleState.hidden ||
    AppLifecycleState.paused ||
    AppLifecycleState.detached => false,
    _ => true,
  };

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onStateChange: (_) => _follow());
    ref.listenManual<EventStream?>(
      liveEventsProvider,
      (_, next) => _attach(next),
      fireImmediately: true,
    );
  }

  void _attach(EventStream? stream) {
    unawaited(_events?.cancel());
    _stream = stream;
    _events = stream?.events.listen(_onEvent);
    _follow();
  }

  /// Runs the stream in the foreground only (CLI-6).
  void _follow() {
    final stream = _stream;
    if (stream == null) return;
    if (_foreground) {
      stream.resume();
    } else {
      stream.pause();
    }
  }

  void _onEvent(LiveEvent event) {
    if (event.isResync) {
      _resync = true;
    } else if (event.kind case final kind?) {
      _kinds.add(kind);
    }
    _flush ??= Timer(liveCoalesceWindow, _apply);
  }

  void _apply() {
    _flush = null;
    if (!mounted) return;
    final all = _resync;
    bool any(Iterable<String> kinds) => all || kinds.any(_kinds.contains);
    if (any(const ['profile'])) {
      ref.invalidate(financeProfilesProvider);
      ref.invalidate(financeProfileProvider);
      ref.invalidate(regimesProvider);
    }
    if (any(const ['account', 'profile', 'connection'])) {
      ref.invalidate(allAccountsProvider);
      ref.invalidate(accountsProvider);
    }
    if (any(_ledgerKinds)) {
      ref.invalidate(balancesProvider);
      ref.invalidate(operationsProvider);
      ref.invalidate(transactionProvider);
      ref.invalidate(linksProvider);
      ref.invalidate(operationLinksProvider);
      ref.invalidate(reconciliationProvider);
      ref.invalidate(unmatchedReceiptsProvider);
      ref.invalidate(capitalProvider);
      ref.invalidate(recentOperationsProvider);
      ref.invalidate(accountBalancesProvider);
      ref.invalidate(holdingsProvider);
      ref.invalidate(lotsProvider);
      ref.invalidate(provisionalTradesProvider);
      ref.invalidate(pricesProvider);
      ref.invalidate(portfolioProvider);
      ref.invalidate(cashFlowProvider);
      ref.invalidate(categoryTotalsProvider);
      ref.invalidate(capitalHistoryProvider);
      ref.invalidate(fopTurnoverProvider);
      ref.invalidate(transactionTotalsProvider);
      invalidateDashboardData(ref);
    }
    if (all) {
      ref.invalidate(dashboardLayoutProvider);
      ref.invalidate(dashboardCatalogProvider);
    }
    if (any(const ['export'])) ref.invalidate(transactionExportsProvider);
    if (any(const ['notification'])) {
      ref.invalidate(inboxProvider);
      ref.invalidate(unreadNotificationsProvider);
    }
    if (any(const ['connection', 'sync_run'])) {
      ref.invalidate(connectionsProvider);
      ref.invalidate(connectionProvider);
      ref.invalidate(connectionAccountsProvider);
      ref.invalidate(discoveredAssetsProvider);
      ref.invalidate(ignoredAssetsProvider);
      ref.invalidate(waitingAssetsProvider);
    }
    _kinds.clear();
    _resync = false;
  }

  @override
  void dispose() {
    _flush?.cancel();
    unawaited(_events?.cancel());
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
