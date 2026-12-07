@Tags(['e2e'])
library;

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

import 'support/e2e.dart';

/// End to end against a running sandbox server (M7 devices and notification
/// preferences, card client-prefs): the same installation registered twice
/// is one device, listed without its token; preferences change with
/// `If-Match` and a stale `ETag` is `412`; the device is deleted; another
/// user never sees it. Sandbox push tokens start with `fake-`.
///
/// ```sh
/// FYNONA_API_URL=http://127.0.0.1:8080 FYNONA_SERVER_LOG=/path/to/server.log \
/// dart test test/e2e_devices_preferences_test.dart
/// ```
void main() {
  final e2e = E2e.fromEnvironment();

  Matcher problem(int status, String code) => throwsA(
    isA<ApiProblemException>()
        .having((e) => e.status, 'status', status)
        .having((e) => e.code, 'code', code),
  );

  test('register twice → one device, preferences with ETag and 412, delete, '
      'isolation', () async {
    final transport = e2e.transport();
    await e2e.signUp(transport, e2e.email('devices'));
    final installId = UuidV7().next();
    final token = 'fake-${UuidV7().next()}';
    DeviceRegistration registration(String? pushToken) => DeviceRegistration(
      platform: DevicePlatform.android,
      pushToken: pushToken,
      appVersion: '0.1.0',
      name: 'e2e phone',
    );

    // The same installation twice: one row, the second without a token.
    final first = await transport.registerDevice(
      installId,
      registration(token),
    );
    expect(first.installId, installId);
    expect(first.pushEnabled, isTrue);
    expect(first.current, isTrue);
    final second = await transport.registerDevice(
      installId,
      registration(null),
    );
    expect(second.id, first.id);
    expect(second.pushEnabled, isFalse);
    await transport.registerDevice(installId, registration(token));
    final devices = await transport.listDevices();
    expect(devices, hasLength(1));
    expect(devices.single.id, first.id);
    expect(devices.single.pushEnabled, isTrue);
    expect(devices.single.platform, DevicePlatform.android);
    expect(devices.single.toJson().toString(), isNot(contains(token)));
    print('device ${first.id}: registered 3 times, listed once');

    // Another user sees none of it and cannot delete it.
    final other = e2e.transport();
    await e2e.signUp(other, e2e.email('devices-other'));
    expect(await other.listDevices(), isEmpty);
    await expectLater(
      other.unregisterDevice(installId),
      problem(404, 'not_found'),
    );
    expect(await transport.listDevices(), hasLength(1));

    // Preferences: defaults at version "1", change with If-Match.
    final read = await transport.getNotificationPreferences();
    expect(read.etag, '"1"');
    expect(read.value.largeInflow, isFalse);
    expect(read.value.largeInflowThreshold, isNull);
    final saved = await transport.updateNotificationPreferences(
      const NotificationPreferencesUpdate(
        largeInflow: true,
        exportReady: false,
        largeInflowThreshold: NotificationThresholdUpdate(
          amount: '5000.50',
          currency: NotificationThresholdUpdateCurrency.usd,
        ),
      ),
      etag: read.etag,
    );
    expect(saved.etag, isNot(read.etag));
    expect(saved.value.largeInflow, isTrue);
    expect(saved.value.exportReady, isFalse);
    expect(saved.value.largeInflowThreshold?.amount.toString(), '5000.50');
    expect(saved.value.largeInflowThreshold?.currency.toJson(), 'USD');
    print('preferences ${read.etag} → ${saved.etag}');

    // A stale version and a missing one are refused.
    await expectLater(
      transport.updateNotificationPreferences(
        const NotificationPreferencesUpdate(fopLimit: false),
        etag: read.etag,
      ),
      problem(412, 'precondition.failed'),
    );
    await expectLater(
      transport.updateNotificationPreferences(
        const NotificationPreferencesUpdate(fopLimit: false),
        etag: null,
      ),
      problem(428, 'precondition.required'),
    );

    // An empty amount removes the threshold.
    final cleared = await transport.updateNotificationPreferences(
      const NotificationPreferencesUpdate(
        largeInflowThreshold: NotificationThresholdUpdate(amount: ''),
      ),
      etag: saved.etag,
    );
    expect(cleared.value.largeInflowThreshold, isNull);
    expect(cleared.value.largeInflow, isTrue);
    final otherPreferences = await other.getNotificationPreferences();
    expect(otherPreferences.value.largeInflow, isFalse);

    // Deleted: gone from the list, a second delete is 404.
    await transport.unregisterDevice(installId);
    expect(await transport.listDevices(), isEmpty);
    await expectLater(
      transport.unregisterDevice(installId),
      problem(404, 'not_found'),
    );
  }, skip: e2e.skip);
}
