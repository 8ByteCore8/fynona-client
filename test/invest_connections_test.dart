// IBKR and wallet connections of an investment profile (INT-5, INT-6,
// INT-14, DOM-74): the catalog per profile template, the IBKR form with its
// instruction and typed errors, the wallet form with its network and local
// address check, re-authentication, and the reconciliation of book and
// reported quantities with estimated wallet costs.
import 'package:flutter_test/flutter_test.dart';
import 'package:fynona/finance/finance.dart';
import 'package:fynona/screens/connections/connection_dialogs.dart';
import 'package:fynona/screens/connections/connections_screen.dart';
import 'package:fynona/screens/investments/investments_screen.dart';
import 'package:fynona/shell/router.dart';
import 'package:material_ui/material_ui.dart';

import 'semantics_test.dart' show unlabelledInteractiveNodes;
import 'support/api_fakes.dart';
import 'support/auth_fakes.dart';
import 'support/connections_fakes.dart';
import 'support/harness.dart';
import 'support/investment_fakes.dart'
    show FakeInvestmentServer, investId, walletId, brokerId;

late FakeConnectionsServer server;
late FakeInvestmentServer ledger;

const flexToken = 'flex-token-fake-1';
const queryId = '123456';

/// BIP-173 test vectors, not anyone's wallet.
const btcAddress = 'bc1qw508d6qejxtdg4y5r3zarvary0c5xw7kv8f3t4';
const evmAddress = '0x5aAeb6053F3E94C9b9A09f33669435E7Ef1BeAed';

const investmentIds = [
  'ibkr_flex',
  'onchain_btc',
  'onchain_evm',
  'onchain_tron',
];

void useServer({
  bool investmentProfile = true,
  List<String> statuses = const [],
}) {
  ledger = FakeInvestmentServer();
  if (!investmentProfile) {
    ledger.profiles.removeWhere((p) => p['id'] == investId);
  }
  server = FakeConnectionsServer(
    investment: true,
    ledger: ledger,
    statuses: statuses,
    statusConnector: 'ibkr_flex',
  );
}

Future<void> pumpAt(
  WidgetTester tester,
  String at, {
  Size size = const Size(390, 844),
  List<Locale> locales = const [Locale('uk')],
  String? profile,
  bool realSleep = false,
}) => pumpApp(
  tester,
  initialLocation: at,
  size: size,
  locales: locales,
  transport: fakeApiTransport(server.adapter, realSleep: realSleep),
  choices: MemoryProfileChoiceStore(profile),
);

Future<void> tapKey(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key).first);
  await tester.pumpAndSettle();
}

Future<void> openConnect(WidgetTester tester, String id) async {
  await tapKey(tester, connectionsAddKey);
  await tapKey(tester, connectorTileKey(id));
}

Future<void> fillIbkr(WidgetTester tester, String token) async {
  await tester.enterText(find.byKey(connectTokenFieldKey), token);
  await tester.enterText(find.byKey(connectRequestIdFieldKey), queryId);
  await tapKey(tester, connectSubmitKey);
}

String dialogText(WidgetTester tester) => tester
    .widgetList<Text>(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.byType(Text),
      ),
    )
    .map((t) => t.data ?? '')
    .join('\n');

String textsUnder(WidgetTester tester, Key key) => tester
    .widgetList<Text>(
      find.descendant(of: find.byKey(key), matching: find.byType(Text)),
    )
    .map((t) => t.data ?? '')
    .join('\n');

void main() {
  setUp(useServer);

  group('catalog per profile template', () {
    testWidgets('an investment profile offers IBKR and the wallets', (
      tester,
    ) async {
      await pumpAt(tester, connectionsPath, profile: investId);
      await tapKey(tester, connectionsAddKey);
      for (final id in investmentIds) {
        expect(find.byKey(connectorTileKey(id)), findsOneWidget, reason: id);
      }
      expect(find.byKey(connectorTileKey('fake')), findsOneWidget);
    });

    testWidgets('another profile does not offer them', (tester) async {
      await pumpAt(tester, connectionsPath, profile: personalId);
      await tapKey(tester, connectionsAddKey);
      for (final id in investmentIds) {
        expect(find.byKey(connectorTileKey(id)), findsNothing, reason: id);
      }
      expect(find.byKey(connectorTileKey('fake')), findsOneWidget);
    });

    testWidgets('all profiles offer them only with an investment profile', (
      tester,
    ) async {
      useServer(investmentProfile: false);
      await pumpAt(tester, connectionsPath);
      await tapKey(tester, connectionsAddKey);
      for (final id in investmentIds) {
        expect(find.byKey(connectorTileKey(id)), findsNothing, reason: id);
      }
    });

    testWidgets('Інвестиції under another profile hints, not connects', (
      tester,
    ) async {
      await pumpAt(tester, investmentsPath, profile: personalId);
      expect(find.byKey(investmentsConnectKey), findsNothing);
      expect(
        textsUnder(tester, investmentsConnectHintKey),
        contains('оберіть інвестиційний профіль'),
      );
    });

    testWidgets('Інвестиції without an investment profile hints', (
      tester,
    ) async {
      useServer(investmentProfile: false);
      await pumpAt(tester, investmentsPath);
      expect(find.byKey(investmentsConnectKey), findsNothing);
      expect(find.byKey(investmentsConnectHintKey), findsOneWidget);
    });

    testWidgets('Інвестиції under the investment profile connects', (
      tester,
    ) async {
      await pumpAt(tester, investmentsPath, profile: investId);
      expect(find.byKey(investmentsConnectHintKey), findsNothing);
      await tapKey(tester, investmentsConnectKey);
      for (final id in investmentIds) {
        expect(find.byKey(connectorTileKey(id)), findsOneWidget, reason: id);
      }
    });

    testWidgets('Інвестиції connects only investment connectors', (
      tester,
    ) async {
      await pumpAt(tester, investmentsPath);
      await tapKey(tester, investmentsConnectKey);
      for (final id in investmentIds) {
        expect(find.byKey(connectorTileKey(id)), findsOneWidget, reason: id);
      }
      expect(find.byKey(connectorTileKey('fake')), findsNothing);
    });

    testWidgets('a broker account goes only to an investment profile', (
      tester,
    ) async {
      await pumpAt(tester, connectionsPath, profile: investId);
      await openConnect(tester, 'ibkr_flex');
      await fillIbkr(tester, flexToken);
      const id = 'conn-new-0';
      final field = assignFieldKey(discoveredBankId(id));
      await tapKey(tester, field);
      expect(find.text('Інвестиції'), findsWidgets);
      expect(find.text('ФОП'), findsNothing);
    });
  });

  group('IBKR form (INT-5)', () {
    testWidgets('instruction, obscured token, token and Query ID sent', (
      tester,
    ) async {
      await pumpAt(tester, connectionsPath, profile: investId);
      await openConnect(tester, 'ibkr_flex');
      final text = dialogText(tester);
      for (final part in [
        'Flex Web Service Configuration',
        'від 6 годин до 1 року',
        'Обмеження за IP залиште порожнім',
        'Open Positions',
        'Trades',
        'формат XML',
        'Last 365 Calendar Days',
        'Query ID',
      ]) {
        expect(text, contains(part));
      }
      expect(find.byKey(ibkrInstructionKey), findsOneWidget);
      final token = tester.widget<EditableText>(
        find.descendant(
          of: find.byKey(connectTokenFieldKey),
          matching: find.byType(EditableText),
        ),
      );
      expect(token.obscureText, isTrue);
      expect(token.enableSuggestions, isFalse);
      await fillIbkr(tester, ' $flexToken\n');
      expect(bodyOfLast(server.to('POST', '/v1/connections')), {
        'connector': 'ibkr_flex',
        'credentials': {'token': flexToken, 'request_id': queryId},
      });
    });

    for (final (token, expected) in [
      ('bad', 'IBKR не прийняв токен або Query ID'),
      ('ip', 'Найчастіше токен обмежено IP-адресою'),
      ('rate', 'Спробуйте знову через 10 хв.'),
    ]) {
      testWidgets('the error of token "$token" in words', (tester) async {
        await pumpAt(tester, connectionsPath, profile: investId);
        await openConnect(tester, 'ibkr_flex');
        await fillIbkr(tester, token);
        expect(find.byKey(connectSubmitKey), findsOneWidget);
        expect(dialogText(tester), contains(expected));
        expect(dialogText(tester), isNot(contains('Провайдер відхилив')));
        final field = tester.widget<EditableText>(
          find.descendant(
            of: find.byKey(connectTokenFieldKey),
            matching: find.byType(EditableText),
          ),
        );
        expect(field.controller.text, isEmpty);
      });
    }
  });

  testWidgets('a long Retry-After shows at once with real retry timing', (
    tester,
  ) async {
    await pumpAt(tester, connectionsPath, profile: investId, realSleep: true);
    await openConnect(tester, 'ibkr_flex');
    await tester.enterText(find.byKey(connectTokenFieldKey), 'rate');
    await tester.enterText(find.byKey(connectRequestIdFieldKey), queryId);
    await tester.tap(find.byKey(connectSubmitKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(dialogText(tester), contains('Спробуйте знову через 10 хв.'));
    expect(server.to('POST', '/v1/connections'), hasLength(1));
  });

  group('wallet form (INT-6)', () {
    testWidgets('an invalid address is refused locally, nothing is sent', (
      tester,
    ) async {
      await pumpAt(tester, connectionsPath, profile: investId);
      await openConnect(tester, 'onchain_btc');
      expect(find.byKey(connectNetworkKey), findsOneWidget);
      await tester.enterText(find.byKey(connectAddressFieldKey), evmAddress);
      await tapKey(tester, connectSubmitKey);
      expect(
        find.text(
          'Це не адреса мережі Bitcoin. '
          'Перевірте, що її скопійовано повністю.',
        ),
        findsOneWidget,
      );
      expect(server.to('POST', '/v1/connections'), isEmpty);
    });

    testWidgets('the network picks the connector and is sent', (tester) async {
      await pumpAt(tester, connectionsPath, profile: investId);
      await openConnect(tester, 'onchain_btc');
      await tapKey(tester, connectNetworkKey);
      await tester.tap(find.text('Ethereum').last);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(connectAddressFieldKey), evmAddress);
      await tapKey(tester, connectSubmitKey);
      expect(bodyOfLast(server.to('POST', '/v1/connections')), {
        'connector': 'onchain_evm',
        'credentials': {'address': evmAddress, 'network': 'ethereum'},
      });
    });

    testWidgets('lists show the address only masked', (tester) async {
      await pumpAt(tester, connectionsPath, profile: investId);
      await openConnect(tester, 'onchain_btc');
      await tester.enterText(find.byKey(connectAddressFieldKey), btcAddress);
      await tapKey(tester, connectSubmitKey);
      expect(bodyOfLast(server.to('POST', '/v1/connections')), {
        'connector': 'onchain_btc',
        'credentials': {'address': btcAddress, 'network': 'bitcoin'},
      });
      await tapKey(tester, assignSubmitKey);
      expect(
        find.textContaining(FakeConnectionsServer.maskedWallet),
        findsWidgets,
      );
      expect(find.textContaining(btcAddress), findsNothing);
    });
  });

  group('re-authentication (INT-14)', () {
    testWidgets('IBKR in needs_reauth gets new credentials by PUT', (
      tester,
    ) async {
      useServer(statuses: ['needs_reauth']);
      final id = connectionId('needs_reauth');
      await pumpAt(tester, connectionPath(id), profile: investId);
      await tapKey(tester, connectionReauthKey);
      expect(find.byKey(ibkrInstructionKey), findsOneWidget);
      await fillIbkr(tester, 'bad');
      expect(dialogText(tester), contains('IBKR не прийняв токен'));
      await fillIbkr(tester, flexToken);
      final puts = server.to('PUT', '/v1/connections/$id/credentials');
      expect(puts, hasLength(2));
      expect(bodyOfLast(puts), {
        'credentials': {'token': flexToken, 'request_id': queryId},
      });
      expect(server.to('POST', '/v1/connections'), isEmpty);
      expect(find.byKey(connectionReauthKey), findsNothing);
    });
  });

  group('reconciliation (INT-5, INT-6)', () {
    testWidgets('a zero difference matches', (tester) async {
      ledger.reports['$walletId/BTC'] = (
        '0.50000000',
        '2026-11-28T12:00:00Z',
        '0.00000000',
      );
      await pumpAt(tester, custodyAccountPath(walletId));
      final row = reconRowKey(walletId, 'BTC');
      await tester.scrollUntilVisible(find.byKey(row), 100);
      final text = textsUnder(tester, row);
      expect(text, contains('Облік: 0.50000000 · Джерело: 0.50000000'));
      expect(text, contains('Дані джерела на'));
      expect(text, contains('Збігається'));
      expect(find.byKey(reconMismatchKey(walletId, 'BTC')), findsNothing);
    });

    testWidgets('a non-zero difference is highlighted and explained', (
      tester,
    ) async {
      ledger.reports['$walletId/BTC'] = (
        '0.60000000',
        '2026-11-28T12:00:00Z',
        '0.10000000',
      );
      await pumpAt(tester, custodyAccountPath(walletId));
      final mismatch = reconMismatchKey(walletId, 'BTC');
      await tester.scrollUntilVisible(find.byKey(mismatch), 100);
      final text = textsUnder(tester, mismatch);
      expect(text, contains('Різниця: 0.10000000 BTC'));
      expect(text, contains('не збігається з даними джерела'));
    });

    testWidgets('nothing reported yet says so', (tester) async {
      await pumpAt(tester, custodyAccountPath(walletId));
      final row = reconRowKey(walletId, 'BTC');
      await tester.scrollUntilVisible(find.byKey(row), 100);
      expect(textsUnder(tester, row), contains('ще не повідомило'));
    });

    testWidgets('a manual account has no reconciliation', (tester) async {
      await pumpAt(tester, custodyAccountPath(brokerId));
      expect(find.byKey(holdingKey(brokerId, 'ACME')), findsOneWidget);
      expect(find.byKey(reconciliationKey), findsNothing);
    });

    testWidgets('a wallet lot is marked оціночна', (tester) async {
      await pumpAt(tester, custodyAccountPath(walletId));
      await tapKey(tester, holdingKey(walletId, 'BTC'));
      final lot = textsUnder(tester, lotKey('iop-wallet'));
      expect(lot, contains('оціночна'));
      expect(lot, contains('не ціна купівлі'));
    });

    testWidgets('ru: оценочная', (tester) async {
      await pumpAt(
        tester,
        custodyAccountPath(walletId),
        locales: const [Locale('ru')],
      );
      await tapKey(tester, holdingKey(walletId, 'BTC'));
      expect(textsUnder(tester, lotKey('iop-wallet')), contains('оценочная'));
    });
  });

  group('wide windows and labels (CLI-13)', () {
    testWidgets('the reconciliation sits in the detail pane at 1280×800', (
      tester,
    ) async {
      ledger.reports['$walletId/BTC'] = (
        '0.60000000',
        '2026-11-28T12:00:00Z',
        '0.10000000',
      );
      await pumpAt(tester, investmentsPath, size: const Size(1280, 800));
      await tapKey(tester, custodyAccountKey(walletId));
      expect(find.byType(CustodyAccountScreen), findsNothing);
      final detail = find.byKey(investmentsDetailKey);
      expect(
        find.descendant(of: detail, matching: find.byKey(reconciliationKey)),
        findsOneWidget,
      );
      final list = tester.getRect(find.byKey(investmentsMasterKey));
      expect(tester.getRect(detail).left, greaterThanOrEqualTo(list.right));
    });

    for (final lang in ['uk', 'ru', 'en']) {
      testWidgets('$lang: the forms and the reconciliation are labelled', (
        tester,
      ) async {
        ledger.reports['$walletId/BTC'] = (
          '0.60000000',
          '2026-11-28T12:00:00Z',
          '0.10000000',
        );
        final semantics = tester.ensureSemantics();
        await pumpAt(
          tester,
          investmentsPath,
          size: const Size(1280, 800),
          locales: [Locale(lang)],
        );
        await tapKey(tester, custodyAccountKey(walletId));
        await tapKey(tester, holdingKey(walletId, 'BTC'));
        expect(unlabelledInteractiveNodes(tester), isEmpty);
        await tapKey(tester, investmentsConnectKey);
        await tapKey(tester, connectorTileKey('ibkr_flex'));
        expect(unlabelledInteractiveNodes(tester), isEmpty);
        await tester.tap(find.byType(TextButton).first);
        await tester.pumpAndSettle();
        await tapKey(tester, investmentsConnectKey);
        await tapKey(tester, connectorTileKey('onchain_tron'));
        expect(find.byKey(connectNetworkKey), findsOneWidget);
        expect(unlabelledInteractiveNodes(tester), isEmpty);
        semantics.dispose();
      });
    }
  });
}

Map<String, Object?> bodyOfLast(List<dynamic> requests) =>
    FakeAuthServer.bodyOf(requests.last);
