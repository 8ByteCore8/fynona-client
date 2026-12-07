// The Firebase push channel (M7, card client-fcm) over a fake messaging
// backend: the token only after a grant, pushes parsed from `data` only,
// a cold-start push first, and a failed start falls back to no pushes.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fynona_core/fynona_core.dart';
import 'package:fynona_push_fcm/fynona_push_fcm.dart';

/// A Firebase Messaging stand-in whose permission, token and pushes the
/// test sets; it counts what the registrar asked.
final class FakeBackend implements MessagingBackend {
  PushPermission allowed = PushPermission.denied;
  String? current = 'fcm-1';
  Map<String, Object?>? initialData;
  Object? initialError;
  Object? tokenError;
  int permissionRequests = 0;
  int tokenReads = 0;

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
  Future<String?> token() async {
    tokenReads++;
    if (tokenError case final error?) throw error;
    return current;
  }

  @override
  Stream<String> get tokenRefreshes => refreshes.stream;

  @override
  Stream<Map<String, Object?>> get foreground => foregroundData.stream;

  @override
  Stream<Map<String, Object?>> get opened => openedData.stream;

  @override
  Future<Map<String, Object?>?> initial() async {
    if (initialError case final error?) throw error;
    return initialData;
  }
}

const exportPush = {
  'kind': 'export_ready',
  'notification_id': 'n-1',
  'export_id': 'e-1',
};

void main() {
  late FakeBackend backend;
  late FirebasePushRegistrar registrar;

  setUp(() {
    backend = FakeBackend();
    registrar = FirebasePushRegistrar(backend);
  });

  group('token', () {
    test('none before the user allows notifications, and no prompt', () async {
      expect(await registrar.token(), isNull);
      expect(backend.tokenReads, 0);
      expect(backend.permissionRequests, 0);
    });

    test('the token once allowed', () async {
      expect(await registrar.requestPermission(), PushPermission.granted);
      expect(await registrar.permission(), PushPermission.granted);
      expect(await registrar.token(), 'fcm-1');
    });

    test('a failing token read is no token', () async {
      backend
        ..allowed = PushPermission.granted
        ..tokenError = StateError('no APNs');
      expect(await registrar.token(), isNull);
    });

    test('refreshes pass through', () async {
      final seen = <String?>[];
      final sub = registrar.tokenRefreshes.listen(seen.add);
      backend.refreshes.add('fcm-2');
      await pumpEventQueue();
      expect(seen, ['fcm-2']);
      await sub.cancel();
    });
  });

  group('messages', () {
    test('a foreground push keeps kind, notification id and ids', () async {
      final seen = <PushMessage>[];
      final sub = registrar.foregroundMessages.listen(seen.add);
      backend.foregroundData.add(exportPush);
      await pumpEventQueue();
      expect(seen.single.kind, 'export_ready');
      expect(seen.single.notificationId, 'n-1');
      expect(seen.single.data, exportPush);
      await sub.cancel();
    });

    test('malformed pushes are dropped and the stream goes on', () async {
      final seen = <PushMessage>[];
      final sub = registrar.foregroundMessages.listen(seen.add);
      backend.foregroundData
        ..add({})
        ..add({'kind': 'export_ready'})
        ..add({'notification_id': 'n-1'})
        ..add({'kind': '', 'notification_id': 'n-1'})
        ..add({'kind': 'export_ready', 'notification_id': 7})
        ..add({...exportPush, 'title': null})
        ..add(exportPush);
      await pumpEventQueue();
      expect(seen.map((m) => m.notificationId), ['n-1']);
      await sub.cancel();
    });

    test('the push that started the app comes first', () async {
      backend.initialData = {...exportPush, 'notification_id': 'cold'};
      final seen = <String>[];
      final sub = registrar.openedMessages.listen(
        (m) => seen.add(m.notificationId),
      );
      await pumpEventQueue();
      backend.openedData.add(exportPush);
      await pumpEventQueue();
      expect(seen, ['cold', 'n-1']);
      await sub.cancel();
    });

    test('a tap while the cold-start push is read waits behind it', () async {
      backend.initialData = {...exportPush, 'notification_id': 'cold'};
      final seen = <String>[];
      final sub = registrar.openedMessages.listen(
        (m) => seen.add(m.notificationId),
      );
      backend.openedData.add(exportPush);
      await pumpEventQueue();
      expect(seen, ['cold', 'n-1']);
      await sub.cancel();
    });

    test(
      'a failed or malformed cold-start push still opens later ones',
      () async {
        for (final setUp in <void Function()>[
          () => backend.initialError = StateError('plugin'),
          () => backend.initialData = {'kind': 'export_ready'},
        ]) {
          backend = FakeBackend();
          setUp();
          final seen = <String>[];
          final sub = FirebasePushRegistrar(backend).openedMessages
              .listen((m) => seen.add(m.notificationId));
          await pumpEventQueue();
          backend.openedData.add(exportPush);
          await pumpEventQueue();
          expect(seen, ['n-1']);
          await sub.cancel();
        }
      },
    );
  });

  group('startPushRegistrar', () {
    test('Firebase when it starts', () async {
      final push = await startPushRegistrar(
        initialize: () async {},
        backend: () => backend,
      );
      expect(push, isA<FirebasePushRegistrar>());
    });

    test('no pushes when Firebase fails to start', () async {
      var built = false;
      final push = await startPushRegistrar(
        initialize: () async => throw UnsupportedError('no options'),
        backend: () {
          built = true;
          return backend;
        },
      );
      expect(push, isA<NoopPushRegistrar>());
      expect(built, isFalse);
    });

    test('no pushes when Firebase does not answer in time', () async {
      final push = await startPushRegistrar(
        initialize: () => Completer<void>().future,
        backend: () => backend,
        timeout: const Duration(milliseconds: 10),
      );
      expect(push, isA<NoopPushRegistrar>());
    });

    test('the public build has no Firebase options', () async {
      final push = await startFirebasePushRegistrar(vapidKey: '');
      expect(push, isA<NoopPushRegistrar>());
    });
  });
}
