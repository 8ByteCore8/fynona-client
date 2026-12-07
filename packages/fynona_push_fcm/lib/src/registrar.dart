import 'dart:async';

import 'package:fynona_core/fynona_core.dart';

/// The Firebase Messaging calls [FirebasePushRegistrar] needs, so tests can
/// replace Firebase with a fake.
abstract interface class MessagingBackend {
  /// The permission as it is now, without asking.
  Future<PushPermission> permission();

  /// Asks the user for permission.
  Future<PushPermission> requestPermission();

  /// The current token; may ask the platform for one.
  Future<String?> token();

  /// Every new token.
  Stream<String> get tokenRefreshes;

  /// The data of pushes that arrive in the foreground.
  Stream<Map<String, Object?>> get foreground;

  /// The data of pushes tapped while the app ran in the background.
  Stream<Map<String, Object?>> get opened;

  /// The data of the push that started the app, if one did.
  Future<Map<String, Object?>?> initial();
}

/// The push channel over Firebase Cloud Messaging (M7, D1): Android, iOS
/// and the web. Only `data` of a push is read; pushes that are not ours
/// are dropped (see [PushMessage.fromData]).
final class FirebasePushRegistrar implements PushRegistrar {
  FirebasePushRegistrar(this._backend);

  final MessagingBackend _backend;

  @override
  Future<PushPermission> permission() => _backend.permission();

  @override
  Future<PushPermission> requestPermission() => _backend.requestPermission();

  /// The token only once the user allowed notifications: asking for one
  /// earlier would show the browser's permission prompt at launch.
  @override
  Future<String?> token() async {
    try {
      if (await _backend.permission() != PushPermission.granted) return null;
      return await _backend.token();
    } on Object {
      return null;
    }
  }

  @override
  Stream<String?> get tokenRefreshes => _backend.tokenRefreshes;

  @override
  Stream<PushMessage> get foregroundMessages => _parse(_backend.foreground);

  /// The cold-start push first; taps that come while it is read wait
  /// behind it instead of being lost.
  @override
  Stream<PushMessage> get openedMessages {
    late final StreamController<Map<String, Object?>> controller;
    StreamSubscription<Map<String, Object?>>? taps;
    controller = StreamController(
      onListen: () {
        List<Map<String, Object?>>? waiting = [];
        taps = _backend.opened.listen(
          (data) => waiting == null ? controller.add(data) : waiting!.add(data),
          onError: controller.addError,
        );
        _backend
            .initial()
            .then<void>((first) {
              if (first != null) controller.add(first);
            }, onError: (Object _) {})
            .whenComplete(() {
              waiting?.forEach(controller.add);
              waiting = null;
            });
      },
      onCancel: () => taps?.cancel(),
    );
    return _parse(controller.stream);
  }

  static Stream<PushMessage> _parse(Stream<Map<String, Object?>> data) => data
      .map(PushMessage.fromData)
      .where((message) => message != null)
      .cast<PushMessage>();
}

/// How long the app waits for Firebase at launch before it goes on without
/// pushes.
const firebaseStartTimeout = Duration(seconds: 10);

/// Starts Firebase with [initialize] and returns its channel; on any
/// failure (no options, no config file, no network for the web SDK) the
/// app keeps [NoopPushRegistrar] and starts as without push.
Future<PushRegistrar> startPushRegistrar({
  required Future<void> Function() initialize,
  required MessagingBackend Function() backend,
  Duration timeout = firebaseStartTimeout,
}) async {
  try {
    await initialize().timeout(timeout);
    return FirebasePushRegistrar(backend());
  } on Object {
    return const NoopPushRegistrar();
  }
}
