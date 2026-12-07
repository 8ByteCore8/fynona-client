/// Whether this installation may show pushes.
enum PushPermission {
  /// The user allowed notifications.
  granted,

  /// Not allowed (yet); asking again may help.
  denied,

  /// This build has no push channel (desktop, web without keys, tests).
  unavailable,
}

/// One push as the app reads it (M7): the `kind`, the `notification_id` of
/// its inbox row and the opaque ids in [data]. Title and body are never
/// read from a push; the app reads the row by REST.
final class PushMessage {
  const PushMessage({
    required this.kind,
    required this.notificationId,
    required this.data,
  });

  /// The push of a raw data map, or null when it is not one of ours: no
  /// `kind` or `notification_id`, or a value that is not a string.
  static PushMessage? fromData(Map<String, Object?> raw) {
    final data = <String, String>{};
    for (final MapEntry(:key, :value) in raw.entries) {
      if (value is! String) return null;
      data[key] = value;
    }
    final kind = data['kind'];
    final id = data['notification_id'];
    if (kind == null || kind.isEmpty || id == null || id.isEmpty) return null;
    return PushMessage(kind: kind, notificationId: id, data: data);
  }

  final String kind;
  final String notificationId;

  /// Every key of the push: `kind`, `notification_id` and `*_id` ids.
  final Map<String, String> data;
}

/// The platform's push channel (M7): permission, the current token, its
/// refreshes and the pushes that arrive. Pushes carry only ids; the app
/// reads the rest by REST.
abstract interface class PushRegistrar {
  /// The permission as it is now, without asking.
  Future<PushPermission> permission();

  /// Asks the user for permission where the platform allows asking.
  Future<PushPermission> requestPermission();

  /// The current push token, or null without permission or channel. Never
  /// asks for permission.
  Future<String?> token();

  /// Every new token of this installation (null when it was revoked).
  Stream<String?> get tokenRefreshes;

  /// Pushes that arrive while the app is in the foreground.
  Stream<PushMessage> get foregroundMessages;

  /// Pushes the user tapped to open the app, from the background or from a
  /// cold start (that one first).
  Stream<PushMessage> get openedMessages;
}

/// The registrar of builds without a push channel: desktop, web without
/// keys, tests and CI. It never has a token or a push.
final class NoopPushRegistrar implements PushRegistrar {
  const NoopPushRegistrar();

  @override
  Future<PushPermission> permission() async => PushPermission.unavailable;

  @override
  Future<PushPermission> requestPermission() async =>
      PushPermission.unavailable;

  @override
  Future<String?> token() async => null;

  @override
  Stream<String?> get tokenRefreshes => const Stream.empty();

  @override
  Stream<PushMessage> get foregroundMessages => const Stream.empty();

  @override
  Stream<PushMessage> get openedMessages => const Stream.empty();
}
