// Tokens a wallet sync found (INT-6): the repository on a fake API (the
// lists by state, the decision with its key, typed refusals, the waiting
// count of a connection), «Знайдено» on the wallet account with track,
// ignore and the collapsed ignored list, the badge on the wallet
// connection, the languages, labels and window sizes.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;
import 'package:flutter_test/flutter_test.dart';
import 'package:fynona/api/api.dart';
import 'package:fynona/auth/auth.dart';
import 'package:fynona/finance/finance.dart';
import 'package:fynona/finance/wallet_discovery.dart';
import 'package:fynona/screens/connections/connections_screen.dart';
import 'package:fynona/screens/investments/discovered_assets.dart';
import 'package:fynona/screens/investments/investments_screen.dart';
import 'package:fynona/shell/router.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:material_ui/material_ui.dart';

import 'semantics_test.dart' show unlabelledInteractiveNodes;
import 'support/api_fakes.dart';
import 'support/auth_fakes.dart';
import 'support/connections_fakes.dart';
import 'support/harness.dart';
import 'support/investment_fakes.dart'
    show FakeInvestmentServer, investId, walletId;

late FakeInvestmentServer ledger;
late FakeConnectionsServer server;

/// The seeded `onchain_evm` connection; its wallet is [walletId].
final walletConnection = connectionId('active');

void useServer() {
  ledger = FakeInvestmentServer();
  server = FakeConnectionsServer(
    investment: true,
    ledger: ledger,
    statuses: const ['active'],
    statusConnector: 'onchain_evm',
  );
  server.discovered[walletConnection]!.single
    ..['state'] = 'assigned'
    ..['profile_id'] = investId
    ..['account_id'] = walletId;
}

Future<void> pumpAt(
  WidgetTester tester,
  String at, {
  Size size = const Size(390, 844),
  List<Locale> locales = const [Locale('uk')],
  double textScale = 1,
}) => pumpApp(
  tester,
  initialLocation: at,
  size: size,
  textScale: textScale,
  locales: locales,
  transport: fakeApiTransport(server.adapter),
  choices: MemoryProfileChoiceStore(investId),
);

Future<void> tapKey(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key).first);
  await tester.pumpAndSettle();
}

String textsUnder(WidgetTester tester, Key key) => tester
    .widgetList<Text>(
      find.descendant(of: find.byKey(key), matching: find.byType(Text)),
    )
    .map((t) => t.data ?? '')
    .join('\n');

ProviderContainer containerOf(FakeConnectionsServer server) {
  final container = ProviderContainer(
    overrides: [
      apiTransportProvider.overrideWithValue(fakeApiTransport(server.adapter)),
      authStateProvider.overrideWithBuild((ref, _) => AuthState.signedIn),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

Future<T> readFuture<T>(
  ProviderContainer container,
  ProviderListenable<Future<T>> provider,
) => container.listen(provider, (_, _) {}).read();

void main() {
  setUp(useServer);

  group('repository on a fake API', () {
    test('lists the found and the ignored tokens by state', () async {
      final link = ledger.discover('LINK', name: 'Chainlink');
      final dai = ledger.discover('DAI', state: 'ignored');
      final container = containerOf(server);
      final found = await readFuture(
        container,
        discoveredAssetsProvider(walletId).future,
      );
      expect(found.map((a) => a.id), [link]);
      expect(found.single.quantity.toString(), '12.5');
      expect(found.single.state, DiscoveredAssetState.discovered);
      final ignored = await readFuture(
        container,
        ignoredAssetsProvider(walletId).future,
      );
      expect(ignored.map((a) => a.id), [dai]);
      final reads = server.to(
        'GET',
        '/v1/accounts/$walletId/discovered-assets',
      );
      expect(reads.map((r) => r.queryParameters['state']), [
        'discovered',
        'ignored',
      ]);
    });

    test('a decision is a PUT of the state with an Idempotency-Key', () async {
      final link = ledger.discover('LINK');
      final updated = await setDiscoveredAssetState(
        fakeApiTransport(server.adapter),
        account: walletId,
        asset: link,
        state: DiscoveredAssetUpdateState.confirmed,
      );
      expect(updated.state, DiscoveredAssetState.confirmed);
      expect(updated.commodity, 'LINK');
      final put = server
          .to('PUT', '/v1/accounts/$walletId/discovered-assets/$link')
          .single;
      expect(FakeAuthServer.bodyOf(put), {'state': 'confirmed'});
      expect(put.headers['Idempotency-Key'], isNotNull);
    });

    test('a refusal is a typed problem', () async {
      final link = ledger.discover('LINK', state: 'confirmed');
      final transport = fakeApiTransport(server.adapter);
      await expectLater(
        setDiscoveredAssetState(
          transport,
          account: walletId,
          asset: link,
          state: DiscoveredAssetUpdateState.ignored,
        ),
        throwsA(
          isA<ApiProblemException>().having(
            (e) => e.code,
            'code',
            'request.unprocessable',
          ),
        ),
      );
      await expectLater(
        setDiscoveredAssetState(
          transport,
          account: walletId,
          asset: 'da-missing',
          state: DiscoveredAssetUpdateState.ignored,
        ),
        throwsA(
          isA<ApiProblemException>().having((e) => e.status, 'status', 404),
        ),
      );
    });

    test('a connection waits on the found tokens of its wallets', () async {
      ledger
        ..discover('LINK')
        ..discover('UNI')
        ..discover('DAI', state: 'ignored');
      final container = containerOf(server);
      expect(
        await readFuture(
          container,
          waitingAssetsProvider(walletConnection).future,
        ),
        2,
      );
    });

    test('a connection without a wallet account waits on nothing', () async {
      server.discovered[walletConnection]!.single
        ..['state'] = 'new'
        ..remove('account_id');
      ledger.discover('LINK');
      final container = containerOf(server);
      expect(
        await readFuture(
          container,
          waitingAssetsProvider(walletConnection).future,
        ),
        0,
      );
      expect(
        server.to('GET', '/v1/accounts/$walletId/discovered-assets'),
        isEmpty,
      );
    });
  });

  group('«Знайдено» on the wallet (INT-6)', () {
    testWidgets('shows symbol, chain and the balance as sent', (tester) async {
      final link = ledger.discover(
        'LINK',
        name: 'Chainlink',
        quantity: '12.500000000000000000',
      );
      await pumpAt(tester, custodyAccountPath(walletId));
      await tester.ensureVisible(find.byKey(discoveredAssetKey(link)));
      final text = textsUnder(tester, discoveredAssetKey(link));
      expect(text, contains('LINK · Chainlink'));
      expect(text, contains('Ethereum'));
      expect(text, contains('Баланс: 12.500000000000000000 LINK'));
      expect(textsUnder(tester, discoveredSectionKey), contains('Знайдено'));
      expect(find.byKey(trackAssetKey(link)), findsOneWidget);
      expect(find.byKey(ignoreAssetKey(link)), findsOneWidget);
      expect(find.byKey(ignoredAssetsKey), findsNothing);
    });

    testWidgets('without found tokens it says so', (tester) async {
      await pumpAt(tester, custodyAccountPath(walletId));
      expect(find.byKey(discoveredEmptyKey), findsOneWidget);
    });

    testWidgets('a manual or broker account has no «Знайдено»', (tester) async {
      await pumpAt(tester, custodyAccountPath('acc-broker'));
      expect(find.byKey(discoveredSectionKey), findsNothing);
    });

    testWidgets('«Відстежувати» tracks it: holdings and commodities reload', (
      tester,
    ) async {
      final link = ledger.discover('LINK');
      await pumpAt(tester, custodyAccountPath(walletId));
      expect(find.byKey(holdingKey(walletId, 'LINK')), findsNothing);
      final holdings = server.to('GET', '/v1/holdings').length;
      final accounts = server.to('GET', '/v1/accounts').length;
      await tapKey(tester, trackAssetKey(link));
      expect(
        FakeAuthServer.bodyOf(
          server
              .to('PUT', '/v1/accounts/$walletId/discovered-assets/$link')
              .single,
        ),
        {'state': 'confirmed'},
      );
      expect(server.to('GET', '/v1/holdings').length, greaterThan(holdings));
      expect(server.to('GET', '/v1/accounts').length, greaterThan(accounts));
      expect(find.byKey(holdingKey(walletId, 'LINK')), findsOneWidget);
      expect(find.byKey(discoveredAssetKey(link)), findsNothing);
      expect(find.byKey(discoveredEmptyKey), findsOneWidget);
    });

    testWidgets('«Ігнорувати» moves it to the collapsed list, «Повернути» '
        'brings it back', (tester) async {
      final link = ledger.discover('LINK');
      await pumpAt(tester, custodyAccountPath(walletId));
      await tapKey(tester, ignoreAssetKey(link));
      expect(
        FakeAuthServer.bodyOf(
          server
              .to('PUT', '/v1/accounts/$walletId/discovered-assets/$link')
              .last,
        ),
        {'state': 'ignored'},
      );
      expect(find.byKey(trackAssetKey(link)), findsNothing);
      expect(
        textsUnder(tester, ignoredAssetsKey),
        contains('Проігноровані: 1'),
      );
      expect(find.byKey(restoreAssetKey(link)), findsNothing);
      await tapKey(tester, ignoredAssetsKey);
      await tapKey(tester, restoreAssetKey(link));
      expect(
        FakeAuthServer.bodyOf(
          server
              .to('PUT', '/v1/accounts/$walletId/discovered-assets/$link')
              .last,
        ),
        {'state': 'discovered'},
      );
      expect(find.byKey(ignoredAssetsKey), findsNothing);
      expect(find.byKey(trackAssetKey(link)), findsOneWidget);
    });

    testWidgets('a refused decision shows the server text', (tester) async {
      final link = ledger.discover('LINK');
      ledger.refuseAsset = 'request.unprocessable';
      await pumpAt(tester, custodyAccountPath(walletId));
      await tapKey(tester, trackAssetKey(link));
      expect(
        textsUnder(tester, discoveredErrorKey),
        contains('Стан токена не змінено'),
      );
      expect(find.byKey(trackAssetKey(link)), findsOneWidget);
    });

    testWidgets('a token gone meanwhile shows an error', (tester) async {
      final link = ledger.discover('LINK');
      await pumpAt(tester, custodyAccountPath(walletId));
      ledger.discoveredAssets.clear();
      await tapKey(tester, trackAssetKey(link));
      expect(find.byKey(discoveredErrorKey), findsOneWidget);
    });
  });

  group('badge on the wallet connection', () {
    testWidgets('counts the found tokens waiting for a decision', (
      tester,
    ) async {
      ledger
        ..discover('LINK')
        ..discover('UNI')
        ..discover('DAI', state: 'ignored');
      final semantics = tester.ensureSemantics();
      await pumpAt(tester, connectionsPath);
      final badge = find.byKey(waitingBadgeKey(walletConnection));
      expect(badge, findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(connectionTileKey(walletConnection)),
          matching: badge,
        ),
        findsOneWidget,
      );
      expect(
        tester
            .getSemantics(find.byKey(connectionTileKey(walletConnection)))
            .label,
        contains('Знайдені токени чекають рішення: 2'),
      );
      semantics.dispose();
    });

    testWidgets('no badge while nothing waits', (tester) async {
      ledger.discover('DAI', state: 'ignored');
      await pumpAt(tester, connectionsPath);
      expect(find.byKey(waitingBadgeKey(walletConnection)), findsNothing);
    });

    testWidgets('a bank connection reads no tokens', (tester) async {
      server = FakeConnectionsServer(
        investment: true,
        ledger: ledger,
        statuses: const ['active'],
      );
      await pumpAt(tester, connectionsPath);
      expect(find.byKey(connectionTileKey(walletConnection)), findsOneWidget);
      expect(find.byKey(waitingBadgeKey(walletConnection)), findsNothing);
      expect(
        server.requests.where((r) => r.path.endsWith('/discovered-assets')),
        isEmpty,
      );
    });
  });

  group('languages, labels and sizes (CLI-13)', () {
    for (final (lang, title, track, ignore) in [
      ('uk', 'Знайдено', 'Відстежувати LINK', 'Ігнорувати LINK'),
      ('ru', 'Найдено', 'Отслеживать LINK', 'Игнорировать LINK'),
      ('en', 'Found', 'Track LINK', 'Ignore LINK'),
    ]) {
      testWidgets('$lang: titled and every action labelled', (tester) async {
        final link = ledger.discover('LINK');
        ledger.discover('DAI', state: 'ignored');
        final semantics = tester.ensureSemantics();
        await pumpAt(
          tester,
          custodyAccountPath(walletId),
          locales: [Locale(lang)],
        );
        expect(textsUnder(tester, discoveredSectionKey), contains(title));
        await tester.ensureVisible(find.byKey(trackAssetKey(link)));
        await tester.pumpAndSettle();
        expect(
          tester.getSemantics(find.byKey(trackAssetKey(link))).label,
          track,
        );
        expect(
          tester.getSemantics(find.byKey(ignoreAssetKey(link))).label,
          ignore,
        );
        await tapKey(tester, ignoredAssetsKey);
        expect(unlabelledInteractiveNodes(tester), isEmpty);
        semantics.dispose();
      });
    }

    testWidgets('a narrow window at a large text scale does not overflow', (
      tester,
    ) async {
      final link = ledger.discover(
        'LINK',
        name: 'Chainlink',
        quantity: '123456789.123456789012345678',
      );
      await pumpAt(
        tester,
        custodyAccountPath(walletId),
        size: const Size(320, 640),
        textScale: 2,
      );
      await tester.ensureVisible(find.byKey(trackAssetKey(link)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final track = tester.getRect(find.byKey(trackAssetKey(link)));
      expect(track.right, lessThanOrEqualTo(320));
    });

    testWidgets('«Знайдено» sits in the detail pane at 1280×800', (
      tester,
    ) async {
      ledger.discover('LINK');
      await pumpAt(tester, investmentsPath, size: const Size(1280, 800));
      await tapKey(tester, custodyAccountKey(walletId));
      expect(
        find.descendant(
          of: find.byKey(investmentsDetailKey),
          matching: find.byKey(discoveredSectionKey),
        ),
        findsOneWidget,
      );
    });
  });
}
