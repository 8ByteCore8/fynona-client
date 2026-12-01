// Інвестиції: custody accounts, holdings, lots and prices, manual
// investment operations, instruments and prices; Огляд with holdings and
// the structure of assets (CLI-12, CLI-13, CLI-42, CLI-51, DOM-4, DOM-16,
// DOM-63, DOM-70…DOM-73).
import 'package:flutter_test/flutter_test.dart';
import 'package:fynona/finance/investments.dart';
import 'package:fynona/screens/investments/investment_dialogs.dart';
import 'package:fynona/screens/investments/investments_screen.dart';
import 'package:fynona/screens/more_screen.dart';
import 'package:fynona/screens/overview_screen.dart';
import 'package:fynona/screens/profiles/profile_dialogs.dart';
import 'package:fynona/shell/router.dart';
import 'package:fynona_api/fynona_api.dart' show WireDecimal;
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
  double textScale = 1,
  List<Locale> locales = const [Locale('uk')],
}) => pumpApp(
  tester,
  initialLocation: at,
  size: size,
  textScale: textScale,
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
  await tester.pump();
}

/// Opens the dropdown [key] and picks [text] in its menu.
Future<void> choose(WidgetTester tester, Key key, String text) async {
  await tapKey(tester, key);
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

/// The texts under the holding of [commodity] on the broker account.
String holdingText(WidgetTester tester, String account, String commodity) =>
    tester
        .widgetList<Text>(
          find.descendant(
            of: find.byKey(holdingKey(account, commodity)),
            matching: find.byType(Text),
          ),
        )
        .map((t) => t.data)
        .join('\n');

/// Taps the submit of the topmost dialog (the instrument over the operation).
Future<void> submitTop(WidgetTester tester) async {
  await tester.tap(find.byKey(editorSubmitKey).last);
  await tester.pumpAndSettle();
}

/// The error text under the field [key].
String? errorOf(WidgetTester tester, Key key) => tester
    .widget<InputDecorator>(
      find.descendant(
        of: find.byKey(key),
        matching: find.byType(InputDecorator),
      ),
    )
    .decoration
    .errorText;

void main() {
  setUp(() => server = FakeInvestmentServer());

  group('helpers', () {
    test('exact sums, differences and weights', () {
      final d = WireDecimal.parse;
      expect(sumDecimals([d('1.5'), d('2.25'), d('-0.75')]).toString(), '3.00');
      expect(subtractDecimals(d('12345.67'), d('5000')).toString(), '7345.67');
      expect(weightsOf([d('750'), d('250.0'), d('-5')]), [750, 250, 0]);
      expect(weightsOf([d('0'), d('-1')]), [0, 0]);
    });
  });

  group('Інвестиції (CLI-12, DOM-4)', () {
    testWidgets('«Ще» opens the custody accounts of investment profiles', (
      tester,
    ) async {
      await pumpAt(tester, morePath);
      await tapKey(tester, moreEntryKey(investmentsPath));
      expect(find.byType(InvestmentsScreen), findsOneWidget);
      expect(find.byKey(custodyAccountKey(brokerId)), findsOneWidget);
      expect(find.byKey(custodyAccountKey(walletId)), findsOneWidget);
      expect(find.byKey(custodyAccountKey(cashId)), findsNothing);
    });

    testWidgets('a holding shows quantity, price, value, cost and P&L', (
      tester,
    ) async {
      await pumpAt(tester, investmentsPath);
      await tapKey(tester, custodyAccountKey(brokerId));
      expect(find.byType(CustodyAccountScreen), findsOneWidget);
      final acme = holdingText(tester, brokerId, 'ACME');
      expect(acme, contains('Acme Corp (ACME)'));
      expect(acme, contains('Кількість: 10 ACME'));
      expect(acme, contains('Ціна: 120.00 USD · вручну,'));
      expect(acme, contains('Вартість: 3800.00 UAH'));
      expect(acme, contains('Собівартість: 1000.00 USD'));
      expect(acme, contains('Нереалізований результат: 200.00 USD'));
      expect(find.byKey(unpricedKey('ACME')), findsNothing);
      expect(find.byKey(unpricedKey('BOND')), findsOneWidget);
      expect(holdingText(tester, brokerId, 'BOND'), contains('Без ціни'));
      expect(find.byKey(investmentsAddOperationKey), findsOneWidget);
      final holdings = server.to('GET', '/v1/holdings').last;
      expect(holdings.queryParameters.containsKey('profile'), isFalse);
    });

    testWidgets('lots, an oversold sale and the price history', (tester) async {
      await pumpAt(tester, custodyAccountPath(brokerId));
      await tapKey(tester, holdingKey(brokerId, 'ACME'));
      final lots = server.to('GET', '/v1/lots').last.queryParameters;
      expect(lots, {'account': brokerId, 'instrument': acmeId});
      expect(find.byKey(lotKey(buyId)), findsOneWidget);
      expect(
        find.textContaining('10 × 100.00 USD = 1000.00 USD'),
        findsOneWidget,
      );
      expect(find.byKey(saleKey(sellId)), findsOneWidget);
      expect(find.text('Продано більше, ніж було в лотах: 3'), findsOneWidget);
      expect(find.byKey(priceRowKey(acmeId, 0)), findsOneWidget);
      expect(find.byKey(priceRowKey(acmeId, 1)), findsOneWidget);
      expect(find.textContaining('120.00 USD · вручну'), findsWidgets);
    });

    testWidgets('a manual price for an instrument without a provider', (
      tester,
    ) async {
      await pumpAt(tester, custodyAccountPath(brokerId));
      await tapKey(tester, holdingKey(brokerId, 'ACME'));
      await tapKey(tester, addPriceKey(acmeId));
      await choose(tester, priceCurrencyKey, 'USD');
      await enter(tester, priceAmountKey, '125,50');
      await enter(tester, priceDateKey, '2026-11-30');
      await tapKey(tester, editorSubmitKey);
      final body = FakeAuthServer.bodyOf(
        server.to('POST', '/v1/prices').single,
      );
      expect(body, {
        'instrument_id': acmeId,
        'price': {'amount': '125.50', 'currency': 'USD'},
        'as_of': '2026-11-30',
      });
      expect(find.textContaining('125.50 USD'), findsWidgets);
    });

    testWidgets('a provider-priced instrument has no manual price', (
      tester,
    ) async {
      await pumpAt(tester, custodyAccountPath(walletId));
      await tapKey(tester, holdingKey(walletId, 'BTC'));
      expect(find.byKey(addPriceKey(btcId)), findsNothing);
      expect(
        find.text('Ціну цього інструмента надає джерело.'),
        findsOneWidget,
      );
    });

    testWidgets('a connected custody account has no manual entry (DOM-16)', (
      tester,
    ) async {
      await pumpAt(tester, custodyAccountPath(walletId));
      expect(find.byKey(investmentsConnectedKey), findsOneWidget);
      expect(find.byKey(investmentsAddOperationKey), findsNothing);
    });
  });

  group('manual investment operations (DOM-72)', () {
    testWidgets(
      'a buy with commission; a refused quantity shows on the field',
      (tester) async {
        await pumpAt(tester, custodyAccountPath(brokerId));
        await tapKey(tester, investmentsAddOperationKey);
        await choose(tester, investmentInstrumentKey, 'Acme Corp (ACME)');
        await enter(tester, investmentQuantityKey, '0');
        await choose(tester, investmentCurrencyKey, 'USD');
        await enter(tester, investmentAmountKey, '200.00');
        await enter(tester, investmentFeeKey, '1.50');
        await enter(tester, investmentDateKey, '2026-11-29');
        await tapKey(tester, editorSubmitKey);
        expect(
          errorOf(tester, investmentQuantityKey),
          'Кількість має бути більшою за нуль',
        );
        await enter(tester, investmentQuantityKey, '2');
        await tapKey(tester, editorSubmitKey);
        final posts = server.to('POST', '/v1/investment-operations');
        expect(posts, hasLength(2));
        expect(
          posts.first.headers['Idempotency-Key'],
          isNot(posts.last.headers['Idempotency-Key']),
        );
        expect(FakeAuthServer.bodyOf(posts.last), {
          'account_id': brokerId,
          'instrument_id': acmeId,
          'type': 'buy',
          'occurred_at': '2026-11-29T12:00:00.000Z',
          'quantity': '2',
          'amount': {'amount': '200.00', 'currency': 'USD'},
          'fee': '1.50',
        });
        expect(server.to('PATCH', '/v1/accounts/$brokerId'), isEmpty);
        expect(find.byKey(editorSubmitKey), findsNothing);
      },
    );

    testWidgets('a split has a signed quantity and no cash', (tester) async {
      await pumpAt(tester, custodyAccountPath(brokerId));
      await tapKey(tester, investmentsAddOperationKey);
      await choose(tester, investmentTypeKey, 'Спліт');
      expect(find.byKey(investmentAmountKey), findsNothing);
      await choose(tester, investmentInstrumentKey, 'Acme Corp (ACME)');
      await enter(tester, investmentQuantityKey, '-5');
      await tapKey(tester, editorSubmitKey);
      final body = FakeAuthServer.bodyOf(
        server.to('POST', '/v1/investment-operations').single,
      );
      expect(body['type'], 'split');
      expect(body['quantity'], '-5');
      expect(body.containsKey('amount'), isFalse);
    });

    testWidgets('a dividend with withholding has no quantity', (tester) async {
      await pumpAt(tester, custodyAccountPath(brokerId));
      await tapKey(tester, investmentsAddOperationKey);
      await choose(tester, investmentTypeKey, 'Дивіденди');
      expect(find.byKey(investmentQuantityKey), findsNothing);
      expect(find.text('Утриманий податок (необов\'язково)'), findsOneWidget);
      await choose(tester, investmentInstrumentKey, 'Acme Corp (ACME)');
      await enter(tester, investmentAmountKey, '10');
      await enter(tester, investmentFeeKey, '1.5');
      await tapKey(tester, editorSubmitKey);
      final body = FakeAuthServer.bodyOf(
        server.to('POST', '/v1/investment-operations').single,
      );
      expect(body['type'], 'dividend');
      expect(body.containsKey('quantity'), isFalse);
      expect(body['fee'], '1.5');
    });

    testWidgets('a new instrument joins the account set before the buy', (
      tester,
    ) async {
      await pumpAt(tester, custodyAccountPath(brokerId));
      await tapKey(tester, investmentsAddOperationKey);
      await tapKey(tester, instrumentCreateKey);
      await choose(tester, instrumentClassKey, 'ETF');
      await enter(tester, instrumentNameKey, 'World ETF');
      await choose(tester, instrumentIdentifierKey, 'Тікер і біржа');
      await enter(tester, instrumentTickerKey, 'VWCE');
      await enter(tester, instrumentExchangeKey, 'XETR');
      await submitTop(tester);
      expect(
        FakeAuthServer.bodyOf(server.to('POST', '/v1/instruments').single),
        {
          'class': 'etf',
          'name': 'World ETF',
          'scale': 0,
          'ticker': 'VWCE',
          'exchange': 'XETR',
        },
      );
      await enter(tester, investmentQuantityKey, '3');
      await enter(tester, investmentAmountKey, '300');
      await tapKey(tester, editorSubmitKey);
      final patch = server.to('PATCH', '/v1/accounts/$brokerId').single;
      expect(FakeAuthServer.bodyOf(patch)['commodities'], [
        'UAH',
        'USD',
        'ACME',
        'BOND',
        'I3X',
      ]);
      expect(patch.headers['If-Match'], '"1"');
      final body = FakeAuthServer.bodyOf(
        server.to('POST', '/v1/investment-operations').single,
      );
      expect(body['instrument_id'], 'ins-new-3');
    });

    testWidgets('a duplicate ISIN shows on the ISIN field', (tester) async {
      await pumpAt(tester, custodyAccountPath(brokerId));
      await tapKey(tester, investmentsAddOperationKey);
      await tapKey(tester, instrumentCreateKey);
      await enter(tester, instrumentNameKey, 'Copy');
      await enter(tester, instrumentIsinKey, 'US0000000000');
      await submitTop(tester);
      expect(errorOf(tester, instrumentIsinKey), 'Такий інструмент уже є');
    });
  });

  group('Огляд with holdings (DOM-63, CLI-51)', () {
    testWidgets('total with its holdings part, unpriced note and structure', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpAt(tester, overviewPath);
      expect(find.text('12345.67 UAH'), findsOneWidget);
      expect(find.text('З них інвестиції: 5000.00 UAH'), findsOneWidget);
      expect(
        find.text('Інструментів без ціни, не враховано: 1'),
        findsOneWidget,
      );
      expect(find.byKey(overviewStructureKey), findsOneWidget);
      expect(
        tester.getSemantics(find.byKey(structureRowKey(0))),
        matchesSemantics(label: 'Гроші: 7345.67 UAH, 60 відсотків'),
      );
      expect(
        tester.getSemantics(find.byKey(structureRowKey(1))),
        matchesSemantics(label: 'Акції: 3800.00 UAH, 31 відсотків'),
      );
      expect(
        tester.getSemantics(find.byKey(structureRowKey(2))),
        matchesSemantics(label: 'Криптовалюта: 1200.00 UAH, 10 відсотків'),
      );
      expect(find.byKey(structureRowKey(3)), findsNothing);
      final holdings = server.to('GET', '/v1/holdings').last.queryParameters;
      expect(holdings['currency'], 'UAH');
      semantics.dispose();
    });

    testWidgets('no instruments: no structure and no holdings call', (
      tester,
    ) async {
      server
        ..holdingsTotal = '0.00'
        ..unpriced = 0;
      await pumpAt(tester, overviewPath);
      expect(find.byKey(overviewStructureKey), findsNothing);
      expect(find.byKey(overviewHoldingsKey), findsNothing);
      expect(find.byKey(overviewUnpricedKey), findsNothing);
      expect(server.to('GET', '/v1/holdings'), isEmpty);
    });

    testWidgets('large text: the structure wraps without overflow', (
      tester,
    ) async {
      await pumpAt(
        tester,
        overviewPath,
        size: const Size(320, 640),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(find.byKey(structureRowKey(2)), 100);
      expect(tester.takeException(), isNull);
    });
  });

  group('wide windows and labels (CLI-13, CLI-42)', () {
    testWidgets('master-detail at 1280×800', (tester) async {
      await pumpAt(tester, investmentsPath, size: const Size(1280, 800));
      expect(find.byKey(investmentsMasterKey), findsOneWidget);
      expect(
        find.text('Оберіть рахунок, щоб побачити позиції'),
        findsOneWidget,
      );
      await tapKey(tester, custodyAccountKey(brokerId));
      expect(find.byType(CustodyAccountScreen), findsNothing);
      expect(find.byKey(investmentsDetailKey), findsOneWidget);
      expect(find.byKey(holdingKey(brokerId, 'ACME')), findsOneWidget);
      final list = tester.getRect(find.byKey(investmentsMasterKey));
      final detail = tester.getRect(find.byKey(investmentsDetailKey));
      expect(detail.left, greaterThanOrEqualTo(list.right));
    });

    for (final lang in ['uk', 'ru', 'en']) {
      testWidgets('$lang: the list, an account and its dialogs are labelled', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await pumpAt(
          tester,
          investmentsPath,
          size: const Size(1280, 800),
          locales: [Locale(lang)],
        );
        expect(unlabelledInteractiveNodes(tester), isEmpty);
        await tapKey(tester, custodyAccountKey(brokerId));
        await tapKey(tester, holdingKey(brokerId, 'ACME'));
        expect(unlabelledInteractiveNodes(tester), isEmpty);
        await tapKey(tester, investmentsAddOperationKey);
        expect(unlabelledInteractiveNodes(tester), isEmpty);
        await tapKey(tester, instrumentCreateKey);
        expect(unlabelledInteractiveNodes(tester), isEmpty);
        semantics.dispose();
      });
    }
  });
}
