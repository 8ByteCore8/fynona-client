// Live updates (API-40…API-42, CLI-1, CLI-6): an event of a resource kind
// makes the visible screens re-read it by REST, nothing is taken from the
// event; a resync reloads everything; the stream pauses in the background
// and resumes after the last event.
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_test/flutter_test.dart';
import 'package:fynona/screens/connections/connections_screen.dart';
import 'package:fynona/shell/live_updates.dart';
import 'package:fynona/shell/router.dart';
import 'package:material_ui/material_ui.dart';

import 'support/api_fakes.dart';
import 'support/connections_fakes.dart';
import 'support/event_fakes.dart';
import 'support/harness.dart';

late FakeConnectionsServer server;
late FakeLiveEvents events;

Future<void> pumpAt(WidgetTester tester, String at) => pumpApp(
  tester,
  initialLocation: at,
  transport: fakeApiTransport(server.adapter),
  events: events,
);

/// Delivers what the fake socket got and lets the coalescing window pass.
Future<void> deliver(WidgetTester tester) async {
  await flushSocket(tester);
  await tester.pump(liveCoalesceWindow);
  await tester.pumpAndSettle();
}

int reads(String path) => server.to('GET', path).length;

void main() {
  setUp(() {
    server = FakeConnectionsServer();
    events = FakeLiveEvents();
  });

  testWidgets('the stream opens with a ticket subprotocol, not in the URL', (
    tester,
  ) async {
    await pumpAt(tester, overviewPath);
    final attempt = events.attempts.single;
    expect(attempt.uri.toString(), 'wss://api.test/v1/events');
    expect(attempt.protocols, ['fynona.events.v1', 'fynona.ticket.ticket-1']);
    expect(liveStream(tester).connected, isTrue);
  });

  testWidgets('Операції: a transaction event re-reads the list; the text '
      'comes from the server, not the event', (tester) async {
    await pumpAt(tester, operationsPath);
    final before = reads('/v1/transactions');
    server.ledger.operations.first['description'] = 'Оновлено на сервері';
    events.send('transaction', operationId(1), type: 'transaction.updated');
    await deliver(tester);
    expect(reads('/v1/transactions'), greaterThan(before));
    expect(find.text('Оновлено на сервері'), findsOneWidget);
  });

  testWidgets('a burst of events refetches once', (tester) async {
    await pumpAt(tester, operationsPath);
    final before = reads('/v1/transactions');
    for (var i = 0; i < 10; i++) {
      events.send('transaction', 'op-new-$i', type: 'transaction.created');
    }
    await deliver(tester);
    expect(reads('/v1/transactions'), before + 1);
  });

  testWidgets('Огляд: an account event re-reads the capital and the accounts', (
    tester,
  ) async {
    await pumpAt(tester, overviewPath);
    final capital = reads('/v1/analytics/capital');
    final accounts = reads('/v1/accounts');
    events.send('account', cashId);
    await deliver(tester);
    expect(reads('/v1/analytics/capital'), greaterThan(capital));
    expect(reads('/v1/accounts'), greaterThan(accounts));
  });

  testWidgets('Профілі: a profile event re-reads the profiles', (tester) async {
    await pumpAt(tester, profilesPath);
    final before = reads('/v1/profiles');
    server.ledger.profiles.first['name'] = 'Сім’я';
    events.send('profile', personalId);
    await deliver(tester);
    expect(reads('/v1/profiles'), greaterThan(before));
    expect(find.text('Сім’я'), findsWidgets);
  });

  testWidgets('Підключення: a status change appears live, in a live region', (
    tester,
  ) async {
    server = FakeConnectionsServer(statuses: ['active']);
    final id = connectionId('active');
    await pumpAt(tester, connectionPath(id));
    expect(find.byKey(connectionReauthKey), findsNothing);
    server.connections.single['status'] = 'needs_reauth';
    events.send('connection', id, type: 'connection.status_changed');
    await deliver(tester);
    expect(find.byKey(connectionReauthKey), findsOneWidget);
    final status = find.descendant(
      of: find.byKey(connectionStatusKey),
      matching: find.text('Потрібен повторний вхід'),
    );
    expect(status, findsOneWidget);
    final node = tester.getSemantics(status);
    expect(node.flagsCollection.isLiveRegion, isTrue);
    expect(node.label, contains('Потрібен повторний вхід'));
  });

  testWidgets('a burst of notification events re-reads the inbox count once', (
    tester,
  ) async {
    await pumpAt(tester, overviewPath);
    final before = reads('/v1/notifications');
    expect(before, greaterThan(0));
    for (var i = 0; i < 5; i++) {
      events.send('notification', 'note-$i', type: 'notification.created');
    }
    await deliver(tester);
    expect(reads('/v1/notifications'), before + 1);
  });

  testWidgets('an unknown kind is ignored', (tester) async {
    await pumpAt(tester, overviewPath);
    final notifications = reads('/v1/notifications');
    final capital = reads('/v1/analytics/capital');
    events.send('something_new', 'x-1', type: 'something_new.created');
    await deliver(tester);
    expect(reads('/v1/notifications'), notifications);
    expect(reads('/v1/analytics/capital'), capital);
  });

  testWidgets('resync reloads every visible resource', (tester) async {
    await pumpAt(tester, overviewPath);
    final capital = reads('/v1/analytics/capital');
    final profiles = reads('/v1/profiles');
    final notifications = reads('/v1/notifications');
    events.resync();
    await deliver(tester);
    expect(reads('/v1/analytics/capital'), greaterThan(capital));
    expect(reads('/v1/profiles'), greaterThan(profiles));
    expect(reads('/v1/notifications'), greaterThan(notifications));
  });

  testWidgets('background pauses the stream; foreground resumes after the '
      'last event', (tester) async {
    await pumpAt(tester, overviewPath);
    events.send('account', cashId);
    await deliver(tester);
    final first = events.open!;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await flushSocket(tester);
    await tester.pump();
    expect(first.closed, isTrue);
    expect(liveStream(tester).running, isFalse);
    expect(liveStream(tester).connected, isFalse);
    expect(events.attempts, hasLength(1));

    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await flushSocket(tester);
    await tester.pump();
    expect(events.attempts, hasLength(2));
    expect(events.attempts.last.uri.queryParameters['since'], '1');
    expect(events.attempts.last.protocols.last, 'fynona.ticket.ticket-2');
    expect(liveStream(tester).connected, isTrue);
    // Coming back also checks the contract again.
    await tester.pumpAndSettle();
  });

  testWidgets('signed out: no stream', (tester) async {
    await pumpApp(
      tester,
      signedIn: false,
      transport: fakeApiTransport(server.adapter),
      events: events,
    );
    expect(events.attempts, isEmpty);
    expect(find.byType(LiveUpdates), findsNothing);
  });
}
