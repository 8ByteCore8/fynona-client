// Push registrar, install id and device registration (M7): the app
// registers once per state and ends the registration before sign-out.
import 'dart:async';

import 'package:dio/dio.dart' show RequestOptions;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fynona/push/devices.dart';
import 'package:fynona/push/push.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;

import 'support/account_fakes.dart';
import 'support/api_fakes.dart';
import 'support/auth_fakes.dart';

/// A push channel whose permission, token and refreshes the test sets.
final class FakePushRegistrar implements PushRegistrar {
  FakePushRegistrar({this.current, this.allowed = PushPermission.denied});

  String? current;
  PushPermission allowed;
  final refreshes = StreamController<String?>.broadcast();
  int permissionRequests = 0;

  /// What [requestPermission] answers; a grant also brings [grantedToken].
  PushPermission onRequest = PushPermission.granted;
  String? grantedToken = 'fake-granted';

  @override
  Future<PushPermission> permission() async => allowed;

  @override
  Future<PushPermission> requestPermission() async {
    permissionRequests++;
    allowed = onRequest;
    if (allowed == PushPermission.granted) current = grantedToken;
    return allowed;
  }

  @override
  Future<String?> token() async => current;

  @override
  Stream<String?> get tokenRefreshes => refreshes.stream;

  final foreground = StreamController<PushMessage>.broadcast();
  final opened = StreamController<PushMessage>.broadcast();

  @override
  Stream<PushMessage> get foregroundMessages => foreground.stream;

  @override
  Stream<PushMessage> get openedMessages => opened.stream;
}

const installId = '0193a1b2-0000-7000-8000-0000000000d1';

void main() {
  late FakeAccountServer server;
  late FakePushRegistrar registrar;

  DeviceRegistry registry() => DeviceRegistry(
    transport: fakeApiTransport(server.adapter),
    installIds: MemoryInstallIdStore(installId),
    registrar: registrar,
    platform: DevicePlatform.android,
    name: 'Fynona android',
    appVersion: '0.1.0',
  );

  List<RequestOptions> puts() => server.to('PUT', '/v1/devices/$installId');

  setUp(() {
    server = FakeAccountServer();
    registrar = FakePushRegistrar(current: 'fake-1');
  });

  group('NoopPushRegistrar', () {
    test('has no permission, no token and no refreshes', () async {
      const noop = NoopPushRegistrar();
      expect(await noop.permission(), PushPermission.unavailable);
      expect(await noop.requestPermission(), PushPermission.unavailable);
      expect(await noop.token(), isNull);
      expect(await noop.tokenRefreshes.isEmpty, isTrue);
    });
  });

  group('install id', () {
    test('made once and kept in the secret store', () async {
      FlutterSecureStorage.setMockInitialValues({});
      final first = await SecureInstallIdStore().read();
      expect(first, matches(RegExp(r'^[0-9a-f-]{36}$')));
      expect(first[14], '7', reason: 'a UUIDv7');
      // A new run reads the same id back.
      expect(await SecureInstallIdStore().read(), first);
      expect(
        await const FlutterSecureStorage().read(key: 'fynona.install_id'),
        first,
      );
    });

    test('an id from an earlier run is kept', () async {
      FlutterSecureStorage.setMockInitialValues({
        'fynona.install_id': installId,
      });
      expect(await SecureInstallIdStore().read(), installId);
    });

    test('in memory: one id for the run', () async {
      final store = MemoryInstallIdStore();
      expect(await store.read(), await store.read());
    });
  });

  group('DeviceRegistry', () {
    test('registers once at start with the current token', () async {
      final r = registry()..start();
      await r.sync();
      final put = puts().single;
      expect(put.headers['Idempotency-Key'], isNotNull);
      expect(FakeAuthServer.bodyOf(put), {
        'platform': 'android',
        'push_token': 'fake-1',
        'app_version': '0.1.0',
        'name': 'Fynona android',
      });
      expect(server.devices.keys, [installId]);
      r.dispose();
    });

    test('once per token change, never for an unchanged one', () async {
      final r = registry()..start();
      await r.sync();
      registrar.refreshes.add('fake-1');
      await r.sync();
      expect(puts(), hasLength(1));

      registrar.refreshes.add('fake-2');
      registrar.current = 'fake-2';
      await r.sync();
      await r.sync();
      expect(puts(), hasLength(2));
      expect(FakeAuthServer.bodyOf(puts().last)['push_token'], 'fake-2');

      // A revoked token: the registration goes on without one.
      registrar.refreshes.add(null);
      registrar.current = null;
      await r.sync();
      expect(puts(), hasLength(3));
      expect(FakeAuthServer.bodyOf(puts().last), isNot(contains('push_token')));
      r.dispose();
    });

    test('without a push channel it registers without a token', () async {
      registrar = FakePushRegistrar(allowed: PushPermission.unavailable);
      final r = registry()..start();
      await r.sync();
      expect(FakeAuthServer.bodyOf(puts().single), {
        'platform': 'android',
        'app_version': '0.1.0',
        'name': 'Fynona android',
      });
      r.dispose();
    });

    test('a failed registration is not retried in a loop', () async {
      server.exceed = (path: '/v1/devices/$installId', entitlement: 'x');
      final r = registry()..start();
      await r.sync();
      await r.sync();
      expect(puts(), hasLength(1));
      r.dispose();
    });

    test('unregister deletes first and nothing is registered after', () async {
      final r = registry()..start();
      await r.sync();
      await r.unregister();
      expect(server.to('DELETE', '/v1/devices/$installId'), hasLength(1));
      expect(server.devices, isEmpty);
      registrar.refreshes.add('fake-3');
      await r.sync();
      expect(puts(), hasLength(1));
    });

    test('unregister is best effort: a failure is not thrown', () async {
      final r = registry()..start();
      await r.sync();
      server.devices.clear();
      await expectLater(r.unregister(), completes);
      expect(server.to('DELETE', '/v1/devices/$installId'), hasLength(1));
    });

    test('nothing to delete when nothing was registered', () async {
      final r = registry();
      await r.unregister();
      expect(server.to('DELETE', '/v1/devices/$installId'), isEmpty);
    });
  });
}
