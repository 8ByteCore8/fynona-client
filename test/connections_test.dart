// ignore_for_file: avoid_print
// Ще → Підключення (CLI-12, CLI-13, CLI-20…CLI-24, DOM-20…DOM-23, INT-12,
// INT-14, MON-4): the catalog and the connect form per credential kind,
// account assignment, statuses with the action they need, sync with its
// run, deletion with the choice of what happens to the operations.
import 'package:dio/dio.dart' show RequestOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:fynona/finance/finance.dart';
import 'package:fynona/screens/account/subscription_screen.dart';
import 'package:fynona/screens/auth/auth_widgets.dart';
import 'package:fynona/screens/connections/connection_dialogs.dart';
import 'package:fynona/screens/connections/connections_screen.dart';
import 'package:fynona/screens/more_screen.dart' show moreEntryKey;
import 'package:fynona/screens/operations/operation_dialogs.dart';
import 'package:fynona/screens/operations_screen.dart';
import 'package:fynona/screens/profiles/profiles_screen.dart';
import 'package:fynona/shell/app_shell.dart';
import 'package:fynona/shell/router.dart';
import 'package:fynona_api/fynona_api.dart' show MemoryRefreshTokenStore;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'semantics_test.dart' show unlabelledInteractiveNodes;
import 'support/api_fakes.dart';
import 'support/auth_fakes.dart';
import 'support/connections_fakes.dart';
import 'support/event_fakes.dart';
import 'support/harness.dart';

late FakeConnectionsServer server;

const secret = 'fake-secret-token-42';

Future<void> pumpAt(
  WidgetTester tester,
  String at, {
  Size size = const Size(390, 844),
  double textScale = 1,
  List<Locale> locales = const [Locale('uk')],
  MemoryRefreshTokenStore? store,
  ProfileChoiceStore? choices,
  FakeLiveEvents? events,
}) => pumpApp(
  tester,
  initialLocation: at,
  size: size,
  textScale: textScale,
  locales: locales,
  transport: fakeApiTransport(server.adapter),
  store: store,
  choices: choices,
  events: events,
);

/// The live socket is down: screens fall back to polling.
FakeLiveEvents socketDown() => FakeLiveEvents(available: false);

/// A few frames and the coalescing window: settling never ends while a
/// run's progress indicator spins.
Future<void> pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Starts a sync without settling.
Future<void> startSync(WidgetTester tester) async {
  await tester.ensureVisible(find.byKey(connectionSyncKey));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(connectionSyncKey));
  await pumpFrames(tester);
}

Future<void> tapKey(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key).first);
  await tester.pumpAndSettle();
}

Future<void> pickDropdown(WidgetTester tester, Key key, String item) async {
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.text(item).last);
  await tester.pumpAndSettle();
}

Map<String, Object?> bodyOf(RequestOptions r) => FakeAuthServer.bodyOf(r);

EditableText editable(WidgetTester tester, Key field) => tester.widget(
  find.descendant(of: find.byKey(field), matching: find.byType(EditableText)),
);

/// Opens the connect form of connector [id] from the list.
Future<void> openConnect(WidgetTester tester, String id) async {
  await tapKey(tester, connectionsAddKey);
  await tapKey(tester, connectorTileKey(id));
}

void main() {
  setUp(() => server = FakeConnectionsServer());

  group('catalog and connect', () {
    testWidgets('Ще → Підключення opens the screen, not a placeholder', (
      tester,
    ) async {
      await pumpAt(tester, morePath);
      await tapKey(tester, moreEntryKey(connectionsPath));
      expect(find.byType(ConnectionsScreen), findsOneWidget);
      expect(find.byKey(connectionsEmptyKey), findsOneWidget);
      expect(find.text('Незабаром'), findsNothing);
    });

    testWidgets('the catalog lists the server connectors', (tester) async {
      await pumpAt(tester, connectionsPath);
      await tapKey(tester, connectionsAddKey);
      expect(server.to('GET', '/v1/connectors'), isNotEmpty);
      for (final (id, name, _) in FakeConnectionsServer.connectors) {
        expect(find.byKey(connectorTileKey(id)), findsOneWidget);
        expect(find.text(name), findsOneWidget);
      }
    });

    testWidgets('token: an obscured field, sent once, cleared, never stored', (
      tester,
    ) async {
      final store = MemoryRefreshTokenStore();
      final choices = MemoryProfileChoiceStore();
      await pumpAt(tester, connectionsPath, store: store, choices: choices);
      await openConnect(tester, 'fake');
      expect(find.text('Підключення: Fake Bank'), findsOneWidget);
      expect(find.textContaining('Створіть токен доступу'), findsOneWidget);
      expect(find.byKey(connectRequestIdFieldKey), findsNothing);
      final field = editable(tester, connectTokenFieldKey);
      expect(field.obscureText, isTrue);
      expect(field.enableSuggestions, isFalse);
      expect(field.autocorrect, isFalse);
      await tester.enterText(find.byKey(connectTokenFieldKey), secret);
      await tapKey(tester, connectSubmitKey);

      final post = server.to('POST', '/v1/connections').single;
      expect(bodyOf(post), {
        'connector': 'fake',
        'credentials': {'token': secret},
      });
      expect(post.headers['Idempotency-Key'], isNotNull);

      // The secret is gone from every field and from the local stores.
      expect(find.byKey(connectTokenFieldKey), findsNothing);
      for (final e in tester.widgetList<EditableText>(
        find.byType(EditableText),
      )) {
        expect(e.controller.text, isNot(contains(secret)));
      }
      expect(await store.read(), isNot(contains(secret)));
      expect(await choices.read(), isNot(contains(secret)));
      // The assignment follows the connect (DOM-21).
      expect(find.byKey(assignSubmitKey), findsOneWidget);
    });

    testWidgets('token and request id: two fields', (tester) async {
      await pumpAt(tester, connectionsPath);
      await openConnect(tester, 'duo');
      expect(find.textContaining('ідентифікатор запиту'), findsOneWidget);
      await tester.enterText(find.byKey(connectTokenFieldKey), secret);
      await tester.enterText(find.byKey(connectRequestIdFieldKey), ' req-1 ');
      await tapKey(tester, connectSubmitKey);
      expect(bodyOf(server.to('POST', '/v1/connections').single), {
        'connector': 'duo',
        'credentials': {'token': secret, 'request_id': 'req-1'},
      });
    });

    testWidgets('public address: a plain field', (tester) async {
      await pumpAt(tester, connectionsPath);
      await openConnect(tester, 'wallet');
      expect(find.byKey(connectTokenFieldKey), findsNothing);
      expect(editable(tester, connectAddressFieldKey).obscureText, isFalse);
      await tester.enterText(find.byKey(connectAddressFieldKey), 'T9yD14Nj');
      await tapKey(tester, connectSubmitKey);
      expect(bodyOf(server.to('POST', '/v1/connections').single), {
        'connector': 'wallet',
        'credentials': {'address': 'T9yD14Nj'},
      });
    });

    testWidgets('an unknown credential kind cannot be submitted', (
      tester,
    ) async {
      await pumpAt(tester, connectionsPath);
      await openConnect(tester, 'future');
      expect(find.textContaining('не вміє підключати'), findsOneWidget);
      final submit = tester.widget<FilledButton>(find.byKey(connectSubmitKey));
      expect(submit.onPressed, isNull);
    });

    testWidgets('an empty token is not sent', (tester) async {
      await pumpAt(tester, connectionsPath);
      await openConnect(tester, 'fake');
      await tapKey(tester, connectSubmitKey);
      expect(find.text('Заповніть поле'), findsOneWidget);
      expect(server.to('POST', '/v1/connections'), isEmpty);
    });

    testWidgets('refused credentials stay in the form, the token cleared', (
      tester,
    ) async {
      await pumpAt(tester, connectionsPath);
      await openConnect(tester, 'fake');
      await tester.enterText(find.byKey(connectTokenFieldKey), 'bad');
      await tapKey(tester, connectSubmitKey);
      expect(find.byKey(connectSubmitKey), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(AuthMessage),
        ),
        findsOneWidget,
      );
      expect(editable(tester, connectTokenFieldKey).controller.text, isEmpty);
    });

    testWidgets('402 entitlement.exceeded shows the plan offer (MON-4)', (
      tester,
    ) async {
      server.connectionsMax = 0;
      await pumpAt(tester, connectionsPath);
      await openConnect(tester, 'fake');
      await tester.enterText(find.byKey(connectTokenFieldKey), secret);
      await tapKey(tester, connectSubmitKey);
      expect(find.byKey(planOfferKey), findsOneWidget);
      expect(find.textContaining('«Підключення»'), findsOneWidget);
      expect(editable(tester, connectTokenFieldKey).controller.text, isEmpty);
    });
  });

  group('account assignment (DOM-21)', () {
    Future<void> connect(WidgetTester tester) async {
      await pumpAt(tester, connectionsPath);
      await openConnect(tester, 'fake');
      await tester.enterText(find.byKey(connectTokenFieldKey), secret);
      await tapKey(tester, connectSubmitKey);
    }

    testWidgets('assigns one account to a profile and leaves one out', (
      tester,
    ) async {
      await connect(tester);
      const id = 'conn-new-0';
      await pickDropdown(tester, assignFieldKey(discoveredCardId(id)), 'ФОП');
      await pickDropdown(
        tester,
        assignFieldKey(discoveredBankId(id)),
        'Не додавати',
      );
      await tapKey(tester, assignSubmitKey);
      final put = server.to('PUT', '/v1/connections/$id/accounts').single;
      expect(bodyOf(put), {
        'accounts': [
          {
            'account_id': discoveredCardId(id),
            'action': 'assign',
            'profile_id': fopId,
          },
          {'account_id': discoveredBankId(id), 'action': 'ignore'},
        ],
      });
      expect(put.headers['Idempotency-Key'], isNotNull);
      // Compact: the new connection opens on its own screen.
      expect(find.byType(ConnectionScreen), findsOneWidget);
      expect(find.byKey(discoveredAccountKey(discoveredCardId(id))), findsOne);
      expect(find.textContaining('UAH · ФОП'), findsOneWidget);
      expect(find.textContaining('USD · Не додавати'), findsOneWidget);
    });

    testWidgets('an assigned account is marked «підключено» in its profile '
        'and not offered for manual entry', (tester) async {
      await connect(tester);
      const id = 'conn-new-0';
      await pickDropdown(tester, assignFieldKey(discoveredCardId(id)), 'ФОП');
      await tapKey(tester, assignSubmitKey);
      final money = 'money-${discoveredCardId(id)}';

      await tester.pumpWidget(const SizedBox());
      await pumpAt(tester, profilePath(fopId));
      await tester.scrollUntilVisible(
        find.byKey(accountTileKey(money)),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.descendant(
          of: find.byKey(accountTileKey(money)),
          matching: find.textContaining('підключено'),
        ),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox());
      await pumpAt(tester, operationsPath);
      await tapKey(tester, operationCreateKey);
      await tester.tap(find.byKey(operationAccountFieldKey));
      await tester.pumpAndSettle();
      expect(find.text('Готівка'), findsWidgets);
      expect(find.text('Картка'), findsNothing);
    });
  });

  group('statuses (INT-14)', () {
    const texts = {
      'active': ('Працює', 'Операції надходять автоматично.'),
      'needs_reauth': ('Потрібен повторний вхід', 'Провайдер відхилив'),
      'rate_limited': ('Провайдер просить зачекати', 'Наступна синхронізація'),
      'error': ('Помилка синхронізації', 'Остання синхронізація не вдалася'),
      'disabled': ('Вимкнено', 'Підключення вимкнено'),
    };
    for (final MapEntry(key: status, value: (label, hint)) in texts.entries) {
      testWidgets('$status: «$label» with what it needs', (tester) async {
        server = FakeConnectionsServer(statuses: [status]);
        await pumpAt(tester, connectionPath(connectionId(status)));
        expect(
          find.descendant(
            of: find.byKey(connectionStatusKey),
            matching: find.text(label),
          ),
          findsOneWidget,
        );
        expect(find.textContaining(hint), findsWidgets);
        final reauth = find.byKey(connectionReauthKey);
        final sync = tester.widget<OutlinedButton>(
          find.byKey(connectionSyncKey),
        );
        switch (status) {
          case 'needs_reauth':
            expect(reauth, findsOneWidget);
            expect(sync.onPressed, isNull);
          case 'disabled':
            expect(reauth, findsNothing);
            expect(sync.onPressed, isNull);
          default:
            expect(reauth, findsNothing);
            expect(sync.onPressed, isNotNull);
        }
      });
    }

    testWidgets('the list shows each status', (tester) async {
      server = FakeConnectionsServer(statuses: texts.keys.toList());
      await pumpAt(tester, connectionsPath);
      for (final MapEntry(key: status, value: (label, _)) in texts.entries) {
        expect(
          find.descendant(
            of: find.byKey(connectionTileKey(connectionId(status))),
            matching: find.text(label),
          ),
          findsOneWidget,
        );
      }
    });

    testWidgets('needs_reauth: «Ввести дані знову» opens the connect form', (
      tester,
    ) async {
      server = FakeConnectionsServer(statuses: ['needs_reauth']);
      await pumpAt(tester, connectionPath(connectionId('needs_reauth')));
      await tapKey(tester, connectionReauthKey);
      expect(find.text('Підключення: Fake Bank'), findsOneWidget);
      expect(find.byKey(connectTokenFieldKey), findsOneWidget);
    });

    testWidgets('re-auth renews the same connection by PUT credentials', (
      tester,
    ) async {
      server = FakeConnectionsServer(statuses: ['needs_reauth']);
      final id = connectionId('needs_reauth');
      await pumpAt(tester, connectionPath(id));
      await tapKey(tester, connectionReauthKey);
      await tester.enterText(find.byKey(connectTokenFieldKey), secret);
      await tapKey(tester, connectSubmitKey);
      final put = server.to('PUT', '/v1/connections/$id/credentials').single;
      expect(bodyOf(put), {
        'credentials': {'token': secret},
      });
      expect(put.headers['Idempotency-Key'], isNotNull);
      expect(server.to('POST', '/v1/connections'), isEmpty);
      expect(server.connections.map((c) => c['id']), [id]);
      // No assignment dialog: the accounts stay as they were.
      expect(find.byKey(assignSubmitKey), findsNothing);
      expect(find.byKey(connectSubmitKey), findsNothing);
      expect(find.text('Працює'), findsWidgets);
      expect(find.byKey(connectionReauthKey), findsNothing);
    });

    testWidgets('credentials of another customer: the server text and a new '
        'connection offered', (tester) async {
      server = FakeConnectionsServer(statuses: ['needs_reauth']);
      final id = connectionId('needs_reauth');
      await pumpAt(tester, connectionPath(id));
      await tapKey(tester, connectionReauthKey);
      await tester.enterText(find.byKey(connectTokenFieldKey), 'other');
      await tapKey(tester, connectSubmitKey);
      expect(find.text(FakeConnectionsServer.mismatchDetail), findsOneWidget);
      expect(
        find.textContaining('належать іншому клієнту банку'),
        findsOneWidget,
      );
      expect(editable(tester, connectTokenFieldKey).controller.text, isEmpty);
      expect(server.connections.single['status'], 'needs_reauth');

      await tapKey(tester, reauthConnectNewKey);
      // The connect form of the same connector, for a new connection.
      expect(find.text('Підключення: Fake Bank'), findsOneWidget);
      await tester.enterText(find.byKey(connectTokenFieldKey), 'other');
      await tapKey(tester, connectSubmitKey);
      expect(server.to('POST', '/v1/connections'), hasLength(1));
      expect(server.connections, hasLength(2));
    });
  });

  group('sync (INT-12, API-33)', () {
    testWidgets('progress and result come from events, without polling', (
      tester,
    ) async {
      server = FakeConnectionsServer(
        statuses: ['active'],
        reportProgress: true,
      );
      final events = FakeLiveEvents();
      await pumpAt(
        tester,
        connectionPath(connectionId('active')),
        events: events,
      );
      expect(events.open, isNotNull);
      await startSync(tester);
      expect(find.text('Синхронізація в черзі…'), findsOneWidget);
      // The socket is open: nothing is read again without an event.
      await tester.pump(syncPollInterval * 3);
      expect(server.to('GET', '/v1/sync-runs/run-1'), isEmpty);

      events.send('sync_run', 'run-1', type: 'sync_run.running');
      await flushSocket(tester);
      await pumpFrames(tester);
      expect(server.to('GET', '/v1/sync-runs/run-1'), hasLength(1));
      expect(
        find.text('Синхронізація… Отримано операцій: 5, нових: 4'),
        findsOneWidget,
      );
      // Another run's event is not this one.
      events.send('sync_run', 'run-other', type: 'sync_run.progress');
      await flushSocket(tester);
      await pumpFrames(tester);
      expect(server.to('GET', '/v1/sync-runs/run-1'), hasLength(1));

      events.send('sync_run', 'run-1', type: 'sync_run.succeeded');
      await flushSocket(tester);
      await tester.pumpAndSettle();
      expect(
        find.text('Синхронізовано. Нових операцій: 2, уже були: 1'),
        findsOneWidget,
      );
      expect(server.to('GET', '/v1/sync-runs/run-1'), hasLength(2));
    });

    testWidgets('a socket that drops mid-run falls back to polling', (
      tester,
    ) async {
      server = FakeConnectionsServer(statuses: ['active']);
      final events = FakeLiveEvents();
      await pumpAt(
        tester,
        connectionPath(connectionId('active')),
        events: events,
      );
      await startSync(tester);
      events.available = false;
      events.open!.drop();
      await flushSocket(tester);
      await tester.pump();
      expect(liveStream(tester).connected, isFalse);
      await tester.pump(syncPollInterval);
      await tester.pump();
      expect(server.to('GET', '/v1/sync-runs/run-1'), hasLength(1));
      expect(find.text('Синхронізація триває…'), findsOneWidget);
      await tester.pump(syncPollInterval);
      await tester.pump();
      expect(
        find.text('Синхронізовано. Нових операцій: 2, уже були: 1'),
        findsOneWidget,
      );
    });

    testWidgets('socket down: creates a run and polls it until it succeeds', (
      tester,
    ) async {
      server = FakeConnectionsServer(statuses: ['active']);
      await pumpAt(
        tester,
        connectionPath(connectionId('active')),
        events: socketDown(),
      );
      // Pumped by hand: settling would run the polls to the end.
      await tester.tap(find.byKey(connectionSyncKey));
      const path = '/v1/connections/conn-active/sync-runs';
      for (var i = 0; i < 20 && server.to('POST', path).isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 10));
      }
      await tester.pump(const Duration(milliseconds: 10));
      final post = server.to('POST', path).single;
      expect(post.headers['Idempotency-Key'], isNotNull);
      expect(find.text('Синхронізація в черзі…'), findsOneWidget);
      expect(
        tester.widget<OutlinedButton>(find.byKey(connectionSyncKey)).onPressed,
        isNull,
      );
      await tester.pump(syncPollInterval);
      await tester.pump();
      expect(find.text('Синхронізація триває…'), findsOneWidget);
      await tester.pump(syncPollInterval);
      await tester.pumpAndSettle();
      expect(
        find.text('Синхронізовано. Нових операцій: 2, уже були: 1'),
        findsOneWidget,
      );
      expect(server.to('GET', '/v1/sync-runs/run-1'), hasLength(2));
    });

    testWidgets('a failed run shows its error code', (tester) async {
      server = FakeConnectionsServer(
        statuses: ['active'],
        syncError: 'connection.needs_reauth',
      );
      await pumpAt(
        tester,
        connectionPath(connectionId('active')),
        events: socketDown(),
      );
      await tapKey(tester, connectionSyncKey);
      await tester.pump(syncPollInterval);
      await tester.pump();
      await tester.pump(syncPollInterval);
      await tester.pumpAndSettle();
      expect(
        find.text('Синхронізація не вдалася (connection.needs_reauth)'),
        findsOneWidget,
      );
    });
  });

  group('delete (DOM-23)', () {
    for (final (choice, deleteData) in [
      (deleteKeepKey, false),
      (deleteAllKey, true),
    ]) {
      testWidgets('sends delete_data=$deleteData', (tester) async {
        server = FakeConnectionsServer(statuses: ['active']);
        await pumpAt(tester, connectionPath(connectionId('active')));
        await tapKey(tester, connectionDeleteKey);
        expect(find.text('Що зробити із завантаженими операціями?'), findsOne);
        if (!deleteData) {
          // «Залишити як архів» is the default.
          expect(
            tester.widget<ListTile>(find.byKey(deleteKeepKey)).selected,
            isTrue,
          );
        } else {
          await tapKey(tester, choice);
        }
        await tapKey(tester, deleteConfirmKey);
        final delete = server
            .to('DELETE', '/v1/connections/${connectionId('active')}')
            .single;
        expect(delete.queryParameters['delete_data'], deleteData);
        expect(delete.headers['Idempotency-Key'], isNotNull);
        expect(server.connections, isEmpty);
        expect(find.byType(ConnectionsScreen), findsOneWidget);
      });
    }

    testWidgets('cancel sends nothing', (tester) async {
      server = FakeConnectionsServer(statuses: ['active']);
      await pumpAt(tester, connectionPath(connectionId('active')));
      await tapKey(tester, connectionDeleteKey);
      await tapKey(tester, deleteAllKey);
      await tester.tap(find.text('Скасувати'));
      await tester.pumpAndSettle();
      expect(server.to('DELETE', '/v1/connections/conn-active'), isEmpty);
    });
  });

  group('layout and labels (CLI-13, CLI-20, CLI-21)', () {
    testWidgets('wide: the list and the chosen connection side by side', (
      tester,
    ) async {
      server = FakeConnectionsServer(statuses: ['active', 'error']);
      await pumpAt(tester, connectionsPath, size: const Size(1280, 800));
      expect(find.byKey(connectionsMasterKey), findsOneWidget);
      expect(find.text('Оберіть підключення ліворуч.'), findsOneWidget);
      await tapKey(tester, connectionTileKey(connectionId('error')));
      expect(find.byType(ConnectionScreen), findsNothing);
      expect(find.byKey(connectionDetailKey), findsOneWidget);
      expect(find.text('Помилка синхронізації'), findsWidgets);
    });

    double share(WidgetTester tester) {
      Rect rectOf(Finder f) => tester.getRect(f);
      final h = windowHeight(tester);
      final header = rectOf(find.byKey(connectionsHeaderKey));
      final list = rectOf(find.byKey(connectionsListKey));
      final bar = rectOf(find.byKey(navBarKey));
      final bottom = [bar.top, list.bottom, h].reduce((a, b) => a < b ? a : b);
      return (bottom - header.bottom) / h;
    }

    for (final size in const [Size(320, 568), Size(360, 640), Size(390, 844)]) {
      for (final scale in const [1.0, 2.0]) {
        final label =
            '${size.width.toInt()}×${size.height.toInt()}, text $scale';
        testWidgets('work zone: ≥ 60 % then ≥ 85 % at $label', (tester) async {
          server = FakeConnectionsServer(
            statuses: List.filled(20, 'active'),
            connectionsMax: 50,
          );
          await pumpAt(tester, connectionsPath, size: size, textScale: scale);
          expect(barVisible(tester), isTrue);
          final initial = share(tester);
          await tester.drag(
            find.byKey(connectionsListKey),
            const Offset(0, -400),
          );
          await tester.pumpAndSettle();
          expect(barVisible(tester), isFalse);
          final scrolled = share(tester);
          print(
            'connections work-zone $label '
            'initial=${(initial * 100).toStringAsFixed(1)}% '
            'scrolled=${(scrolled * 100).toStringAsFixed(1)}%',
          );
          expect(
            initial,
            greaterThanOrEqualTo(FynonaTokens.layoutWorkZoneInitial),
          );
          expect(
            scrolled,
            greaterThanOrEqualTo(FynonaTokens.layoutWorkZoneScrolled),
          );
          expect(tester.takeException(), isNull);
        });
      }
    }

    for (final lang in ['uk', 'ru', 'en']) {
      testWidgets(
        '$lang: the list, a connection and its dialogs are labelled',
        (tester) async {
          final semantics = tester.ensureSemantics();
          server = FakeConnectionsServer(statuses: ['needs_reauth']);
          await pumpAt(tester, connectionsPath, locales: [Locale(lang)]);
          expect(unlabelledInteractiveNodes(tester), isEmpty);
          await tapKey(tester, connectionTileKey(connectionId('needs_reauth')));
          expect(unlabelledInteractiveNodes(tester), isEmpty);
          await tapKey(tester, connectionDeleteKey);
          expect(unlabelledInteractiveNodes(tester), isEmpty);
          semantics.dispose();
        },
      );
    }
  });
}
