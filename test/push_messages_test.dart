// Incoming pushes (M7, card client-fcm) through the Firebase channel over
// a fake messaging backend: a push in the foreground refreshes the inbox
// and the banner shows the row read by REST; a tapped push opens
// routeForNotification of its data and marks its row read by id; a
// malformed push is ignored. The channel is chosen by the build define,
// and a token change registers the device once.
import 'package:flutter_test/flutter_test.dart';
import 'package:fynona/push/channel.dart';
import 'package:fynona/push/devices.dart';
import 'package:fynona/push/messages.dart';
import 'package:fynona/push/push.dart';
import 'package:fynona/shell/live_updates.dart';
import 'package:fynona/shell/notification_banner.dart';
import 'package:fynona/shell/router.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:fynona_push_fcm/fynona_push_fcm.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'support/account_fakes.dart';
import 'support/api_fakes.dart';
import 'support/auth_fakes.dart';
import 'support/harness.dart';
import 'support/inbox_fakes.dart';
import 'support/push_fakes.dart';

late FakeInboxServer server;
late FakeMessagingBackend backend;

Future<void> pumpWithPush(
  WidgetTester tester, {
  String at = overviewPath,
  bool signedIn = true,
}) => pumpApp(
  tester,
  initialLocation: at,
  signedIn: signedIn,
  transport: fakeApiTransport(server.adapter),
  overrides: [
    pushRegistrarProvider.overrideWithValue(FirebasePushRegistrar(backend)),
  ],
);

/// Lets a push through the streams, the REST reads and the coalescing.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(liveCoalesceWindow);
  await tester.pumpAndSettle();
}

Uri location(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Navigator).first))
        .routerDelegate
        .currentConfiguration
        .uri;

/// The POSTs that marked a notification read.
List<String> reads() => [
  for (final r in server.requests)
    if (r.method == 'POST') r.path,
];

Map<String, Object?> push(
  String kind,
  String id, [
  Map<String, String> ids = const {},
]) => {'kind': kind, 'notification_id': id, ...ids};

void main() {
  setUp(() {
    server = FakeInboxServer(items: [inboxJson(1)]);
    backend = FakeMessagingBackend();
  });

  group('handler', () {
    late FakeMessagingBackend fake;
    late PushMessageHandler handler;
    final opened = <String>[];
    final marked = <String>[];
    var refreshes = 0;

    setUp(() {
      fake = FakeMessagingBackend();
      opened.clear();
      marked.clear();
      refreshes = 0;
      handler = PushMessageHandler(
        registrar: FirebasePushRegistrar(fake),
        refresh: () => refreshes++,
        go: opened.add,
        markRead: (id) async => marked.add(id),
      )..start();
    });

    tearDown(() => handler.dispose());

    test('a tapped push of each kind opens its screen', () async {
      fake.openedData
        ..add(push('connection_attention', 'n1', {'connection_id': 'c1'}))
        ..add(push('fop_limit', 'n2', {'profile_id': 'p1'}))
        ..add(push('export_ready', 'n3', {'export_id': 'e1'}))
        ..add(push('large_inflow', 'n4', {'transaction_id': 't1'}))
        ..add(push('large_inflow', 'n5'))
        ..add(push('something_new', 'n6'));
      await pumpEventQueue();
      expect(opened, [
        connectionPath('c1'),
        analyticsProfilePath('p1'),
        exportsPath,
        operationPath('t1'),
        notificationsInboxPath,
        notificationsInboxPath,
      ]);
      expect(marked, ['n1', 'n2', 'n3', 'n4', 'n5', 'n6']);
      expect(refreshes, 0);
    });

    test('a push in the foreground only refreshes', () async {
      fake.foregroundData.add(push('export_ready', 'n1'));
      await pumpEventQueue();
      expect(refreshes, 1);
      expect(opened, isEmpty);
      expect(marked, isEmpty);
    });

    test('malformed pushes are ignored', () async {
      fake.openedData
        ..add({'kind': 'export_ready'})
        ..add({'kind': 1, 'notification_id': 'n1'})
        ..add({});
      fake.foregroundData.add({'notification_id': 'n1'});
      await pumpEventQueue();
      expect(opened, isEmpty);
      expect(marked, isEmpty);
      expect(refreshes, 0);
      fake.openedData.add(push('export_ready', 'n2'));
      await pumpEventQueue();
      expect(opened, [exportsPath]);
    });
  });

  group('in the app', () {
    testWidgets('a push in the foreground shows the banner of its row', (
      tester,
    ) async {
      await pumpWithPush(tester);
      expect(find.byKey(notificationBannerKey), findsNothing);
      server.add(inboxJson(2));
      backend.foregroundData.add(push('connection_attention', 'note-2'));
      await settle(tester);
      expect(find.byKey(notificationBannerKey), findsOneWidget);
      expect(find.text('Заголовок 2'), findsOneWidget);
      expect(reads(), isEmpty);
      expect(location(tester).path, overviewPath);
    });

    testWidgets('a tapped push opens its screen and marks its row read', (
      tester,
    ) async {
      await pumpWithPush(tester);
      backend.openedData.add(
        push('export_ready', 'note-1', {'export_id': 'e1'}),
      );
      await settle(tester);
      expect(location(tester).path, exportsPath);
      expect(reads(), ['/v1/notifications/note-1/read']);
    });

    testWidgets('the push that started the app opens its screen', (
      tester,
    ) async {
      backend.initialData = push('fop_limit', 'note-1', {'profile_id': 'p1'});
      await pumpWithPush(tester);
      await settle(tester);
      expect(location(tester).path, analyticsPath);
      expect(reads(), ['/v1/notifications/note-1/read']);
    });

    testWidgets('a malformed push changes nothing', (tester) async {
      await pumpWithPush(tester);
      backend.openedData.add({'kind': 'export_ready', 'title': 'Hi'});
      backend.foregroundData.add({'notification_id': 'note-1'});
      await settle(tester);
      expect(location(tester).path, overviewPath);
      expect(reads(), isEmpty);
      expect(find.byKey(notificationBannerKey), findsNothing);
    });

    testWidgets('signed out, a tapped push marks nothing', (tester) async {
      await pumpWithPush(tester, signedIn: false);
      backend.openedData.add(push('export_ready', 'note-1'));
      await settle(tester);
      expect(reads(), isEmpty);
    });

    testWidgets('no permission prompt at launch', (tester) async {
      await pumpWithPush(tester);
      expect(backend.permissionRequests, 0);
    });
  });

  group('choosePushRegistrar', () {
    final firebase = FirebasePushRegistrar(FakeMessagingBackend());

    test('no pushes without FYNONA_PUSH=fcm', () async {
      expect(await choosePushRegistrar(), isA<NoopPushRegistrar>());
      expect(
        await choosePushRegistrar(
          channel: '',
          supported: true,
          fcm: () async => firebase,
        ),
        isA<NoopPushRegistrar>(),
      );
    });

    test('Firebase with fcm on a push platform', () async {
      expect(
        await choosePushRegistrar(
          channel: 'fcm',
          supported: true,
          fcm: () async => firebase,
        ),
        same(firebase),
      );
    });

    test('desktop stays in-app only', () async {
      expect(
        await choosePushRegistrar(
          channel: 'fcm',
          supported: false,
          fcm: () async => firebase,
        ),
        isA<NoopPushRegistrar>(),
      );
    });

    test('a failing Firebase start keeps the app without pushes', () async {
      expect(
        await choosePushRegistrar(
          channel: 'fcm',
          supported: true,
          fcm: () async => throw StateError('initializeApp'),
        ),
        isA<NoopPushRegistrar>(),
      );
      expect(
        await choosePushRegistrar(
          channel: 'fcm',
          supported: true,
          fcm: () => startPushRegistrar(
            initialize: () async => throw UnsupportedError('no options'),
            backend: FakeMessagingBackend.new,
          ),
        ),
        isA<NoopPushRegistrar>(),
      );
    });
  });

  group('token lifecycle', () {
    late FakeAccountServer account;
    const installId = '0193a1b2-0000-7000-8000-0000000000f1';

    DeviceRegistry registry(PushRegistrar registrar) => DeviceRegistry(
      transport: fakeApiTransport(account.adapter),
      installIds: MemoryInstallIdStore(installId),
      registrar: registrar,
      platform: DevicePlatform.android,
      name: 'Fynona android',
      appVersion: '0.1.0',
    );

    List<String?> tokens() => [
      for (final r in account.to('PUT', '/v1/devices/$installId'))
        FakeAuthServer.bodyOf(r)['push_token'] as String?,
    ];

    setUp(() => account = FakeAccountServer());

    test('without permission the device registers with no token', () async {
      final devices = registry(FirebasePushRegistrar(backend))..start();
      await pumpEventQueue();
      expect(tokens(), [null]);
      expect(backend.permissionRequests, 0);
      devices.dispose();
    });

    test('each token change registers once', () async {
      backend.allowed = PushPermission.granted;
      final devices = registry(FirebasePushRegistrar(backend))..start();
      await pumpEventQueue();
      backend.refreshes
        ..add('fcm-1')
        ..add('fcm-2')
        ..add('fcm-2');
      await pumpEventQueue();
      expect(tokens(), ['fcm-1', 'fcm-2']);
      devices.dispose();
    });
  });
}
