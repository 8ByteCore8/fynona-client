import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;

import '../api/api.dart';
import '../auth/auth.dart';
import '../notifications/inbox.dart';

/// Acts on the pushes of [registrar] while the app runs (M7, D11). A push
/// in the foreground only refreshes the inbox and the unread count, so the
/// in-app banner shows the new row; a tapped push opens
/// [routeForNotification] of its `kind` and ids and marks its row read by
/// `notification_id`. Title, body and amounts are never read from a push.
final class PushMessageHandler {
  PushMessageHandler({
    required this.registrar,
    required this.refresh,
    required this.go,
    required this.markRead,
  });

  final PushRegistrar registrar;

  /// Reads the inbox and the unread notifications again.
  final void Function() refresh;

  /// Opens a location of the app.
  final void Function(String location) go;

  /// Marks the notification of this id read.
  final Future<void> Function(String notificationId) markRead;

  final _subscriptions = <StreamSubscription<PushMessage>>[];

  /// Starts listening; a broken stream is left alone.
  void start() {
    _subscriptions
      ..add(registrar.foregroundMessages.listen(_foreground, onError: _ignore))
      ..add(registrar.openedMessages.listen(_opened, onError: _ignore));
  }

  void _foreground(PushMessage message) => refresh();

  void _opened(PushMessage message) {
    go(routeForNotification(message.kind, message.data));
    unawaited(markRead(message.notificationId));
  }

  static void _ignore(Object error) {}

  void dispose() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
  }
}

/// Reads the inbox and the unread count again after a push.
void refreshInbox(ProviderContainer container) => container
  ..invalidate(inboxProvider)
  ..invalidate(unreadNotificationsProvider);

/// Marks the notification of a tapped push read once the session is known
/// (a cold start resumes it first); signed out, nothing is marked. Then
/// refreshes the inbox and the count.
Future<void> markPushRead(ProviderContainer container, String id) async {
  var state = container.read(authStateProvider);
  if (state == AuthState.unknown) {
    final known = Completer<AuthState>();
    final subscription = container.listen(authStateProvider, (_, next) {
      if (next != AuthState.unknown && !known.isCompleted) known.complete(next);
    });
    state = await known.future;
    subscription.close();
  }
  if (state != AuthState.signedIn) return;
  try {
    await container.read(apiTransportProvider).markNotificationRead(id);
  } on Object {
    // Still unread on the server; the inbox shows it so.
  }
  refreshInbox(container);
}
