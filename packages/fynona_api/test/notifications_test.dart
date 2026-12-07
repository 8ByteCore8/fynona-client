import 'dart:convert';

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

import 'support/fakes.dart';

const _installId = '0193a1b2-0000-7000-8000-0000000000d1';

const _device = <String, Object?>{
  'id': '0193a1b2-0000-7000-8000-0000000000d2',
  'install_id': _installId,
  'platform': 'android',
  'push_enabled': true,
  'app_version': '0.1.0',
  'name': 'Pixel 8',
  'current': true,
  'created_at': '2026-12-07T12:00:00Z',
  'updated_at': '2026-12-07T12:00:00Z',
};

const _preferences = <String, Object?>{
  'connection_attention': true,
  'fop_limit': true,
  'large_inflow': false,
  'export_ready': true,
  'large_inflow_threshold': null,
};

void main() {
  group('devices (M7)', () {
    test('registerDevice PUTs the whole state under the install id', () async {
      final adapter = FakeAdapter([status(200, json: _device)]);
      final t = fakeTransport(adapter);
      final device = await t.transport.registerDevice(
        _installId,
        const DeviceRegistration(
          platform: DevicePlatform.android,
          pushToken: 'fake-token',
          appVersion: '0.1.0',
          name: 'Pixel 8',
        ),
      );
      final request = adapter.requests.single;
      expect(request.method, 'PUT');
      expect(request.path, '/v1/devices/$_installId');
      expect(request.headers['Idempotency-Key'], isNotNull);
      expect(jsonDecode(request.body!), {
        'platform': 'android',
        'push_token': 'fake-token',
        'app_version': '0.1.0',
        'name': 'Pixel 8',
      });
      expect(device.pushEnabled, isTrue);
    });

    test('a registration without a token sends no push_token', () async {
      final adapter = FakeAdapter([
        status(200, json: {..._device, 'push_enabled': false}),
      ]);
      final t = fakeTransport(adapter);
      await t.transport.registerDevice(
        _installId,
        const DeviceRegistration(platform: DevicePlatform.desktop),
      );
      expect(jsonDecode(adapter.requests.single.body!), {
        'platform': 'desktop',
      });
    });

    test('listDevices and unregisterDevice', () async {
      final adapter = FakeAdapter([
        status(
          200,
          json: {
            'items': [_device],
          },
        ),
        status(204),
      ]);
      final t = fakeTransport(adapter);
      final devices = await t.transport.listDevices();
      expect(devices.single.installId, _installId);
      await t.transport.unregisterDevice(_installId);
      final delete = adapter.requests.last;
      expect(delete.method, 'DELETE');
      expect(delete.path, '/v1/devices/$_installId');
      expect(delete.headers['Idempotency-Key'], isNotNull);
    });
  });

  group('inbox (M7)', () {
    const notification = <String, Object?>{
      'id': '0193a1b2-0000-7000-8000-0000000000e1',
      'kind': 'connection_attention',
      'data': {'connection_id': '0193a1b2-0000-7000-8000-0000000000c1'},
      'title': 'Підключення потребує уваги',
      'body': 'Відкрийте застосунок',
      'created_at': '2026-12-07T12:00:00Z',
      'read_at': null,
    };

    test(
      'listNotifications sends the page, the filter and the language',
      () async {
        final adapter = FakeAdapter([
          status(
            200,
            json: {
              'items': [notification],
              'next_cursor': 'c2',
            },
          ),
        ]);
        final t = fakeTransport(adapter);
        final page = await t.transport.listNotifications(
          cursor: 'c1',
          limit: 20,
          unread: true,
          language: 'ru',
        );
        final request = adapter.requests.single;
        expect(request.method, 'GET');
        expect(request.path, '/v1/notifications');
        expect(request.query, {
          'cursor': 'c1',
          'limit': '20',
          'unread': 'true',
        });
        expect(request.headers['Accept-Language'], 'ru');
        expect(page.nextCursor, 'c2');
        expect(page.items.single.kind, NotificationKind.connectionAttention);
        expect(page.items.single.readAt, isNull);
      },
    );

    test('without arguments the list asks the server defaults', () async {
      final adapter = FakeAdapter([
        status(200, json: {'items': <Object?>[]}),
      ]);
      final t = fakeTransport(adapter);
      final page = await t.transport.listNotifications();
      expect(adapter.requests.single.query, isEmpty);
      expect(adapter.requests.single.headers['Accept-Language'], isNull);
      expect(page.items, isEmpty);
      expect(page.nextCursor, isNull);
    });

    test('markNotificationRead and markAllNotificationsRead', () async {
      final adapter = FakeAdapter([status(204)]);
      final t = fakeTransport(adapter);
      await t.transport.markNotificationRead(notification['id']! as String);
      await t.transport.markAllNotificationsRead();
      final [read, readAll] = adapter.requests;
      expect(read.method, 'POST');
      expect(read.path, '/v1/notifications/${notification['id']}/read');
      expect(read.headers['Idempotency-Key'], isNotNull);
      expect(readAll.method, 'POST');
      expect(readAll.path, '/v1/notifications/read-all');
      expect(readAll.headers['Idempotency-Key'], isNotNull);
    });
  });

  group('notification preferences (M7, API-23)', () {
    test('getNotificationPreferences returns them and their ETag', () async {
      final adapter = FakeAdapter([
        status(200, json: _preferences, headers: {'ETag': '"1"'}),
      ]);
      final t = fakeTransport(adapter);
      final read = await t.transport.getNotificationPreferences();
      expect(read.value.largeInflow, isFalse);
      expect(read.value.largeInflowThreshold, isNull);
      expect(read.etag, '"1"');
    });

    test(
      'update sends If-Match and the threshold as a decimal string',
      () async {
        final adapter = FakeAdapter([
          status(
            200,
            json: {
              ..._preferences,
              'large_inflow': true,
              'large_inflow_threshold': {
                'amount': '5000.50',
                'currency': 'USD',
              },
            },
            headers: {'ETag': '"2"'},
          ),
        ]);
        final t = fakeTransport(adapter);
        final updated = await t.transport.updateNotificationPreferences(
          const NotificationPreferencesUpdate(
            largeInflow: true,
            largeInflowThreshold: NotificationThresholdUpdate(
              amount: '5000.50',
              currency: NotificationThresholdUpdateCurrency.usd,
            ),
          ),
          etag: '"1"',
        );
        final request = adapter.requests.single;
        expect(request.method, 'PATCH');
        expect(request.path, '/v1/notification-preferences');
        expect(request.headers['If-Match'], '"1"');
        expect(request.headers['Idempotency-Key'], isNotNull);
        expect(jsonDecode(request.body!), {
          'large_inflow': true,
          'large_inflow_threshold': {'amount': '5000.50', 'currency': 'USD'},
        });
        expect(updated.etag, '"2"');
        expect(
          updated.value.largeInflowThreshold?.amount.toString(),
          '5000.50',
        );
      },
    );

    test('a stale version is 412 precondition.failed', () async {
      final adapter = FakeAdapter([
        status(
          412,
          json: problemJson(412, 'precondition.failed'),
          contentType: 'application/problem+json',
        ),
      ]);
      final t = fakeTransport(adapter);
      await expectLater(
        t.transport.updateNotificationPreferences(
          const NotificationPreferencesUpdate(fopLimit: false),
          etag: '"1"',
        ),
        throwsA(
          isA<ApiProblemException>().having(
            (e) => e.code,
            'code',
            'precondition.failed',
          ),
        ),
      );
    });
  });
}
