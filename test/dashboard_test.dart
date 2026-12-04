// The widget dashboard of Огляд (CLI-23, CLI-50, CLI-51): the server's
// layout per scope under the V1 part, every widget type of the catalog, the
// edit mode with its If-Match saves and the 412 path, the per-scope cache.
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fynona/api/api.dart';
import 'package:fynona/auth/auth.dart';
import 'package:fynona/finance/analytics.dart';
import 'package:fynona/finance/dashboard.dart';
import 'package:fynona/finance/finance.dart';
import 'package:fynona/screens/dashboard_view.dart';
import 'package:fynona/screens/overview_screen.dart';
import 'package:fynona/settings/appearance.dart';
import 'package:fynona/shell/app_shell.dart';
import 'package:material_ui/material_ui.dart';

import 'semantics_test.dart' show unlabelledInteractiveNodes;
import 'support/api_fakes.dart';
import 'support/connections_fakes.dart';
import 'support/harness.dart';

late FakeLedgerServer server;

final today = DateTime(2026, 11, 28);

Future<void> pumpDashboard(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  ProfileChoiceStore? choices,
  HttpClientAdapter? adapter,
}) => pumpApp(
  tester,
  size: size,
  textScale: textScale,
  choices: choices,
  transport: fakeApiTransport(adapter ?? server.adapter),
  overrides: [todayProvider.overrideWithValue(today)],
);

Future<void> tapKey(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key).first);
  await tester.pumpAndSettle();
}

/// The widget types of the saved layouts, in order.
List<String> savedTypes(int save) => [
  for (final w in (server.dashboardSaves[save].$3! as Map)['widgets']! as List)
    (w as Map)['type']! as String,
];

List<Map<String, Object?>> layout(List<String> types) => [
  for (final t in types) {'type': t},
];

void main() {
  setUp(() => server = FakeLedgerServer());

  group('layout (CLI-23, CLI-50)', () {
    testWidgets('the default widgets of «all» follow V1, in order', (
      tester,
    ) async {
      await pumpDashboard(tester, size: const Size(360, 640));
      final get = server.to('GET', '/v1/dashboard').single;
      expect(get.queryParameters['scope'], 'all');
      // V1 stays in the first screen: the balance and the latest rows.
      final barTop = tester.getRect(find.byKey(navBarKey)).top;
      expect(
        tester.getRect(find.byKey(overviewTotalKey)).bottom,
        lessThan(barTop),
      );
      final lastRecent = tester.getRect(
        find.byKey(recentOperationKey(operationId(4))),
      );
      final dashboard = tester.getRect(find.byKey(dashboardKey));
      expect(dashboard.top, greaterThanOrEqualTo(lastRecent.bottom));
      final tops = [
        for (var i = 0; i < 4; i++)
          tester.getRect(find.byKey(dashboardWidgetKey(i))).top,
      ];
      for (var i = 1; i < tops.length; i++) {
        expect(tops[i], greaterThan(tops[i - 1]));
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('every widget type draws; an unknown one is skipped', (
      tester,
    ) async {
      server = FakeLedgerServer(unreconciled: 3);
      final connections = FakeConnectionsServer(
        statuses: ['active', 'needs_reauth', 'error'],
        ledger: server,
      );
      server.dashboards['all'] = [
        {'type': 'capital'},
        {
          'type': 'cash_flow',
          'settings': {'period': 'year'},
        },
        {'type': 'widget_from_the_future'},
        {
          'type': 'categories',
          'settings': {'period': 'quarter', 'currency': 'USD'},
        },
        {'type': 'capital_trend'},
        {'type': 'latest_transactions'},
        {'type': 'portfolio_structure'},
        {'type': 'unreconciled'},
        {'type': 'connections_status'},
      ];
      await pumpDashboard(tester, adapter: connections.adapter);
      expect(tester.takeException(), isNull);
      for (final i in [0, 1, 3, 4, 5, 6, 7, 8]) {
        expect(find.byKey(dashboardWidgetKey(i)), findsOneWidget, reason: '$i');
      }
      expect(find.byKey(dashboardWidgetKey(2)), findsNothing);
      // The period and the currency of a widget's settings.
      final flow = server.to('GET', '/v1/analytics/cash-flow').single;
      expect(flow.queryParameters['from'], '2025-12-01');
      expect(flow.queryParameters['to'], '2026-11-28');
      expect(flow.queryParameters['interval'], 'month');
      final categories = server.to('GET', '/v1/analytics/categories').single;
      expect(categories.queryParameters['from'], '2026-09-01');
      expect(categories.queryParameters['currency'], 'USD');
      final history = server.to('GET', '/v1/analytics/capital/history').single;
      expect(history.queryParameters['from'], '2026-11-01');
      expect(history.queryParameters['interval'], 'week');
      // Capital and the structure reuse the capital of the top of Огляд.
      expect(server.to('GET', '/v1/analytics/capital'), hasLength(1));
      Finder inWidget(int i, Finder f) =>
          find.descendant(of: find.byKey(dashboardWidgetKey(i)), matching: f);
      expect(inWidget(0, find.text('12345.67 UAH')), findsOneWidget);
      expect(inWidget(1, find.text('Грошовий потік · 12 місяців')), findsOne);
      expect(inWidget(3, find.text('Категорії · 3 місяці')), findsOneWidget);
      expect(
        find.byKey(dashboardOperationKey(5, operationId(1))),
        findsOneWidget,
      );
      expect(find.byKey(dashboardStructureKey(6, 0)), findsOneWidget);
      expect(inWidget(7, find.text('Чекають звірки: 3')), findsOneWidget);
      expect(
        inWidget(8, find.text('Працюють: 1 · Потребують уваги: 2')),
        findsOneWidget,
      );
      await tapKey(tester, dashboardOpenKey(7));
      expect(find.byKey(dashboardKey), findsNothing);
    });

    testWidgets('a FOP profile shows its turnover as of today', (tester) async {
      await pumpDashboard(tester, choices: MemoryProfileChoiceStore(fopId));
      expect(
        server.to('GET', '/v1/dashboard').last.queryParameters['scope'],
        fopId,
      );
      expect(find.byKey(dashboardWidgetKey(4)), findsOneWidget);
      final turnover = server.to('GET', '/v1/analytics/fop-turnover').single;
      expect(turnover.queryParameters['profile_id'], fopId);
      expect(turnover.queryParameters['as_of'], '2026-11-28');
    });

    testWidgets('an empty layout says so', (tester) async {
      server.dashboards['all'] = [];
      await pumpDashboard(tester);
      expect(find.byKey(dashboardEmptyKey), findsOneWidget);
    });
  });

  group('edit mode (CLI-50)', () {
    testWidgets('move up and down, remove and add save with If-Match', (
      tester,
    ) async {
      await pumpDashboard(tester);
      await tapKey(tester, dashboardEditKey);
      expect(find.byKey(dashboardWidgetKey(0)), findsNothing);

      await tapKey(tester, dashboardMoveUpKey(1));
      expect(server.dashboardSaves.single.$2, '"1"');
      expect(savedTypes(0), [
        'cash_flow',
        'capital',
        'categories',
        'latest_transactions',
      ]);

      await tapKey(tester, dashboardMoveDownKey(2));
      expect(server.dashboardSaves[1].$2, '"2"');
      expect(savedTypes(1), [
        'cash_flow',
        'capital',
        'latest_transactions',
        'categories',
      ]);

      await tapKey(tester, dashboardRemoveKey(0));
      expect(savedTypes(2), ['capital', 'latest_transactions', 'categories']);

      await tapKey(tester, dashboardAddKey);
      // Only the widgets of the scope's kind: no FOP turnover for «all».
      expect(find.byKey(dashboardCatalogKey('portfolio_structure')), findsOne);
      expect(find.byKey(dashboardCatalogKey('fop_turnover')), findsNothing);
      await tapKey(tester, dashboardCatalogKey('unreconciled'));
      expect(savedTypes(3), [
        'capital',
        'latest_transactions',
        'categories',
        'unreconciled',
      ]);
      expect(server.dashboardSaves[3].$2, '"4"');

      await tapKey(tester, dashboardDoneKey);
      expect(find.byKey(dashboardWidgetKey(3)), findsOneWidget);
    });

    testWidgets('a FOP profile may add its turnover', (tester) async {
      server.dashboards[fopId] = layout(['capital']);
      await pumpDashboard(tester, choices: MemoryProfileChoiceStore(fopId));
      await tapKey(tester, dashboardEditKey);
      await tapKey(tester, dashboardAddKey);
      expect(
        find.byKey(dashboardCatalogKey('portfolio_structure')),
        findsNothing,
      );
      await tapKey(tester, dashboardCatalogKey('fop_turnover'));
      expect(server.dashboardSaves.single.$1, fopId);
      expect(savedTypes(0), ['capital', 'fop_turnover']);
    });

    testWidgets('drag reorders', (tester) async {
      await pumpDashboard(tester);
      await tapKey(tester, dashboardEditKey);
      final handle = find.descendant(
        of: find.byKey(dashboardEditRowKey(0)),
        matching: find.byIcon(Icons.drag_indicator_rounded),
      );
      await tester.ensureVisible(handle);
      await tester.pumpAndSettle();
      final row = tester.getRect(find.byKey(dashboardEditRowKey(0)));
      final gesture = await tester.startGesture(tester.getCenter(handle));
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(Offset(0, row.height * 0.11));
        await tester.pump();
      }
      await gesture.up();
      await tester.pumpAndSettle();
      expect(savedTypes(0), [
        'cash_flow',
        'capital',
        'categories',
        'latest_transactions',
      ]);
    });

    testWidgets('a type this build does not draw keeps its slot', (
      tester,
    ) async {
      server.dashboards['all'] = layout(['capital', 'future', 'cash_flow']);
      await pumpDashboard(tester);
      await tapKey(tester, dashboardEditKey);
      expect(find.byKey(dashboardEditRowKey(1)), findsNothing);
      await tapKey(tester, dashboardMoveUpKey(2));
      expect(savedTypes(0), ['cash_flow', 'future', 'capital']);
    });

    testWidgets('412: the layout is read again and the user is told', (
      tester,
    ) async {
      await pumpDashboard(tester);
      await tapKey(tester, dashboardEditKey);
      server.changeDashboardElsewhere('all', layout(['unreconciled']));
      await tapKey(tester, dashboardRemoveKey(0));
      expect(server.dashboardSaves.single.$2, '"1"');
      expect(
        find.text(
          'Віджети змінено в іншому місці. Показано нову версію — '
          'повторіть зміну.',
        ),
        findsOneWidget,
      );
      expect(server.to('GET', '/v1/dashboard'), hasLength(2));
      expect(find.byKey(dashboardEditRowKey(0)), findsOneWidget);
      expect(find.byKey(dashboardEditRowKey(1)), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(dashboardEditRowKey(0)),
          matching: find.text('Незвірене'),
        ),
        findsOneWidget,
      );
      // The next change goes against the new version.
      await tapKey(tester, dashboardRemoveKey(0));
      expect(server.dashboardSaves[1].$2, '"2"');
      expect(savedTypes(1), isEmpty);
    });

    testWidgets('a layout reloaded while the add sheet is open is not '
        'overwritten', (tester) async {
      await pumpDashboard(tester);
      await tapKey(tester, dashboardEditKey);
      await tapKey(tester, dashboardAddKey);
      // A live resync reads the layout another device changed meanwhile.
      server.changeDashboardElsewhere('all', layout(['unreconciled']));
      ProviderScope.containerOf(tester.element(find.byKey(dashboardKey)))
          .invalidate(dashboardLayoutProvider('all'));
      await tester.pumpAndSettle();
      expect(server.to('GET', '/v1/dashboard'), hasLength(2));
      expect(find.byKey(dashboardCatalogKey('capital_trend')), findsOne);

      await tapKey(tester, dashboardCatalogKey('capital_trend'));
      // The add was built from version 1, so it goes against version 1.
      expect(server.dashboardSaves.single.$2, '"1"');
      expect(server.dashboards['all'], layout(['unreconciled']));
      expect(
        find.text(
          'Віджети змінено в іншому місці. Показано нову версію — '
          'повторіть зміну.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(dashboardEditRowKey(0)), findsOneWidget);
      expect(find.byKey(dashboardEditRowKey(1)), findsNothing);
    });
  });

  group('per scope and offline (CLI-50)', () {
    test(
      'each scope has its own layout, kept when the network fails',
      () async {
        server.dashboards[personalId] = layout(['unreconciled']);
        final adapter = server.adapter;
        final respond = adapter.respond;
        final container = ProviderContainer(
          overrides: [
            apiTransportProvider.overrideWithValue(fakeApiTransport(adapter)),
            authStateProvider.overrideWithBuild((ref, _) => AuthState.signedIn),
          ],
        );
        addTearDown(container.dispose);
        List<String>? types(String scope) => container
            .read(dashboardLayoutProvider(scope))
            .value
            ?.value
            .widgets
            .map((w) => w.type)
            .toList();
        final subs = [
          container.listen(dashboardLayoutProvider('all'), (_, _) {}),
          container.listen(dashboardLayoutProvider(personalId), (_, _) {}),
        ];
        addTearDown(() {
          for (final s in subs) {
            s.close();
          }
        });
        await container.read(dashboardLayoutProvider('all').future);
        await container.read(dashboardLayoutProvider(personalId).future);
        expect(types('all'), [
          'capital',
          'cash_flow',
          'categories',
          'latest_transactions',
        ]);
        expect(types(personalId), ['unreconciled']);
        expect(
          container.read(dashboardLayoutProvider('all')).value?.etag,
          '"1"',
        );
        expect(server.to('GET', '/v1/dashboard'), hasLength(2));

        // Read again: from memory, no request.
        await container.read(dashboardLayoutProvider('all').future);
        expect(server.to('GET', '/v1/dashboard'), hasLength(2));

        // Offline: a reload fails, the last layout of each scope stays.
        adapter.respond = (o) => throw DioException.connectionError(
          requestOptions: o,
          reason: 'test: offline',
        );
        container.invalidate(dashboardLayoutProvider);
        await expectLater(
          container.read(dashboardLayoutProvider('all').future),
          throwsA(anything),
        );
        expect(container.read(dashboardLayoutProvider('all')).hasError, isTrue);
        expect(types('all'), hasLength(4));
        expect(types(personalId), ['unreconciled']);
        adapter.respond = respond;
      },
    );

    testWidgets('switching profiles keeps the layout of «all»', (tester) async {
      server.dashboards[personalId] = layout(['unreconciled']);
      final choices = MemoryProfileChoiceStore();
      await pumpDashboard(tester, choices: choices);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(OverviewScreen)),
      );
      container.read(selectedProfileProvider.notifier).select(personalId);
      await tester.pumpAndSettle();
      expect(find.byKey(dashboardWidgetKey(0)), findsOneWidget);
      expect(find.byKey(dashboardWidgetKey(1)), findsNothing);
      container.read(selectedProfileProvider.notifier).select(null);
      await tester.pumpAndSettle();
      expect(find.byKey(dashboardWidgetKey(3)), findsOneWidget);
      expect(
        server
            .to('GET', '/v1/dashboard')
            .map((o) => o.queryParameters['scope']),
        ['all', personalId],
      );
    });
  });

  group('accessibility', () {
    testWidgets('each widget reads a summary; every action is labelled', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpDashboard(tester);
      expect(
        find.bySemanticsLabel(RegExp(r'^Віджет «Капітал»: 12345\.67 UAH')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^Віджет «Грошовий потік · цей місяць»')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp(r'^Віджет «Останні операції»: Операцій')),
        findsOneWidget,
      );
      expect(unlabelledInteractiveNodes(tester), isEmpty);
      await tapKey(tester, dashboardEditKey);
      expect(find.byTooltip('Вище: Грошовий потік'), findsOneWidget);
      expect(find.byTooltip('Нижче: Капітал'), findsOneWidget);
      expect(find.byTooltip('Прибрати: Капітал'), findsOneWidget);
      expect(unlabelledInteractiveNodes(tester), isEmpty);
      semantics.dispose();
    });

    for (final size in const [Size(320, 568), Size(1280, 800)]) {
      testWidgets('text 2.0 at ${size.width.toInt()}: widgets stack, no '
          'overflow', (tester) async {
        server.dashboards['all'] = layout([
          'capital',
          'cash_flow',
          'categories',
          'capital_trend',
          'latest_transactions',
          'portfolio_structure',
          'unreconciled',
        ]);
        await pumpDashboard(tester, size: size, textScale: 2);
        expect(tester.takeException(), isNull);
        final rects = [
          for (var i = 0; i < 7; i++)
            tester.getRect(find.byKey(dashboardWidgetKey(i))),
        ];
        for (var i = 1; i < rects.length; i++) {
          expect(rects[i].top, greaterThanOrEqualTo(rects[i - 1].bottom));
          expect(rects[i].left, rects[0].left);
        }
        await tapKey(tester, dashboardEditKey);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('high contrast and no glass keep the widgets', (tester) async {
      await pumpDashboard(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(OverviewScreen)),
      );
      container.read(appearanceProvider.notifier)
        ..setHighContrast(true)
        ..setNoGlass(true);
      await tester.pumpAndSettle();
      expect(find.byKey(dashboardWidgetKey(0)), findsOneWidget);
      expect(find.byKey(dashboardWidgetKey(3)), findsOneWidget);
      expect(tester.takeException(), isNull);
      // No widget draws its own blur: every glass surface is the shell's.
      expect(
        find.descendant(
          of: find.byKey(dashboardKey),
          matching: find.byType(BackdropFilter),
        ),
        findsNothing,
      );
    });
  });
}
