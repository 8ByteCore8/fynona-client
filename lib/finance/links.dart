import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;

import '../account/account.dart' show newIdempotencyKey;
import '../api/api.dart';
import '../auth/auth.dart';
import 'finance.dart';
import 'operations.dart';
import 'overview.dart';

/// Items asked for per page of a cursor list (API-31).
const linksPageSize = 50;

/// The items of a cursor list read so far and where the next page is.
final class Paged<T> {
  const Paged({
    this.items = const [],
    this.nextCursor,
    this.started = false,
    this.loading = false,
    this.error,
  });

  final List<T> items;
  final String? nextCursor;

  /// Whether the first page has arrived.
  final bool started;
  final bool loading;
  final Object? error;

  bool get hasMore => !started || nextCursor != null;
}

/// A server list read page by page with its cursor; a new context (profile,
/// filter, session) starts over.
abstract class PagedNotifier<T> extends Notifier<Paged<T>> {
  int _generation = 0;

  /// Watches what the list depends on; called on every rebuild.
  void watchContext();

  /// One page from [cursor] (null is the first): its items and the next
  /// cursor.
  Future<(List<T>, String?)> fetch(String? cursor);

  @override
  Paged<T> build() {
    _generation++;
    ref.watch(apiTransportProvider);
    watchContext();
    if (ref.watch(authStateProvider) != AuthState.signedIn) {
      return Paged<T>(started: true);
    }
    unawaited(Future.microtask(loadMore));
    return Paged<T>();
  }

  /// Reads the next page unless one is on its way or there is none.
  Future<void> loadMore() async {
    final current = state;
    if (current.loading || !current.hasMore) return;
    final generation = _generation;
    state = Paged(
      items: current.items,
      nextCursor: current.nextCursor,
      started: current.started,
      loading: true,
    );
    try {
      final (items, next) = await fetch(current.nextCursor);
      if (generation != _generation) return;
      state = Paged(
        items: [...current.items, ...items],
        nextCursor: next,
        started: true,
      );
    } on Object catch (e) {
      if (generation != _generation) return;
      state = Paged(
        items: current.items,
        nextCursor: current.nextCursor,
        started: current.started,
        error: e,
      );
    }
  }

  /// Reads the list again from the first page.
  void reload() => ref.invalidateSelf();
}

/// Only the suggestions (`suggested`) or every link in «Перекази».
class LinkFilterNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool suggestedOnly) => state = suggestedOnly;
}

final linkSuggestedOnlyProvider = NotifierProvider<LinkFilterNotifier, bool>(
  LinkFilterNotifier.new,
);

/// «Перекази»: the links of the selected profile context, newest first
/// (DOM-40…DOM-44).
class LinksNotifier extends PagedNotifier<Link> {
  @override
  void watchContext() {
    ref.watch(selectedProfileProvider);
    ref.watch(linkSuggestedOnlyProvider);
  }

  @override
  Future<(List<Link>, String?)> fetch(String? cursor) async {
    final page = await ref
        .read(apiTransportProvider)
        .call(
          (api) => api.links.listLinks(
            profileId: ref.read(selectedProfileProvider),
            status: ref.read(linkSuggestedOnlyProvider)
                ? LinkStatus.suggested
                : null,
            limit: linksPageSize,
            cursor: cursor,
          ),
        );
    return (page.items, page.nextCursor);
  }
}

final linksProvider = NotifierProvider<LinksNotifier, Paged<Link>>(
  LinksNotifier.new,
);

/// The service account shown in Звірка; null is both (DOM-43).
class ReconciliationScopeNotifier extends Notifier<ReconciliationScope?> {
  @override
  ReconciliationScope? build() => null;

  void set(ReconciliationScope? scope) => state = scope;
}

final reconciliationScopeProvider =
    NotifierProvider<ReconciliationScopeNotifier, ReconciliationScope?>(
      ReconciliationScopeNotifier.new,
    );

/// Звірка: what is left unreconciled on «В пути» and «Расчёты с
/// эквайрингом» in the selected profile context, oldest first (DOM-43).
class ReconciliationNotifier extends PagedNotifier<Unreconciled> {
  @override
  void watchContext() {
    ref.watch(selectedProfileProvider);
    ref.watch(reconciliationScopeProvider);
  }

  @override
  Future<(List<Unreconciled>, String?)> fetch(String? cursor) async {
    final page = await ref
        .read(apiTransportProvider)
        .call(
          (api) => api.links.listReconciliation(
            profileId: ref.read(selectedProfileProvider),
            scope: ref.read(reconciliationScopeProvider),
            limit: linksPageSize,
            cursor: cursor,
          ),
        );
    return (page.items, page.nextCursor);
  }
}

final reconciliationProvider =
    NotifierProvider<ReconciliationNotifier, Paged<Unreconciled>>(
      ReconciliationNotifier.new,
    );

/// Whether Звірка shows the receipts whose card payment no acquiring
/// payment matched (DOM-53) instead of the service accounts.
class ReconciliationReceiptsNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool receipts) => state = receipts;
}

final reconciliationReceiptsProvider =
    NotifierProvider<ReconciliationReceiptsNotifier, bool>(
      ReconciliationReceiptsNotifier.new,
    );

/// Звірка → «Чеки без платежу»: receipts with an unmatched card payment in
/// the selected profile context, oldest first (DOM-53).
class UnmatchedReceiptsNotifier extends PagedNotifier<Receipt> {
  @override
  void watchContext() => ref.watch(selectedProfileProvider);

  @override
  Future<(List<Receipt>, String?)> fetch(String? cursor) async {
    final page = await ref
        .read(apiTransportProvider)
        .call(
          (api) => api.links.listUnmatchedReceipts(
            profileId: ref.read(selectedProfileProvider),
            limit: linksPageSize,
            cursor: cursor,
          ),
        );
    return (page.items, page.nextCursor);
  }
}

final unmatchedReceiptsProvider =
    NotifierProvider<UnmatchedReceiptsNotifier, Paged<Receipt>>(
      UnmatchedReceiptsNotifier.new,
    );

/// The links of one operation, suggestions included (DOM-41).
final operationLinksProvider = FutureProvider.autoDispose
    .family<List<Link>, String>((ref, operationId) async {
      final page = await ref
          .watch(apiTransportProvider)
          .call(
            (api) => api.links.listLinks(operationId: operationId, limit: 200),
          );
      return page.items;
    }, retry: noRetry);

/// What the user can do with a link (DOM-44).
enum LinkAction { confirm, reject, breakLink }

/// The actions [link]'s status allows: a suggestion or an automatic link is
/// confirmed or rejected, an active one is broken.
List<LinkAction> linkActions(Link link) => switch (link.status) {
  LinkStatus.suggested => const [LinkAction.confirm, LinkAction.reject],
  LinkStatus.auto => const [
    LinkAction.confirm,
    LinkAction.reject,
    LinkAction.breakLink,
  ],
  LinkStatus.confirmed => const [LinkAction.breakLink],
  _ => const [],
};

/// Whether [link] holds its operations (`auto` or `confirmed`).
bool isActiveLink(Link link) =>
    link.status == LinkStatus.auto || link.status == LinkStatus.confirmed;

/// Runs [action] on [link]; each tap is its own request, and the transport
/// keeps its key on retries (API-20). Everything that shows the operations,
/// their links or what is unreconciled is read again.
Future<void> runLinkAction(WidgetRef ref, Link link, LinkAction action) async {
  final transport = ref.read(apiTransportProvider);
  final key = newIdempotencyKey();
  await transport.call<void>(
    (api) => switch (action) {
      LinkAction.confirm => api.links.confirmLink(
        id: link.id,
        idempotencyKey: key,
      ),
      LinkAction.reject => api.links.rejectLink(
        id: link.id,
        idempotencyKey: key,
      ),
      LinkAction.breakLink => api.links.breakLink(
        id: link.id,
        idempotencyKey: key,
      ),
    },
  );
  refreshLinked(ref, [for (final leg in link.legs) leg.operationId]);
}

/// Reads again what a link change touches: its [operationIds], their links,
/// the lists and Огляд.
void refreshLinked(WidgetRef ref, Iterable<String> operationIds) {
  for (final id in operationIds) {
    ref.invalidate(transactionProvider(id));
    ref.invalidate(operationLinksProvider(id));
  }
  ref.read(linksProvider.notifier).reload();
  ref.read(reconciliationProvider.notifier).reload();
  ref.read(operationsProvider.notifier).reload();
  refreshOverview(ref);
}
