import 'dart:convert';

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

import 'support/fakes.dart';

const _profileId = '0193a1b2-0000-7000-8000-0000000000b1';

void main() {
  group('dashboard (contract 1.28, CLI-50)', () {
    test('a layout comes with its ETag and is saved against it', () async {
      final adapter = FakeAdapter([
        status(
          200,
          json: {
            'scope': _profileId,
            'widgets': [
              {'type': 'capital'},
              {
                'type': 'cash_flow',
                'settings': {'period': 'quarter', 'currency': 'USD'},
              },
            ],
            'default': true,
          },
          headers: {'ETag': '"1"'},
        ),
        status(
          200,
          json: {
            'scope': _profileId,
            'widgets': [
              {'type': 'unreconciled'},
            ],
            'default': false,
          },
          headers: {'ETag': '"2"'},
        ),
      ]);
      final t = fakeTransport(adapter);
      final read = await t.transport.getVersionedDashboard(_profileId);
      final get = adapter.requests.first;
      expect(get.path, '/v1/dashboard');
      expect(read.etag, '"1"');
      expect(read.value.default2, isTrue);
      expect(read.value.widgets.last.settings?.period?.toJson(), 'quarter');
      expect(read.value.widgets.last.settings?.currency, 'USD');

      final saved = await t.transport.updateVersionedDashboard(
        _profileId,
        const DashboardUpdate(widgets: [DashboardWidget(type: 'unreconciled')]),
        etag: read.etag,
      );
      final put = adapter.requests.last;
      expect(put.method, 'PUT');
      expect(put.path, '/v1/dashboard');
      expect(put.headers['If-Match'], '"1"');
      expect(put.headers['Idempotency-Key'], isNotNull);
      expect(jsonDecode(put.body!), {
        'widgets': [
          {'type': 'unreconciled'},
        ],
      });
      expect(saved.etag, '"2"');
      expect(saved.value.default2, isFalse);
    });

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
        t.transport.updateVersionedDashboard(
          'all',
          const DashboardUpdate(widgets: []),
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
