// Портфель: current vs target allocation, the targets editor and the
// rebalancing calculator, all on the server's figures (CLI-13, CLI-42,
// DOM-75, DOM-76, MON-1).
import 'package:flutter_test/flutter_test.dart';
import 'package:fynona/finance/portfolio.dart';
import 'package:fynona/screens/account/subscription_screen.dart'
    show SubscriptionScreen, planOfferKey;
import 'package:fynona/screens/investments/investments_screen.dart';
import 'package:fynona/screens/investments/portfolio_screen.dart';
import 'package:fynona/shell/router.dart';
import 'package:material_ui/material_ui.dart';

import 'semantics_test.dart' show unlabelledInteractiveNodes;
import 'support/api_fakes.dart';
import 'support/auth_fakes.dart';
import 'support/harness.dart';
import 'support/investment_fakes.dart';

late FakeInvestmentServer server;

Future<void> pumpAt(
  WidgetTester tester,
  String at, {
  Size size = const Size(390, 844),
  List<Locale> locales = const [Locale('uk')],
}) => pumpApp(
  tester,
  initialLocation: at,
  size: size,
  locales: locales,
  transport: fakeApiTransport(server.adapter),
);

Future<void> tapKey(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key).first);
  await tester.pumpAndSettle();
}

Future<void> enter(WidgetTester tester, Key key, String text) async {
  await tester.enterText(find.byKey(key), text);
  await tester.pumpAndSettle();
}

/// Opens the dropdown [key] and picks [text] in its menu.
Future<void> choose(WidgetTester tester, Key key, String text) async {
  await tapKey(tester, key);
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

String textOf(WidgetTester tester, Key key) => tester
    .widgetList<Text>(
      find.descendant(
        of: find.byKey(key),
        matching: find.byType(Text),
        matchRoot: true,
      ),
    )
    .map((t) => t.data)
    .join('\n');

bool saveEnabled(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byKey(targetsSaveKey)).onPressed != null;

String? errorOf(WidgetTester tester, Key key) => tester
    .widget<InputDecorator>(
      find.descendant(
        of: find.byKey(key),
        matching: find.byType(InputDecorator),
      ),
    )
    .decoration
    .errorText;

void classTargets() {
  server
    ..basis = 'class'
    ..targets = [
      {'class': 'stock', 'weight': '60'},
      {'class': 'crypto', 'weight': '40'},
    ];
}

void main() {
  setUp(() => server = FakeInvestmentServer());

  group('weights (decimal, never double)', () {
    test('the live sum is exact and only 100 is full', () {
      final w = ['33.33', '33.33', '33.33'].map((t) => parseWeight(t)!);
      expect(weightSum(w).toString(), '99.99');
      expect(isFullAllocation(weightSum(w)), isFalse);
      final full = [
        '33.3333',
        '33,3333',
        '33.3334',
      ].map((t) => parseWeight(t)!);
      expect(weightSum(full).toString(), '100.0000');
      expect(isFullAllocation(weightSum(full)), isTrue);
      expect(parseWeight('1.23456'), isNull);
      expect(parseWeight('-5'), isNull);
      expect(parseWeight('1e2'), isNull);
    });
  });

  group('allocation (DOM-75)', () {
    testWidgets('Інвестиції opens a profile\'s portfolio with the server\'s '
        'allocation, cash and unpriced holdings', (tester) async {
      final semantics = tester.ensureSemantics();
      classTargets();
      await pumpAt(tester, investmentsPath);
      await tapKey(tester, portfolioTileKey(investId));
      expect(find.byType(PortfolioScreen), findsOneWidget);
      expect(
        tester.getSemantics(find.byKey(allocationRowKey(0))),
        matchesSemantics(
          label: 'Акції: 3800.00 UAH, зараз 76.00 відсотків, ціль 60 відсотків',
        ),
      );
      expect(
        tester.getSemantics(find.byKey(allocationRowKey(1))),
        matchesSemantics(
          label:
              'Криптовалюта: 1200.00 UAH, зараз 24.00 відсотків, '
              'ціль 40 відсотків',
        ),
      );
      expect(find.byKey(allocationRowKey(2)), findsNothing);
      expect(
        textOf(tester, portfolioCashKey),
        'Гроші поза розподілом: 2345.67 UAH',
      );
      expect(
        textOf(tester, portfolioUnpricedKey('BOND')),
        'ОВДП 2027: 5 BOND — немає ціни',
      );
      expect(textOf(tester, targetRowKey(0)), contains('60 %'));
      semantics.dispose();
    });

    testWidgets('without targets every held class is listed without one', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpAt(tester, portfolioPath(investId));
      expect(find.byKey(portfolioTargetsEmptyKey), findsOneWidget);
      expect(
        tester.getSemantics(find.byKey(allocationRowKey(0))),
        matchesSemantics(
          label: 'Криптовалюта: 1200.00 UAH, зараз 24.00 відсотків, без цілі',
        ),
      );
      expect(find.byKey(calculatorNeedsTargetsKey), findsOneWidget);
      expect(find.byKey(calculatorRunKey), findsNothing);
      semantics.dispose();
    });
  });

  group('targets editor (DOM-75)', () {
    testWidgets('99.99 % cannot be saved; exactly 100 % is sent as typed', (
      tester,
    ) async {
      await pumpAt(tester, portfolioPath(investId));
      await tapKey(tester, portfolioEditTargetsKey);
      await enter(tester, targetWeightKey('stock'), '33.33');
      await enter(tester, targetWeightKey('bond'), '33.33');
      await enter(tester, targetWeightKey('crypto'), '33.33');
      expect(
        textOf(tester, targetsSumKey),
        'Разом: 99.99 % · має бути рівно 100 %',
      );
      expect(saveEnabled(tester), isFalse);
      await enter(tester, targetWeightKey('crypto'), '33,34');
      expect(textOf(tester, targetsSumKey), 'Разом: 100.00 %');
      expect(saveEnabled(tester), isTrue);
      await tapKey(tester, targetsSaveKey);
      final body = FakeAuthServer.bodyOf(
        server.to('PUT', '/v1/portfolios/$investId/targets').single,
      );
      expect(body, {
        'targets': [
          {'class': 'stock', 'weight': '33.33'},
          {'class': 'bond', 'weight': '33.33'},
          {'class': 'crypto', 'weight': '33.34'},
        ],
      });
      expect(find.byKey(targetsSaveKey), findsNothing);
      expect(textOf(tester, targetRowKey(2)), contains('33.34 %'));
    });

    testWidgets('a weight above 100 or with five decimals is refused', (
      tester,
    ) async {
      await pumpAt(tester, portfolioPath(investId));
      await tapKey(tester, portfolioEditTargetsKey);
      await enter(tester, targetWeightKey('stock'), '100.00001');
      expect(errorOf(tester, targetWeightKey('stock')), isNotNull);
      expect(textOf(tester, targetsSumKey), startsWith('Разом: — %'));
      expect(saveEnabled(tester), isFalse);
      await enter(tester, targetWeightKey('stock'), '101');
      expect(errorOf(tester, targetWeightKey('stock')), isNotNull);
      expect(saveEnabled(tester), isFalse);
    });

    testWidgets('by instrument: the profile\'s instruments get weights', (
      tester,
    ) async {
      await pumpAt(tester, portfolioPath(investId));
      await tapKey(tester, portfolioEditTargetsKey);
      await choose(tester, targetsBasisKey, 'інструментами');
      await enter(tester, targetWeightKey(acmeId), '60');
      await enter(tester, targetWeightKey(btcId), '40');
      await tapKey(tester, targetsSaveKey);
      final body = FakeAuthServer.bodyOf(
        server.to('PUT', '/v1/portfolios/$investId/targets').single,
      );
      expect(body['targets'], [
        {'instrument_id': acmeId, 'weight': '60'},
        {'instrument_id': btcId, 'weight': '40'},
      ]);
      expect(server.basis, 'instrument');
    });

    testWidgets('the server\'s 422 shows in the editor', (tester) async {
      server.refuseTargets = 'portfolio.targets_sum';
      await pumpAt(tester, portfolioPath(investId));
      await tapKey(tester, portfolioEditTargetsKey);
      await enter(tester, targetWeightKey('stock'), '100');
      await tapKey(tester, targetsSaveKey);
      expect(find.byKey(targetsErrorKey), findsOneWidget);
      expect(find.text('Цілі не прийнято'), findsOneWidget);
      expect(find.byKey(targetsSaveKey), findsOneWidget);
    });

    testWidgets('emptying every row clears the targets', (tester) async {
      classTargets();
      await pumpAt(tester, portfolioPath(investId));
      await tapKey(tester, portfolioEditTargetsKey);
      await enter(tester, targetWeightKey('stock'), '');
      await enter(tester, targetWeightKey('crypto'), '');
      expect(saveEnabled(tester), isTrue);
      await tapKey(tester, targetsSaveKey);
      final body = FakeAuthServer.bodyOf(
        server.to('PUT', '/v1/portfolios/$investId/targets').single,
      );
      expect(body, {'targets': <Object?>[]});
      expect(find.byKey(portfolioTargetsEmptyKey), findsOneWidget);
    });
  });

  group('calculator (DOM-75, DOM-76)', () {
    testWidgets('rebalance: trades with quantities and amounts', (
      tester,
    ) async {
      classTargets();
      await pumpAt(tester, portfolioPath(investId));
      expect(
        textOf(tester, calculatorNoteKey),
        'Це лише розрахунок: нічого не купується й не продається, '
        'податки не враховано.',
      );
      await tapKey(tester, calculatorRunKey);
      final body = FakeAuthServer.bodyOf(
        server
            .to('POST', '/v1/portfolios/$investId/rebalance-calculations')
            .single,
      );
      expect(body, {'mode': 'rebalance'});
      expect(
        textOf(tester, tradeKey(0)),
        'Продати 3 Acme Corp (ACME) на 1140.00 UAH\n'
        'Ціна: 380.000000000000000000 UAH',
      );
      expect(
        textOf(tester, tradeKey(1)),
        startsWith('Купити 0.00047000 Bitcoin (BTC) на 1128.00 UAH'),
      );
      expect(textOf(tester, calculatorCashLeftKey), contains('12.00 UAH'));
      expect(find.byKey(calculatorNoteKey), findsOneWidget);
    });

    testWidgets('deposit: the amount is sent and only buys come back', (
      tester,
    ) async {
      classTargets();
      await pumpAt(tester, portfolioPath(investId));
      await choose(tester, calculatorModeKey, 'Поповнення');
      await tapKey(tester, calculatorRunKey);
      expect(
        server.to('POST', '/v1/portfolios/$investId/rebalance-calculations'),
        isEmpty,
      );
      await enter(tester, calculatorAmountKey, '1 000,50');
      await tapKey(tester, calculatorRunKey);
      final body = FakeAuthServer.bodyOf(
        server
            .to('POST', '/v1/portfolios/$investId/rebalance-calculations')
            .single,
      );
      expect(body, {'mode': 'deposit', 'amount': '1000.50'});
      expect(
        textOf(tester, tradeKey(0)),
        startsWith('Купити 2 Acme Corp (ACME) на 760.00 UAH'),
      );
      expect(find.text('Пропоновані угоди: Поповнення'), findsOneWidget);
    });

    testWidgets('withdraw: sales raise the amount', (tester) async {
      classTargets();
      await pumpAt(tester, portfolioPath(investId));
      await choose(tester, calculatorModeKey, 'Виведення');
      await enter(tester, calculatorAmountKey, '1000');
      await tapKey(tester, calculatorRunKey);
      final body = FakeAuthServer.bodyOf(
        server
            .to('POST', '/v1/portfolios/$investId/rebalance-calculations')
            .single,
      );
      expect(body, {'mode': 'withdraw', 'amount': '1000'});
      expect(
        textOf(tester, tradeKey(0)),
        startsWith('Продати 3 Acme Corp (ACME) на 1140.00 UAH'),
      );
      expect(find.byKey(tradeKey(1)), findsNothing);
    });

    testWidgets('Free: 402 shows the upgrade state, targets stay editable', (
      tester,
    ) async {
      classTargets();
      server.rebalanceAllowed = false;
      await pumpAt(tester, portfolioPath(investId));
      await tapKey(tester, calculatorRunKey);
      expect(find.byKey(planOfferKey), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.byKey(calculatorUpgradeKey), findsOneWidget);
      expect(
        textOf(tester, calculatorUpgradeKey),
        contains('Калькулятор не входить у ваш тариф'),
      );
      expect(find.byKey(tradeKey(0)), findsNothing);
      await tapKey(tester, portfolioEditTargetsKey);
      await enter(tester, targetWeightKey('stock'), '50');
      await enter(tester, targetWeightKey('crypto'), '50');
      await tapKey(tester, targetsSaveKey);
      expect(
        server.to('PUT', '/v1/portfolios/$investId/targets'),
        hasLength(1),
      );
      await tapKey(tester, calculatorPlansKey);
      expect(find.byType(SubscriptionScreen), findsOneWidget);
    });
  });

  group('wide windows and labels (CLI-13, CLI-42)', () {
    testWidgets('master-detail at 1280×800', (tester) async {
      classTargets();
      await pumpAt(tester, investmentsPath, size: const Size(1280, 800));
      await tapKey(tester, portfolioTileKey(investId));
      expect(find.byType(PortfolioScreen), findsNothing);
      expect(find.byKey(investmentsDetailKey), findsOneWidget);
      expect(find.byKey(allocationRowKey(0)), findsOneWidget);
      final list = tester.getRect(find.byKey(investmentsMasterKey));
      final detail = tester.getRect(find.byKey(investmentsDetailKey));
      expect(detail.left, greaterThanOrEqualTo(list.right));
      await tapKey(tester, custodyAccountKey(brokerId));
      expect(find.byKey(allocationRowKey(0)), findsNothing);
      expect(find.byKey(holdingKey(brokerId, 'ACME')), findsOneWidget);
    });

    testWidgets('narrow window with large text: no overflow', (tester) async {
      classTargets();
      await pumpApp(
        tester,
        initialLocation: portfolioPath(investId),
        size: const Size(320, 640),
        textScale: 2,
        transport: fakeApiTransport(server.adapter),
      );
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.byKey(calculatorRunKey), 100);
      expect(tester.takeException(), isNull);
    });

    for (final lang in ['uk', 'ru', 'en']) {
      testWidgets('$lang: the portfolio, editor and calculator are labelled', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        classTargets();
        await pumpAt(
          tester,
          investmentsPath,
          size: const Size(1280, 800),
          locales: [Locale(lang)],
        );
        await tapKey(tester, portfolioTileKey(investId));
        expect(unlabelledInteractiveNodes(tester), isEmpty);
        await tapKey(tester, calculatorRunKey);
        expect(find.byKey(tradeKey(0)), findsOneWidget);
        expect(unlabelledInteractiveNodes(tester), isEmpty);
        await tapKey(tester, portfolioEditTargetsKey);
        expect(unlabelledInteractiveNodes(tester), isEmpty);
        semantics.dispose();
      });
    }
  });
}
