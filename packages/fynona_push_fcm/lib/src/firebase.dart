import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:fynona_core/fynona_core.dart';

import '../firebase_options.dart';
import 'registrar.dart';

/// [MessagingBackend] over the real Firebase Messaging plugin.
final class FirebaseMessagingBackend implements MessagingBackend {
  FirebaseMessagingBackend({
    required this.vapidKey,
    FirebaseMessaging? messaging,
  }) : _messaging = messaging ?? FirebaseMessaging.instance;

  /// The web push key (VAPID) of the Firebase project; unused off the web.
  final String vapidKey;
  final FirebaseMessaging _messaging;

  static bool get _apple =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  static PushPermission _permission(NotificationSettings settings) =>
      switch (settings.authorizationStatus) {
        AuthorizationStatus.authorized ||
        AuthorizationStatus.provisional => PushPermission.granted,
        _ => PushPermission.denied,
      };

  @override
  Future<PushPermission> permission() async =>
      _permission(await _messaging.getNotificationSettings());

  @override
  Future<PushPermission> requestPermission() async =>
      _permission(await _messaging.requestPermission());

  /// On Apple platforms the FCM token needs the APNs token first; until
  /// APNs answers there is none, and the next refresh brings it.
  ///
  /// The registration token API stays on purpose: its replacement
  /// (`register`/`onRegistered`) yields a Firebase Installation ID, a
  /// different send target from the `token` the server sends to.
  @override
  Future<String?> token() async {
    if (_apple && await _messaging.getAPNSToken() == null) return null;
    // ignore: deprecated_member_use
    return _messaging.getToken(vapidKey: kIsWeb ? vapidKey : null);
  }

  @override
  // ignore: deprecated_member_use
  Stream<String> get tokenRefreshes => _messaging.onTokenRefresh;

  @override
  Stream<Map<String, Object?>> get foreground =>
      FirebaseMessaging.onMessage.map((message) => message.data);

  @override
  Stream<Map<String, Object?>> get opened =>
      FirebaseMessaging.onMessageOpenedApp.map((message) => message.data);

  @override
  Future<Map<String, Object?>?> initial() async =>
      (await _messaging.getInitialMessage())?.data;
}

/// Starts the Firebase channel with the options of
/// `lib/firebase_options.dart` (a stub that throws until `flutterfire
/// configure` replaces it). Without options, or on the web without a
/// [vapidKey], the app gets [NoopPushRegistrar].
Future<PushRegistrar> startFirebasePushRegistrar({required String vapidKey}) =>
    startPushRegistrar(
      initialize: () async {
        if (kIsWeb && vapidKey.isEmpty) {
          throw StateError('No VAPID key (FYNONA_FCM_VAPID_KEY).');
        }
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      },
      backend: () => FirebaseMessagingBackend(vapidKey: vapidKey),
    );
