// The push channel interface (M7): a push is read from its data map only.
import 'package:fynona_core/fynona_core.dart';
import 'package:test/test.dart';

void main() {
  group('PushMessage.fromData', () {
    test('keeps kind, notification id and every id', () {
      final message = PushMessage.fromData({
        'kind': 'connection_attention',
        'notification_id': 'n-1',
        'connection_id': 'c-1',
      })!;
      expect(message.kind, 'connection_attention');
      expect(message.notificationId, 'n-1');
      expect(message.data, {
        'kind': 'connection_attention',
        'notification_id': 'n-1',
        'connection_id': 'c-1',
      });
    });

    test('refuses a push that is not ours', () {
      for (final raw in <Map<String, Object?>>[
        {},
        {'kind': 'export_ready'},
        {'notification_id': 'n-1'},
        {'kind': 'export_ready', 'notification_id': ''},
        {'kind': 'export_ready', 'notification_id': 1},
        {'kind': 'export_ready', 'notification_id': 'n-1', 'x': null},
      ]) {
        expect(PushMessage.fromData(raw), isNull, reason: '$raw');
      }
    });
  });

  test('NoopPushRegistrar never has a push', () async {
    const noop = NoopPushRegistrar();
    expect(await noop.foregroundMessages.isEmpty, isTrue);
    expect(await noop.openedMessages.isEmpty, isTrue);
  });
}
