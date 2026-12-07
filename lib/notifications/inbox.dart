import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;

import '../api/api.dart';
import '../auth/auth.dart';
import '../finance/links.dart';
import '../finance/overview.dart' show noRetry;
import '../shell/router.dart';

/// One entry of the inbox; the API's `Notification`, named apart from
/// Flutter's `Notification` for the widget files.
typedef InboxItem = Notification;

/// Notifications read per page of the inbox (the server's default).
const inboxPageSize = 20;

/// Unread notifications read for the count: a full page shows as
/// [unreadCountCap]+.
const unreadCountLimit = 100;

/// The largest count the badge spells out.
const unreadCountCap = 99;

/// Ще → Сповіщення: the inbox page by page, newest first, with the
/// server's title and body in [language] (`uk`, `ru`, `en`, D3).
class InboxNotifier extends PagedNotifier<InboxItem> {
  InboxNotifier(this.language);

  final String language;

  @override
  void watchContext() {}

  @override
  Future<(List<InboxItem>, String?)> fetch(String? cursor) async {
    final page = await ref
        .read(apiTransportProvider)
        .listNotifications(
          cursor: cursor,
          limit: inboxPageSize,
          language: language,
        );
    return (page.items, page.nextCursor);
  }
}

/// The inbox in the app language, read again on every visit.
final inboxProvider = NotifierProvider.autoDispose
    .family<InboxNotifier, Paged<InboxItem>, String>(InboxNotifier.new);

/// The unread notifications in the app language, newest first, at most
/// [unreadCountLimit]: the Ще badge counts them and the in-app banner shows
/// the newest. Empty while signed out.
final unreadNotificationsProvider = FutureProvider.autoDispose
    .family<List<InboxItem>, String>((ref, language) async {
      if (ref.watch(authStateProvider) != AuthState.signedIn) return const [];
      final page = await ref
          .watch(apiTransportProvider)
          .listNotifications(
            unread: true,
            limit: unreadCountLimit,
            language: language,
          );
      return page.items;
    }, retry: noRetry);

/// The badge text of [count] unread notifications; null when there are
/// none.
String? unreadBadge(int count) => switch (count) {
  <= 0 => null,
  > unreadCountCap => '$unreadCountCap+',
  _ => '$count',
};

/// Where a notification of [kind] about [data] leads (D11): its connection,
/// the FOP card of its profile in Аналітика, the exports, the operation of
/// a large inflow. A missing id or an unknown kind opens the inbox. A row,
/// the in-app banner and a push tap all go through here.
String routeForNotification(String kind, Map<String, String> data) {
  String? id(String key) => switch (data[key]) {
    final value? when value.isNotEmpty => value,
    _ => null,
  };
  return switch (kind) {
    'connection_attention' => switch (id('connection_id')) {
      final connection? => connectionPath(connection),
      null => notificationsInboxPath,
    },
    'fop_limit' => switch (id('profile_id')) {
      final profile? => analyticsProfilePath(profile),
      null => analyticsPath,
    },
    'export_ready' => exportsPath,
    'large_inflow' => switch (id('transaction_id')) {
      final operation? => operationPath(operation),
      null => notificationsInboxPath,
    },
    _ => notificationsInboxPath,
  };
}

/// Marks [item] read unless it is, then refreshes the inbox and the count.
/// Uses [container], not a widget's ref: the tapped row's screen may be
/// gone by the time the server answers.
Future<void> markInboxItemRead(
  ProviderContainer container,
  InboxItem item,
) async {
  if (item.readAt != null) return;
  try {
    await container.read(apiTransportProvider).markNotificationRead(item.id);
  } on Object {
    // Still unread on the server; the list shows it so.
  }
  container
    ..invalidate(inboxProvider)
    ..invalidate(unreadNotificationsProvider);
}

/// Marks every notification read, then refreshes the inbox and the count.
Future<void> markAllInboxRead(ProviderContainer container) async {
  try {
    await container.read(apiTransportProvider).markAllNotificationsRead();
  } finally {
    container
      ..invalidate(inboxProvider)
      ..invalidate(unreadNotificationsProvider);
  }
}

/// Opens where [item] leads with [go] and marks it read.
void openInboxItem(
  ProviderContainer container,
  InboxItem item,
  void Function(String location) go,
) {
  go(routeForNotification(item.kind.toJson(), item.data));
  unawaited(markInboxItemRead(container, item));
}
