import 'dart:async';

import 'package:fynona/push/push.dart';
import 'package:fynona_push_fcm/fynona_push_fcm.dart';

/// Firebase Messaging as a test drives it: raw push data maps, token and
/// permission; it counts permission prompts.
final class FakeMessagingBackend implements MessagingBackend {
  FakeMessagingBackend({
    this.allowed = PushPermission.denied,
    this.current = 'fcm-1',
    this.initialData,
  });

  PushPermission allowed;
  String? current;
  Map<String, Object?>? initialData;
  int permissionRequests = 0;

  final refreshes = StreamController<String>.broadcast();
  final foregroundData = StreamController<Map<String, Object?>>.broadcast();
  final openedData = StreamController<Map<String, Object?>>.broadcast();

  @override
  Future<PushPermission> permission() async => allowed;

  @override
  Future<PushPermission> requestPermission() async {
    permissionRequests++;
    return allowed = PushPermission.granted;
  }

  @override
  Future<String?> token() async => current;

  @override
  Stream<String> get tokenRefreshes => refreshes.stream;

  @override
  Stream<Map<String, Object?>> get foreground => foregroundData.stream;

  @override
  Stream<Map<String, Object?>> get opened => openedData.stream;

  @override
  Future<Map<String, Object?>?> initial() async => initialData;
}
