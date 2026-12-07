// Notification inbox (M7, card client-inbox): Ще → Сповіщення lists the
// server's notifications in the app language with unread ones first, a
// badge counts them, «Прочитати все» reads them all, a tap opens where the
// notification leads (routeForNotification) and marks it read; a new one
// shows an in-app banner while the app is open.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fynona/finance/finance.dart';
import 'package:fynona/notifications/inbox.dart';
import 'package:fynona/screens/inbox_screen.dart';
import 'package:fynona/screens/more_screen.dart';
import 'package:fynona/shell/live_updates.dart';
import 'package:fynona/shell/notification_banner.dart';
import 'package:fynona/shell/router.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'support/api_fakes.dart';
import 'support/event_fakes.dart';
import 'support/finance_fakes.dart';
import 'support/harness.dart';
import 'support/inbox_fakes.dart';

late FakeInboxServer server;
late FakeLiveEvents events;

Future<void> pumpAt(
  WidgetTester tester,
  String at, {
  List<Locale> locales = const [Locale('uk')],
  double textScale = 1,
}) => pumpApp(
  tester,
  initialLocation: at,
  locales: locales,
  textScale: textScale,
  transport: fakeApiTransport(server.adapter),
  events: events,
);

/// Delivers what the fake socket got and lets the coalescing window pass.
Future<void> deliver(WidgetTester tester) async {
  await flushSocket(tester);
  await tester.pump(liveCoalesceWindow);
  await tester.pumpAndSettle();
}

/// The router's current location.
Uri location(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(Navigator).first))
        .routerDelegate
        .currentConfiguration
        .uri;

ProviderContainer container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(Navigator).first));

/// The POSTs that marked a notification read.
List<String> reads() => [
  for (final r in server.requests)
    if (r.method == 'POST') r.path,
];

void main() {
  group('routeForNotification', () {
    test('each kind leads to its screen', () {
      expect(
        routeForNotification('connection_attention', {'connection_id': 'c1'}),
        connectionPath('c1'),
      );
      expect(
        routeForNotification('fop_limit', {'profile_id': 'p1', 'level': '80'}),
        '$analyticsPath?profile=p1',
      );
      expect(routeForNotification('fop_limit', {}), analyticsPath);
      expect(
        routeForNotification('export_ready', {'export_id': 'e1'}),
        exportsPath,
      );
      expect(
        routeForNotification('large_inflow', {'transaction_id': 't1'}),
        operationPath('t1'),
      );
    });

    test('a missing id or an unknown kind opens the inbox', () {
      expect(
        routeForNotification('connection_attention', {}),
        notificationsInboxPath,
      );
      expect(
        routeForNotification('connection_attention', {'connection_id': ''}),
        notificationsInboxPath,
      );
      expect(routeForNotification('large_inflow', {}), notificationsInboxPath);
      expect(
        routeForNotification('something_new', {'connection_id': 'c1'}),
        notificationsInboxPath,
      );
    });

    test('ids are path-encoded', () {
      expect(
        routeForNotification('large_inflow', {'transaction_id': 'a/b'}),
        '$operationsPath/a%2Fb',
      );
    });

    test('the badge spells out at most 99', () {
      expect(unreadBadge(0), isNull);
      expect(unreadBadge(7), '7');
      expect(unreadBadge(100), '99+');
    });
  });

  group('inbox', () {
    setUp(() {
      events = FakeLiveEvents();
      server = FakeInboxServer(
        items: [
          inboxJson(3, read: true),
          inboxJson(2),
          inboxJson(1, kind: 'export_ready'),
        ],
      );
    });

    testWidgets('Ще: the tab and the entry count the unread ones', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpAt(tester, morePath);
      expect(find.bySemanticsLabel('Ще, 2 непрочитані'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Сповіщення, 2 непрочитані'),
        findsOneWidget,
      );
      expect(find.byKey(moreInboxBadgeKey), findsOneWidget);
      final unread = server.to('GET', '/v1/notifications').first;
      expect(unread.queryParameters['unread'], true);
      expect(unread.headers['Accept-Language'], 'uk');

      await tester.tap(find.byKey(moreEntryKey(notificationsInboxPath)));
      await tester.pumpAndSettle();
      expect(location(tester).path, notificationsInboxPath);
      expect(find.byType(InboxScreen), findsOneWidget);
      handle.dispose();
    });

    testWidgets('rows: unread first, the server text, one label each', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpAt(tester, notificationsInboxPath);
      final titles = [
        for (final e in find.textContaining('Заголовок').evaluate())
          (e.widget as Text).data,
      ];
      expect(titles, ['Заголовок 2', 'Заголовок 1', 'Заголовок 3']);
      expect(
        find.bySemanticsLabel(RegExp(r'^Непрочитане: Заголовок 2\nТекст 2\n')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^Заголовок 3\nТекст 3\n')),
        findsOneWidget,
      );
      final list = server
          .to('GET', '/v1/notifications')
          .where((r) => r.queryParameters['unread'] == null);
      expect(list.single.headers['Accept-Language'], 'uk');
      expect(list.single.queryParameters['limit'], inboxPageSize);
      handle.dispose();
    });

    testWidgets('the text comes in the app language', (tester) async {
      await pumpAt(tester, notificationsInboxPath, locales: [Locale('ru')]);
      expect(find.text('ru:Заголовок 2'), findsOneWidget);
      expect(find.text('Уведомления'), findsOneWidget);
      expect(find.text('Прочитать все'), findsOneWidget);
    });

    for (final language in ['uk', 'ru', 'en']) {
      testWidgets('200 % text fits ($language)', (tester) async {
        await pumpAt(
          tester,
          notificationsInboxPath,
          locales: [Locale(language)],
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
        expect(find.byKey(inboxItemKey('note-2')), findsOneWidget);
        expect(find.byKey(inboxReadAllKey), findsOneWidget);
      });
    }

    testWidgets('pages load on scroll', (tester) async {
      server = FakeInboxServer(
        items: [for (var i = 30; i > 0; i--) inboxJson(i, read: true)],
      );
      await pumpAt(tester, notificationsInboxPath);
      await tester.scrollUntilVisible(
        find.byKey(inboxItemKey('note-1')),
        300,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.byKey(inboxItemKey('note-1')), findsOneWidget);
      expect(
        server
            .to('GET', '/v1/notifications')
            .where((r) => r.queryParameters['cursor'] == '20'),
        hasLength(1),
      );
    });

    testWidgets('empty: a line; read-all is off', (tester) async {
      server = FakeInboxServer();
      await pumpAt(tester, notificationsInboxPath);
      expect(find.byKey(inboxEmptyKey), findsOneWidget);
      expect(find.text('Сповіщень поки немає'), findsOneWidget);
      final button = tester.widget<TextButton>(find.byKey(inboxReadAllKey));
      expect(button.onPressed, isNull);
    });

    testWidgets('an error shows with a retry', (tester) async {
      server.failWith = 500;
      await pumpAt(tester, notificationsInboxPath);
      expect(find.text('Повторити'), findsOneWidget);
      server.failWith = null;
      await tester.tap(find.text('Повторити'));
      await tester.pumpAndSettle();
      expect(find.byKey(inboxItemKey('note-2')), findsOneWidget);
    });

    testWidgets('pull to refresh reads the list again', (tester) async {
      await pumpAt(tester, notificationsInboxPath);
      server.add(inboxJson(4));
      await tester.fling(
        find.byKey(inboxItemKey('note-2')),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(inboxItemKey('note-4')), findsOneWidget);
    });

    testWidgets('«Прочитати все» reads them all; the badge goes', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpAt(tester, notificationsInboxPath);
      await tester.tap(find.byKey(inboxReadAllKey));
      await tester.pumpAndSettle();
      expect(reads(), ['/v1/notifications/read-all']);
      expect(find.bySemanticsLabel(RegExp('^Непрочитане')), findsNothing);
      expect(find.bySemanticsLabel(RegExp('непрочитан')), findsNothing);
      handle.dispose();
    });

    final kinds = <String, (Map<String, String>, String)>{
      'connection_attention': ({'connection_id': 'c1'}, connectionPath('c1')),
      'fop_limit': ({'profile_id': fopId}, analyticsPath),
      'export_ready': ({'export_id': 'e1'}, exportsPath),
      'large_inflow': ({'transaction_id': 'op-1'}, operationPath('op-1')),
      'something_new': (const {}, notificationsInboxPath),
    };
    for (final MapEntry(key: kind, value: (data, path)) in kinds.entries) {
      testWidgets('a tap on $kind opens $path and marks it read', (
        tester,
      ) async {
        server = FakeInboxServer(
          items: [inboxJson(5, kind: kind, data: data)],
        );
        await pumpAt(tester, notificationsInboxPath);
        await tester.tap(find.byKey(inboxItemKey('note-5')));
        await tester.pumpAndSettle();
        expect(location(tester).path, path);
        expect(reads(), ['/v1/notifications/note-5/read']);
        if (kind == 'fop_limit') {
          expect(location(tester).queryParameters['profile'], fopId);
          expect(container(tester).read(selectedProfileProvider), fopId);
        }
      });
    }

    testWidgets('a read row opens without marking it again', (tester) async {
      await pumpAt(tester, notificationsInboxPath);
      await tester.tap(find.byKey(inboxItemKey('note-3')));
      await tester.pumpAndSettle();
      expect(reads(), isEmpty);
    });
  });

  group('banner', () {
    setUp(() {
      events = FakeLiveEvents();
      server = FakeInboxServer(items: [inboxJson(1)]);
    });

    testWidgets('unread ones found at start show no banner', (tester) async {
      await pumpAt(tester, overviewPath);
      expect(find.byKey(notificationBannerKey), findsNothing);
    });

    testWidgets('a new one shows; closing marks nothing read', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpAt(tester, overviewPath);
      server.add(inboxJson(2));
      events.send('notification', 'note-2', type: 'notification.created');
      await deliver(tester);
      expect(find.byKey(notificationBannerKey), findsOneWidget);
      expect(find.text('Заголовок 2'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Нове сповіщення: Заголовок 2\nТекст 2'),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Ще, 2 непрочитані'), findsOneWidget);

      await tester.tap(find.byKey(notificationBannerCloseKey));
      await tester.pumpAndSettle();
      expect(find.byKey(notificationBannerKey), findsNothing);
      expect(reads(), isEmpty);
      expect(location(tester).path, overviewPath);
      handle.dispose();
    });

    testWidgets('a tap opens where it leads and marks it read', (tester) async {
      await pumpAt(tester, overviewPath);
      server.add(
        inboxJson(2, kind: 'large_inflow', data: {'transaction_id': 'op-1'}),
      );
      events.send('notification', 'note-2', type: 'notification.created');
      await deliver(tester);
      await tester.tap(find.text('Заголовок 2'));
      await tester.pumpAndSettle();
      expect(location(tester).path, operationPath('op-1'));
      expect(reads(), ['/v1/notifications/note-2/read']);
      expect(find.byKey(notificationBannerKey), findsNothing);
    });
  });
}
