import 'package:flutter/foundation.dart';
import 'package:fynona_push_fcm/fynona_push_fcm.dart';

import 'push.dart';

/// The push channel this build asks for: `--dart-define=FYNONA_PUSH=fcm`
/// turns Firebase Cloud Messaging on; anything else keeps the app without
/// pushes (the public CI builds, desktop, tests).
const pushChannelDefine = String.fromEnvironment('FYNONA_PUSH');

/// The web push key (VAPID) of the Firebase project, from
/// `--dart-define=FYNONA_FCM_VAPID_KEY=...`; never committed.
const fcmVapidKeyDefine = String.fromEnvironment('FYNONA_FCM_VAPID_KEY');

/// Whether this platform gets pushes at all (D1): Android, iOS and the
/// web. Desktop is in-app only (the inbox and the banner).
bool pushPlatform() =>
    kIsWeb ||
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;

/// The push channel of this run: Firebase when [channel] is `fcm` on a
/// push platform and Firebase starts with the build's options, otherwise
/// [NoopPushRegistrar]. A Firebase failure never stops the launch.
Future<PushRegistrar> choosePushRegistrar({
  String channel = pushChannelDefine,
  bool? supported,
  Future<PushRegistrar> Function()? fcm,
}) async {
  if (channel != 'fcm' || !(supported ?? pushPlatform())) {
    return const NoopPushRegistrar();
  }
  final start =
      fcm ?? () => startFirebasePushRegistrar(vapidKey: fcmVapidKeyDefine);
  try {
    return await start();
  } on Object {
    return const NoopPushRegistrar();
  }
}
