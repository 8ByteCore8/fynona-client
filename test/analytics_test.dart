// Аналітика (CLI-51, CLI-11, CLI-1) and the Операції totals (API-32, the
// profile report of owner Q2): every figure comes from the fake server and
// is shown as sent; partial answers and empty periods say so.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fynona/finance/analytics.dart';
import 'package:fynona/finance/operations.dart';
import 'package:fynona/screens/account/account_widgets.dart';
import 'package:fynona/screens/analytics_screen.dart';
import 'package:fynona/screens/operations/operation_detail.dart';
import 'package:fynona/screens/operations/operation_dialogs.dart';
import 'package:fynona/screens/operations_screen.dart';
import 'package:fynona/shell/profile_switcher.dart';
import 'package:fynona/shell/router.dart';
import 'package:fynona_api/fynona_api.dart' show OperationKind;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'support/api_fakes.dart';
import 'support/harness.dart';
import 'support/ledger_fakes.dart';

late FakeLedgerServer server;

Future<void> pumpAnalytics(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  String at = analyticsPath,
  List<Locale> locales = const [Locale('uk')],
}) => pumpApp(
  tester,
  size: size,
  initialLocation: at,
  locales: locales,
  transport: fakeApiTransport(server.adapter),
  overrides: [todayProvider.overrideWithValue(DateTime(2026, 11, 28))],
);

Map<String, Object?> lastQuery(String path) =>
    server.to('GET', path).last.queryParameters;

Future<void> selectProfile(WidgetTester tester, String id) async {
  await tester.tap(find.byType(ProfileSwitcher));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(profileOptionKey(id)));
  await tester.pumpAndSettle();
}

Future<void> scrollTo(WidgetTester tester, Key key) async {
  await tester.scrollUntilVisible(
    find.byKey(key),
    200,
    scrollable: find.descendant(
      of: find.byKey(analyticsListKey),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => server = FakeLedgerServer(count: 10));

  group('Аналітика', () {
    testWidgets('the category switch and opened parents survive a reload', (
      tester,
    ) async {
      await pumpAnalytics(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byKey(analyticsCategoriesKey)),
      );
      // A new period reads the totals again through the loading state.
      var day = 1;
      Future<void> reload() async {
        day++;
        container
            .read(analyticsPeriodProvider.notifier)
            .set(
              AnalyticsPeriod.range(
                DateTime(2026, 11, day),
                DateTime(2026, 11, 28),
                DateTime(2026, 11, 28),
              ),
            );
        await tester.pump();
        // The section shows its spinner while the totals load again.
        expect(
          find.descendant(
            of: find.byKey(analyticsCategoriesKey),
            matching: find.byType(CircularProgressIndicator),
          ),
          findsOneWidget,
        );
        await tester.pumpAndSettle();
      }

      await tester.tap(find.byKey(categoryRowKey(foodId)));
      await tester.pumpAndSettle();
      final before = server.to('GET', '/v1/analytics/categories').length;
      await reload();
      expect(
        server.to('GET', '/v1/analytics/categories'),
        hasLength(before + 1),
      );
      expect(find.byKey(categoryRowKey(cafeId)), findsOneWidget);

      await tester.tap(find.byKey(analyticsIncomeKey));
      await tester.pumpAndSettle();
      await reload();
      expect(
        tester.widget<ChoiceChip>(find.byKey(analyticsIncomeKey)).selected,
        isTrue,
      );
      expect(find.byKey(categoryRowKey(salaryId)), findsOneWidget);
      expect(find.byKey(categoryRowKey(foodId)), findsNothing);
    });

    testWidgets('shows the server figures as sent, for the current month', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpAnalytics(tester);
      expect(find.textContaining('листопад 2026'), findsOneWidget);
      final flow = lastQuery('/v1/analytics/cash-flow');
      expect(flow['scope'], 'all');
      expect(flow['from'], '2026-11-01');
      expect(flow['to'], '2026-11-28');
      expect(flow['interval'], 'week');
      expect(flow.containsKey('currency'), isFalse);
      expect(
        tester.widget<Text>(find.byKey(analyticsFlowSummaryKey)).data,
        'Надходження 15000.00 UAH · витрати 17000.00 UAH · '
        'різниця -2000.00 UAH',
      );
      expect(
        tester.getSemantics(find.byKey(flowBucketKey(0))).label,
        allOf(
          startsWith('1 лист. 2026'),
          endsWith(
            ': надходження 12000.00 UAH, витрати 8000.00 UAH, '
            'різниця 4000.00 UAH',
          ),
        ),
      );
      // Categories: the expense tree, closed, then opened to its child.
      expect(find.text('300.00 UAH'), findsOneWidget);
      expect(find.byKey(categoryRowKey(cafeId)), findsNothing);
      await tester.tap(find.byKey(categoryRowKey(foodId)));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.byKey(categoryRowKey(cafeId))).label,
        'Кафе: 100.00 UAH',
      );
      await tester.tap(find.byKey(analyticsIncomeKey));
      await tester.pumpAndSettle();
      expect(find.byKey(categoryRowKey(salaryId)), findsOneWidget);
      expect(find.byKey(categoryRowKey(foodId)), findsNothing);

      await scrollTo(tester, analyticsCapitalKey);
      expect(find.text('На кінець періоду: 12345.67 UAH'), findsOneWidget);
      expect(
        tester.getSemantics(find.byKey(capitalPointKey(1))).label,
        allOf(startsWith('15 лист. 2026'), endsWith(': капітал 12500.00 UAH')),
      );
      // «Усі профілі» holds the FOP profile, so its turnover is shown.
      await scrollTo(tester, fopTurnoverKey(fopId));
      expect(lastQuery('/v1/analytics/fop-turnover'), {
        'profile_id': fopId,
        'as_of': '2026-11-28',
      });
      expect(
        find.bySemanticsLabel(
          'ФОП, ФОП, 3 група: оборот 8577391.65 UAH з ліміту 10091049.00 UAH, '
          '85.00 %. Понад 80 % ліміту',
        ),
        findsOneWidget,
      );
      expect(find.byKey(analyticsPartialKey('cash-flow')), findsNothing);
      semantics.dispose();
    });

    testWidgets('a partial answer names the missing rates and prices', (
      tester,
    ) async {
      server.analyticsPartial = true;
      await pumpAnalytics(tester);
      expect(
        find.descendant(
          of: find.byKey(analyticsPartialKey('cash-flow')),
          matching: find.textContaining(
            'Неповні дані: немає курсів USD 3 лист. 2026',
          ),
        ),
        findsOneWidget,
      );
      await scrollTo(tester, analyticsPartialKey('capital'));
      expect(
        find.descendant(
          of: find.byKey(analyticsPartialKey('capital')),
          matching: find.textContaining(
            RegExp('немає курсів USD 3 лист. 2026.*\n.*немає цін AAPL 15 лист'),
          ),
        ),
        findsOneWidget,
      );
      // The figures are still there: the notice does not block.
      expect(find.byKey(analyticsFlowSummaryKey), findsOneWidget);
    });

    testWidgets('an empty period shows an empty state, not zeros', (
      tester,
    ) async {
      server.analyticsEmpty = true;
      await pumpAnalytics(tester);
      expect(find.byKey(analyticsEmptyKey('cash-flow')), findsOneWidget);
      expect(find.byType(FlowBars), findsNothing);
      expect(find.byKey(analyticsFlowSummaryKey), findsNothing);
      expect(find.byKey(analyticsEmptyKey('categories')), findsOneWidget);
      await scrollTo(tester, analyticsEmptyKey('capital'));
      expect(find.byType(TrendLine), findsNothing);
      expect(find.textContaining('0.00 UAH'), findsNothing);
    });

    testWidgets('months step back and not past this one; a range is custom', (
      tester,
    ) async {
      await pumpAnalytics(tester);
      final next = tester.widget<IconButton>(find.byKey(analyticsNextKey));
      expect(next.onPressed, isNull);
      await tester.tap(find.byKey(analyticsPrevKey));
      await tester.pumpAndSettle();
      expect(find.textContaining('жовтень 2026'), findsOneWidget);
      expect(lastQuery('/v1/analytics/cash-flow')['from'], '2026-10-01');
      expect(lastQuery('/v1/analytics/cash-flow')['to'], '2026-10-31');
      expect(lastQuery('/v1/analytics/categories')['to'], '2026-10-31');
      expect(lastQuery('/v1/analytics/fop-turnover')['as_of'], '2026-10-31');
      await tester.tap(find.byKey(analyticsNextKey));
      await tester.pumpAndSettle();
      expect(lastQuery('/v1/analytics/cash-flow')['to'], '2026-11-28');

      final container = ProviderScope.containerOf(
        tester.element(find.byType(AnalyticsScreen)),
      );
      container
          .read(analyticsPeriodProvider.notifier)
          .set(
            AnalyticsPeriod.range(
              DateTime(2026, 1, 1),
              DateTime(2026, 12, 31),
              DateTime(2026, 11, 28),
            ),
          );
      await tester.pumpAndSettle();
      final q = lastQuery('/v1/analytics/capital/history');
      expect(q['from'], '2026-01-01');
      expect(q['to'], '2026-11-28');
      expect(q['interval'], 'month');
    });

    testWidgets('the display currency goes to every analytics read', (
      tester,
    ) async {
      await pumpAnalytics(tester);
      await tester.tap(find.byKey(analyticsCurrencyKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(analyticsCurrencyOptionKey('USD')));
      await tester.pumpAndSettle();
      for (final path in [
        '/v1/analytics/cash-flow',
        '/v1/analytics/categories',
        '/v1/analytics/capital/history',
      ]) {
        expect(lastQuery(path)['currency'], 'USD', reason: path);
      }
      expect(find.textContaining('15000.00 USD'), findsOneWidget);
    });

    testWidgets('the profile of the switcher is the scope; FOP only for FOP', (
      tester,
    ) async {
      await pumpAnalytics(tester);
      await selectProfile(tester, personalId);
      expect(lastQuery('/v1/analytics/cash-flow')['scope'], personalId);
      expect(lastQuery('/v1/analytics/categories')['scope'], personalId);
      expect(lastQuery('/v1/analytics/capital/history')['scope'], personalId);
      expect(find.byKey(analyticsFopKey), findsNothing);
      // One profile shows the money between profiles apart.
      expect(
        find.text('Між профілями: надійшло 500.00 UAH, передано 0.00 UAH'),
        findsOneWidget,
      );
      await selectProfile(tester, fopId);
      await scrollTo(tester, fopTurnoverKey(fopId));
      expect(find.byKey(fopTurnoverKey(fopId)), findsOneWidget);
    });

    testWidgets('FOP turnover: exceeded and not applicable', (tester) async {
      server
        ..fopStatus = 'exceeded'
        ..fopPercent = '104.20';
      await pumpAnalytics(tester);
      await scrollTo(tester, fopTurnoverKey(fopId));
      final progress = tester.widget<LimitProgress>(find.byType(LimitProgress));
      expect(progress.state, LimitState.exceeded);
      expect(progress.basisPoints, 10420);
      expect(progress.value, '104.20 %');
      expect(progress.detail, contains('Ліміт перевищено'));

      server
        ..fopStatus = 'not_applicable'
        ..fopReason = 'no_limit_version';
      refreshAnalyticsIn(tester);
      await tester.pumpAndSettle();
      expect(find.byType(LimitProgress), findsNothing);
      expect(find.text('ФОП: ліміт на цей рік ще не внесено'), findsOneWidget);
    });

    testWidgets(
      '«Звіт профілю» opens Операції filtered by profile and period',
      (tester) async {
        await pumpAnalytics(tester);
        expect(find.byKey(analyticsReportKey), findsNothing);
        await selectProfile(tester, personalId);
        await tester.tap(find.byKey(analyticsPrevKey));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(analyticsReportKey));
        await tester.pumpAndSettle();
        expect(find.byKey(operationsListKey), findsOneWidget);
        final list = lastQuery('/v1/transactions');
        final totals = lastQuery('/v1/transactions/totals');
        for (final q in [list, totals]) {
          expect(q['profile_id'], personalId);
          expect(q['from'], '2026-10-01');
          expect(q['to'], '2026-10-31');
        }
        expect(find.byKey(operationsTotalsKey), findsOneWidget);
      },
    );

    for (final (name, size, columns) in [
      ('compact', const Size(390, 844), false),
      ('medium', const Size(800, 900), false),
      ('expanded', const Size(1280, 800), true),
    ]) {
      testWidgets('$name window lays out without overflow', (tester) async {
        await pumpAnalytics(tester, size: size);
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(analyticsColumnsKey),
          columns ? findsOneWidget : findsNothing,
        );
        expect(find.byKey(analyticsCategoriesKey), findsOneWidget);
      });
    }

    for (final (locale, title) in [
      (const Locale('ru'), 'Денежный поток'),
      (const Locale('en'), 'Cash flow'),
    ]) {
      testWidgets('strings in $locale', (tester) async {
        await pumpAnalytics(tester, locales: [locale]);
        expect(find.text(title), findsOneWidget);
      });
    }
  });

  group('today is the date in Kyiv', () {
    test('a clock east of Kyiv just after local midnight', () {
      // 00:30 on December 1 in Tokyo is still November 30 in Kyiv (UTC+2).
      expect(
        kyivDate(DateTime.parse('2026-12-01T00:30:00+09:00')),
        DateTime(2026, 11, 30),
      );
      expect(
        AnalyticsPeriod.month(
          kyivDate(DateTime.parse('2026-12-01T00:30:00+09:00')),
          kyivDate(DateTime.parse('2026-12-01T00:30:00+09:00')),
        ).to,
        '2026-11-30',
      );
    });

    test('winter is UTC+2, summer UTC+3, switching on the EU Sundays', () {
      expect(
        kyivDate(DateTime.utc(2026, 1, 10, 21, 59)),
        DateTime(2026, 1, 10),
      );
      expect(kyivDate(DateTime.utc(2026, 1, 10, 22)), DateTime(2026, 1, 11));
      expect(
        kyivDate(DateTime.utc(2026, 7, 10, 20, 59)),
        DateTime(2026, 7, 10),
      );
      expect(kyivDate(DateTime.utc(2026, 7, 10, 21)), DateTime(2026, 7, 11));
      // Summer time starts at 01:00 UTC on March 29, 2026 and ends at
      // 01:00 UTC on October 25, 2026.
      expect(
        kyivDate(DateTime.utc(2026, 3, 28, 21, 30)),
        DateTime(2026, 3, 28),
      );
      expect(
        kyivDate(DateTime.utc(2026, 3, 29, 21, 30)),
        DateTime(2026, 3, 30),
      );
      expect(
        kyivDate(DateTime.utc(2026, 10, 24, 21, 30)),
        DateTime(2026, 10, 25),
      );
      expect(
        kyivDate(DateTime.utc(2026, 10, 25, 21, 30)),
        DateTime(2026, 10, 25),
      );
    });
  });

  group('Операції totals', () {
    testWidgets('the totals of exactly the active filters', (tester) async {
      await pumpAnalytics(tester, at: operationsPath);
      expect(
        find.descendant(
          of: find.byKey(operationsTotalsKey),
          matching: find.text('3 операції'),
        ),
        findsOneWidget,
      );
      expect(
        find.text('UAH: надходження 1000.00, витрати 250.50, разом 749.50'),
        findsOneWidget,
      );
      // One currency: no converted line.
      expect(find.textContaining('Усього:'), findsNothing);
      final container = ProviderScope.containerOf(
        tester.element(find.byKey(operationsListKey)),
      );
      container
          .read(operationFilterProvider.notifier)
          .set(
            OperationFilter(
              accountId: cashId,
              categoryId: foodId,
              kind: OperationKind.expense,
              from: '2026-11-01',
              to: '2026-11-15',
            ),
          );
      await tester.pumpAndSettle();
      final list = lastQuery('/v1/transactions')..remove('limit');
      final totals = lastQuery('/v1/transactions/totals');
      expect(totals, list..remove('cursor'));
      expect(totals, {
        'account_id': cashId,
        'category_id': foodId,
        'kind': 'expense',
        'from': '2026-11-01',
        'to': '2026-11-15',
      });
    });

    testWidgets('several currencies add the display line and its notice', (
      tester,
    ) async {
      server
        ..totalsMultiCurrency = true
        ..analyticsPartial = true;
      await pumpAnalytics(tester, at: operationsPath);
      expect(
        find.text('USD: надходження 0.00, витрати 10.00, разом -10.00'),
        findsOneWidget,
      );
      expect(
        find.text(
          'Усього: надходження 1000.00 UAH, витрати 665.50 UAH, '
          'разом 334.50 UAH',
        ),
        findsOneWidget,
      );
      expect(find.byKey(operationsTotalsPartialKey), findsOneWidget);
    });

    testWidgets('an edit or a delete reads the totals again', (tester) async {
      await pumpAnalytics(
        tester,
        at: operationsPath,
        size: const Size(1280, 800),
      );
      int totalsReads() => server.to('GET', '/v1/transactions/totals').length;
      final before = totalsReads();

      await tester.tap(find.text('Операція 2'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(operationEditKey));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(operationAmountFieldKey), '250,75');
      await tester.tap(find.byKey(operationSubmitKey));
      await tester.pumpAndSettle();
      expect(
        server.to('PATCH', '/v1/transactions/${operationId(2)}'),
        hasLength(1),
      );
      final afterEdit = totalsReads();
      expect(afterEdit, greaterThan(before));

      await tester.tap(find.byKey(operationDeleteKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(confirmDialogOkKey));
      await tester.pumpAndSettle();
      expect(
        server.to('DELETE', '/v1/transactions/${operationId(2)}'),
        hasLength(1),
      );
      expect(totalsReads(), greaterThan(afterEdit));
    });

    testWidgets('nothing selected shows no totals bar', (tester) async {
      server.totalsCount = 0;
      await pumpAnalytics(tester, at: operationsPath);
      expect(find.byKey(operationsTotalsKey), findsNothing);
    });
  });
}

/// Reads Аналітика again, as a live event would.
void refreshAnalyticsIn(WidgetTester tester) {
  final container = ProviderScope.containerOf(
    tester.element(find.byType(AnalyticsScreen)),
  );
  container
    ..invalidate(fopTurnoverProvider)
    ..invalidate(cashFlowProvider);
}
