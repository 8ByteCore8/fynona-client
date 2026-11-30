// Business details (CLI-1, CLI-20…CLI-24, DOM-50…DOM-55, INT-2): acquiring
// payments with fee and settlement, the settlement's payments with its
// suggestions, Checkbox receipts and unmatched card receipts in Звірка,
// «Каса» in its profile, and the connect forms of monobank QR, Privat24
// Business and Checkbox.
import 'package:dio/dio.dart' show RequestOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:fynona/finance/links.dart';
import 'package:fynona/screens/connections/connection_dialogs.dart';
import 'package:fynona/screens/connections/connections_screen.dart';
import 'package:fynona/screens/links/link_widgets.dart';
import 'package:fynona/screens/links/reconciliation_screen.dart';
import 'package:fynona/screens/operations/operation_detail.dart';
import 'package:fynona/screens/operations/receipt_widgets.dart';
import 'package:fynona/screens/profiles/profiles_screen.dart';
import 'package:fynona/shell/router.dart';
import 'package:material_ui/material_ui.dart';

import 'semantics_test.dart' show unlabelledInteractiveNodes;
import 'support/api_fakes.dart';
import 'support/auth_fakes.dart';
import 'support/connections_fakes.dart';
import 'support/harness.dart';

Future<void> pumpAt(
  WidgetTester tester,
  ScriptedAdapter adapter,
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
  transport: fakeApiTransport(adapter),
);

Future<void> tapKey(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key).first);
  await tester.pumpAndSettle();
}

/// The text of the tile [key] contains [text].
void expectIn(Key key, String text) => expect(
  find.descendant(of: find.byKey(key), matching: find.textContaining(text)),
  findsOneWidget,
);

Map<String, Object?> bodyOf(RequestOptions r) => FakeAuthServer.bodyOf(r);

EditableText editable(WidgetTester tester, Key field) => tester.widget(
  find.descendant(of: find.byKey(field), matching: find.byType(EditableText)),
);

void main() {
  group('acquiring and receipts (DOM-50…DOM-55)', () {
    late FakeLedgerServer server;
    setUp(() => server = FakeLedgerServer(count: 3, business: true));

    testWidgets('a payment shows gross, fee, net, RRN; its settlement opens', (
      tester,
    ) async {
      await pumpAt(tester, server.adapter, operationPath(acqPaymentId));
      expectIn(acquiringGrossKey, '1000.00 UAH');
      expectIn(acquiringFeeKey, '13.00 UAH');
      expectIn(acquiringNetKey, '987.00 UAH');
      expectIn(acquiringRrnKey, '123456789012');
      expectIn(acquiringQrKey, 'QR01');
      expectIn(acquiringSettlementKey, '1480.50 UAH');
      expectIn(acquiringSettlementKey, 'Universal Bank');

      await tapKey(tester, acquiringSettlementKey);
      expect(
        tester.widget<Text>(find.byKey(operationAmountKey)).data,
        '1480.50 UAH',
      );
      expect(find.byKey(acquiringKey), findsNothing);
    });

    testWidgets('an unsettled payment says so and opens nothing', (
      tester,
    ) async {
      await pumpAt(tester, server.adapter, operationPath(acqUnsettledId));
      expectIn(acquiringSettlementKey, 'Ще не виплачено');
      final tile = tester.widget<ListTile>(find.byKey(acquiringSettlementKey));
      expect(tile.onTap, isNull);
    });

    testWidgets('a settlement lists its payments (many → one); each opens', (
      tester,
    ) async {
      await pumpAt(tester, server.adapter, operationPath(settlementId));
      expectIn(linkTileKey(settlementLinkId), 'Виплата еквайрингу');
      expect(find.byKey(linkLegKey(acqPaymentId)), findsOneWidget);
      expect(find.byKey(linkLegKey(acqSecondId)), findsOneWidget);
      expect(find.byKey(linkLegKey(settlementId)), findsNothing);
      expectIn(linkLegKey(acqSecondId), '493.50 UAH');

      await tapKey(tester, linkLegKey(acqSecondId));
      expectIn(acquiringGrossKey, '500.00 UAH');
      expectIn(acquiringFeeKey, '6.50 UAH');
    });

    testWidgets('a suggested settlement is confirmed with its own key', (
      tester,
    ) async {
      await pumpAt(
        tester,
        server.adapter,
        operationPath(suggestedSettlementId),
      );
      expect(find.byKey(linkLegKey(acqUnsettledId)), findsOneWidget);
      await tapKey(tester, linkMenuKey(acqSuggestionId));
      await tester.tap(find.byKey(linkActionKey(LinkAction.confirm)));
      await tester.pumpAndSettle();
      final confirm = server
          .to('POST', '/v1/links/$acqSuggestionId/confirm')
          .single;
      expect(confirm.headers['Idempotency-Key'], isNotNull);
      expectIn(linkTileKey(acqSuggestionId), 'Підтверджено');
    });

    testWidgets('a suggested settlement is rejected from the payment', (
      tester,
    ) async {
      await pumpAt(tester, server.adapter, operationPath(acqUnsettledId));
      await tapKey(tester, linkMenuKey(acqSuggestionId));
      await tester.tap(find.byKey(linkActionKey(LinkAction.reject)));
      await tester.pumpAndSettle();
      expect(
        server.to('POST', '/v1/links/$acqSuggestionId/reject'),
        hasLength(1),
      );
      expectIn(linkTileKey(acqSuggestionId), 'Відхилено');
    });

    testWidgets(
      'an attached receipt: total, payment breakdown, fiscal number',
      (tester) async {
        await pumpAt(tester, server.adapter, operationPath(acqPaymentId));
        expectIn(receiptTotalKey, '1000.00 UAH · Продаж');
        expectIn(receiptFiscalCodeKey, 'FN-rcpt-1');
        expectIn(receiptPaymentsKey, 'Готівка · 400.00 UAH');
        expectIn(
          receiptPaymentsKey,
          'Картка · 600.00 UAH · 4444****1111 · RRN 123456789012',
        );
      },
    );

    testWidgets('an operation without acquiring or receipt shows neither', (
      tester,
    ) async {
      await pumpAt(tester, server.adapter, operationPath(operationId(1)));
      expect(find.byKey(operationAmountKey), findsOneWidget);
      expect(find.byKey(acquiringKey), findsNothing);
      expect(find.byKey(receiptKey), findsNothing);
    });

    testWidgets('Звірка lists unmatched card receipts', (tester) async {
      await pumpAt(tester, server.adapter, reconciliationPath);
      await tapKey(tester, reconciliationScopeKey);
      await tapKey(tester, reconciliationScopeChoiceKey(receiptsChoice));
      expect(server.to('GET', '/v1/reconciliation/receipts'), hasLength(1));
      final row = receiptRowKey('rcpt-2');
      expectIn(row, 'Продаж · 350.00 UAH');
      expectIn(row, 'FN-rcpt-2');
      expectIn(row, '5555****2222');
      expect(find.textContaining('Чеки без платежу'), findsWidgets);

      await tapKey(tester, reconciliationScopeKey);
      await tapKey(tester, reconciliationScopeChoiceKey('acquiring'));
      expect(find.byKey(row), findsNothing);
      expect(
        server.to('GET', '/v1/reconciliation').last.queryParameters['scope'],
        'acquiring',
      );
    });

    testWidgets('Звірка: no unmatched receipts', (tester) async {
      server = FakeLedgerServer(count: 3);
      await pumpAt(tester, server.adapter, reconciliationPath);
      await tapKey(tester, reconciliationScopeKey);
      await tapKey(tester, reconciliationScopeChoiceKey(receiptsChoice));
      expect(
        find.text('Усі чеки з карткою знайшли свої платежі.'),
        findsOneWidget,
      );
    });

    for (final size in const [Size(1280, 800), Size(320, 568)]) {
      testWidgets('no overflow at ${size.width.toInt()}, text 2.0', (
        tester,
      ) async {
        await pumpAt(
          tester,
          server.adapter,
          operationPath(acqPaymentId),
          size: size,
          textScale: 2,
        );
        expect(find.byKey(acquiringKey), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await pumpAt(
          tester,
          server.adapter,
          reconciliationPath,
          size: size,
          textScale: 2,
        );
        await tapKey(tester, reconciliationScopeKey);
        await tapKey(tester, reconciliationScopeChoiceKey(receiptsChoice));
        expect(find.byKey(receiptRowKey('rcpt-2')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    for (final lang in ['uk', 'ru', 'en']) {
      testWidgets('$lang: payment, settlement and receipts are labelled', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        for (final at in [
          operationPath(acqPaymentId),
          operationPath(settlementId),
        ]) {
          await pumpAt(tester, server.adapter, at, locales: [Locale(lang)]);
          expect(
            find.byKey(acquiringKey).evaluate().isNotEmpty ||
                find.byKey(linkLegKey(acqPaymentId)).evaluate().isNotEmpty,
            isTrue,
          );
          expect(unlabelledInteractiveNodes(tester), isEmpty);
          await tester.pumpWidget(const SizedBox());
        }
        await pumpAt(
          tester,
          server.adapter,
          reconciliationPath,
          locales: [Locale(lang)],
        );
        await tapKey(tester, reconciliationScopeKey);
        await tapKey(tester, reconciliationScopeChoiceKey(receiptsChoice));
        expect(unlabelledInteractiveNodes(tester), isEmpty);
        semantics.dispose();
      });
    }
  });

  group('business connectors (INT-2, DOM-21)', () {
    late FakeConnectionsServer server;
    setUp(() => server = FakeConnectionsServer());

    Future<void> openConnect(WidgetTester tester, String id) async {
      await pumpAt(tester, server.adapter, connectionsPath);
      await tapKey(tester, connectionsAddKey);
      await tapKey(tester, connectorTileKey(id));
    }

    testWidgets('Checkbox: licence key and PIN, obscured, test mode, cleared', (
      tester,
    ) async {
      await openConnect(tester, 'checkbox');
      expect(find.textContaining('ключ ліцензії каси'), findsOneWidget);
      expect(find.byKey(connectTokenFieldKey), findsNothing);
      expect(editable(tester, connectLicenseKeyFieldKey).obscureText, isTrue);
      expect(editable(tester, connectPinCodeFieldKey).obscureText, isTrue);
      await tester.enterText(find.byKey(connectLicenseKeyFieldKey), ' LIC-1 ');
      await tester.enterText(find.byKey(connectPinCodeFieldKey), '1234');
      await tapKey(tester, connectTestModeKey);
      await tapKey(tester, connectSubmitKey);
      expect(bodyOf(server.to('POST', '/v1/connections').single), {
        'connector': 'checkbox',
        'credentials': {
          'license_key': 'LIC-1',
          'pin_code': '1234',
          'test_mode': true,
        },
      });
      for (final e in tester.widgetList<EditableText>(
        find.byType(EditableText),
      )) {
        expect(e.controller.text, isNot(contains('LIC-1')));
        expect(e.controller.text, isNot(contains('1234')));
      }
      expect(find.byKey(assignSubmitKey), findsOneWidget);
    });

    testWidgets('Checkbox: login and password instead, no test mode', (
      tester,
    ) async {
      await openConnect(tester, 'checkbox');
      await tapKey(tester, connectByLoginKey);
      expect(find.byKey(connectLicenseKeyFieldKey), findsNothing);
      expect(editable(tester, connectPasswordFieldKey).obscureText, isTrue);
      await tester.enterText(find.byKey(connectLoginFieldKey), 'cashier');
      await tester.enterText(find.byKey(connectPasswordFieldKey), 'pw-1');
      await tapKey(tester, connectSubmitKey);
      expect(bodyOf(server.to('POST', '/v1/connections').single), {
        'connector': 'checkbox',
        'credentials': {'login': 'cashier', 'password': 'pw-1'},
      });
    });

    testWidgets('Checkbox: empty licence fields are not sent', (tester) async {
      await openConnect(tester, 'checkbox');
      await tapKey(tester, connectSubmitKey);
      expect(find.text('Заповніть поле'), findsNWidgets(2));
      expect(server.to('POST', '/v1/connections'), isEmpty);
    });

    testWidgets('«Каса» joins the ФОП profile with its balance', (
      tester,
    ) async {
      await openConnect(tester, 'checkbox');
      await tester.enterText(find.byKey(connectLicenseKeyFieldKey), 'LIC-1');
      await tester.enterText(find.byKey(connectPinCodeFieldKey), '1234');
      await tapKey(tester, connectSubmitKey);
      const id = 'conn-new-0';
      await tester.tap(find.byKey(assignFieldKey(discoveredBankId(id))));
      await tester.pumpAndSettle();
      await tester.tap(find.text('ФОП').last);
      await tester.pumpAndSettle();
      await tapKey(tester, assignSubmitKey);
      final money = 'money-${discoveredBankId(id)}';

      await tester.pumpWidget(const SizedBox());
      await pumpAt(tester, server.adapter, profilePath(fopId));
      await tester.scrollUntilVisible(
        find.byKey(accountTileKey(money)),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expectIn(accountTileKey(money), 'Каса');
      expect(
        tester.widget<Text>(find.byKey(balanceKey(money))).data,
        '-7260.00 UAH',
      );
    });

    testWidgets('monobank QR: token how-to; the merchant goes to ФОП only', (
      tester,
    ) async {
      await openConnect(tester, 'monobank_qr');
      expect(find.textContaining('web.monobank.ua'), findsOneWidget);
      await tester.enterText(find.byKey(connectTokenFieldKey), 'qr-token');
      await tapKey(tester, connectSubmitKey);
      expect(bodyOf(server.to('POST', '/v1/connections').single), {
        'connector': 'monobank_qr',
        'credentials': {'token': 'qr-token'},
      });
      const id = 'conn-new-0';
      await tester.tap(find.byKey(assignFieldKey(discoveredBankId(id))));
      await tester.pumpAndSettle();
      expect(find.text('Особистий'), findsNothing);
      await tester.tap(find.text('ФОП').last);
      await tester.pumpAndSettle();
      await tapKey(tester, assignSubmitKey);
      expect(bodyOf(server.to('PUT', '/v1/connections/$id/accounts').single), {
        'accounts': [
          {
            'account_id': discoveredBankId(id),
            'action': 'assign',
            'profile_id': fopId,
          },
        ],
      });
    });

    testWidgets('Privat24 Business: how to make a read-only token', (
      tester,
    ) async {
      await openConnect(tester, 'privat24_business');
      expect(find.textContaining('Інтеграція (Автоклієнт)'), findsOneWidget);
      expect(
        find.textContaining('Отримання балансів і транзакцій за рахунками'),
        findsOneWidget,
      );
      expect(editable(tester, connectTokenFieldKey).obscureText, isTrue);
    });

    for (final lang in ['uk', 'ru', 'en']) {
      testWidgets('$lang: the Checkbox form is labelled', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpApp(
          tester,
          initialLocation: connectionsPath,
          locales: [Locale(lang)],
          transport: fakeApiTransport(server.adapter),
        );
        await tapKey(tester, connectionsAddKey);
        await tapKey(tester, connectorTileKey('checkbox'));
        expect(find.byKey(connectTestModeKey), findsOneWidget);
        expect(unlabelledInteractiveNodes(tester), isEmpty);
        semantics.dispose();
      });
    }
  });
}
