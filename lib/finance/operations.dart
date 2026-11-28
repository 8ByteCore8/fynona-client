import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;

import '../api/api.dart';
import '../auth/auth.dart';
import 'finance.dart';

/// Operations asked for per page (API-32).
const operationsPageSize = 50;

/// The Операції filters (CLI-21); every field null is «everything».
final class OperationFilter {
  const OperationFilter({
    this.accountId,
    this.categoryId,
    this.kind,
    this.from,
    this.to,
  });

  final String? accountId;
  final String? categoryId;
  final OperationKind? kind;

  /// First and last local date, `YYYY-MM-DD`, inclusive (DOM-12).
  final String? from;
  final String? to;

  /// How many filters are set.
  int get count =>
      [accountId, categoryId, kind, from ?? to].where((v) => v != null).length;

  @override
  bool operator ==(Object other) =>
      other is OperationFilter &&
      other.accountId == accountId &&
      other.categoryId == categoryId &&
      other.kind?.toJson() == kind?.toJson() &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode =>
      Object.hash(accountId, categoryId, kind?.toJson(), from, to);
}

/// The filters of Операції; a new profile context starts unfiltered, since
/// accounts and categories belong to a profile.
class OperationFilterNotifier extends Notifier<OperationFilter> {
  @override
  OperationFilter build() {
    ref.watch(selectedProfileProvider);
    return const OperationFilter();
  }

  void set(OperationFilter filter) => state = filter;
}

final operationFilterProvider =
    NotifierProvider<OperationFilterNotifier, OperationFilter>(
      OperationFilterNotifier.new,
    );

/// The operations read so far, newest first, and where the next page is.
final class OperationsPage {
  const OperationsPage({
    this.items = const [],
    this.nextCursor,
    this.started = false,
    this.loading = false,
    this.error,
  });

  final List<Transaction> items;
  final String? nextCursor;

  /// Whether the first page has arrived.
  final bool started;
  final bool loading;
  final Object? error;

  bool get hasMore => !started || nextCursor != null;

  OperationsPage copyWith({
    List<Transaction>? items,
    String? nextCursor,
    bool? started,
    bool? loading,
    Object? error,
  }) => OperationsPage(
    items: items ?? this.items,
    nextCursor: nextCursor,
    started: started ?? this.started,
    loading: loading ?? this.loading,
    error: error,
  );
}

/// `GET /v1/transactions` for the selected profile and the filters, read page
/// by page with the server's cursor (CLI-20); a new context starts over.
class OperationsNotifier extends Notifier<OperationsPage> {
  int _generation = 0;

  @override
  OperationsPage build() {
    _generation++;
    ref.watch(apiTransportProvider);
    ref.watch(selectedProfileProvider);
    ref.watch(operationFilterProvider);
    if (ref.watch(authStateProvider) != AuthState.signedIn) {
      return const OperationsPage(started: true);
    }
    unawaited(Future.microtask(loadMore));
    return const OperationsPage();
  }

  /// Reads the next page unless one is on its way or there is none.
  Future<void> loadMore() async {
    final current = state;
    if (current.loading || !current.hasMore) return;
    final generation = _generation;
    state = current.copyWith(loading: true, nextCursor: current.nextCursor);
    final profileId = ref.read(selectedProfileProvider);
    final filter = ref.read(operationFilterProvider);
    try {
      final page = await ref
          .read(apiTransportProvider)
          .call(
            (api) => api.transactions.listTransactions(
              profileId: profileId,
              accountId: filter.accountId,
              categoryId: filter.categoryId,
              kind: filter.kind,
              from: filter.from,
              to: filter.to,
              limit: operationsPageSize,
              cursor: current.nextCursor,
            ),
          );
      if (generation != _generation) return;
      state = OperationsPage(
        items: [...current.items, ...page.items],
        nextCursor: page.nextCursor,
        started: true,
      );
    } on Object catch (e) {
      if (generation != _generation) return;
      state = current.copyWith(error: e, nextCursor: current.nextCursor);
    }
  }

  /// Reads the list again from the first page.
  void reload() => ref.invalidateSelf();
}

final operationsProvider = NotifierProvider<OperationsNotifier, OperationsPage>(
  OperationsNotifier.new,
);

/// One operation with its version for `If-Match` (API-23).
final transactionProvider = FutureProvider.autoDispose
    .family<Versioned<Transaction>, String>(
      (ref, id) => ref.watch(apiTransportProvider).getVersionedTransaction(id),
    );

/// The money accounts of every profile, for names and filters; empty while
/// signed out.
final allAccountsProvider = FutureProvider<List<Account>>((ref) async {
  if (ref.watch(authStateProvider) != AuthState.signedIn) return const [];
  final transport = ref.watch(apiTransportProvider);
  final list = await transport.call((api) => api.accounts.listAccounts());
  return list.items;
});

/// The category trees of every profile, parents before children (DOM-30);
/// empty while signed out.
final categoriesProvider = FutureProvider<List<Category>>((ref) async {
  if (ref.watch(authStateProvider) != AuthState.signedIn) return const [];
  final transport = ref.watch(apiTransportProvider);
  final list = await transport.call((api) => api.categories.listCategories());
  return list.items;
});

/// The category rules of every profile in the order they are tried (DOM-32).
final categoryRulesProvider = FutureProvider<List<CategoryRule>>((ref) async {
  if (ref.watch(authStateProvider) != AuthState.signedIn) return const [];
  final transport = ref.watch(apiTransportProvider);
  final list = await transport.call(
    (api) => api.categories.listCategoryRules(),
  );
  return list.items;
});

/// Whether operations on [account] are the user's own (DOM-15, DOM-16).
bool isManual(Account? account) => account?.source == AccountSource.manual;

/// The category of an operation [kind]: income and expense only.
CategoryKind? categoryKindOf(OperationKind kind) => switch (kind) {
  OperationKind.income => CategoryKind.income,
  OperationKind.expense => CategoryKind.expense,
  _ => null,
};

/// [categories] ordered as a tree with each one's depth; parents come
/// before children on the wire already, so this keeps siblings together.
List<(Category, int)> categoryTree(List<Category> categories) {
  final children = <String?, List<Category>>{};
  final ids = {for (final c in categories) c.id};
  for (final c in categories) {
    final parent = ids.contains(c.parentId) ? c.parentId : null;
    (children[parent] ??= []).add(c);
  }
  final out = <(Category, int)>[];
  void walk(String? parent, int depth) {
    for (final c in children[parent] ?? const <Category>[]) {
      out.add((c, depth));
      walk(c.id, depth + 1);
    }
  }

  walk(null, 0);
  return out;
}
