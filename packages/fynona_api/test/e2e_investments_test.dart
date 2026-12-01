@Tags(['e2e'])
library;

import 'dart:io' as io;

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

/// End to end against a running sandbox server (card client-investments,
/// pre-publish verification): a manual broker account of an investment
/// profile, an instrument of the user added to its set, a buy with its
/// commission, the FIFO lot it opens, a manual price and the capital that
/// now counts the holding. Before the price the holding is unpriced and left
/// out of the total.
///
/// ```sh
/// FYNONA_API_URL=http://127.0.0.1:8080 FYNONA_SERVER_LOG=/path/to/server.log \
/// dart test test/e2e_investments_test.dart
/// ```
void main() {
  final env = io.Platform.environment;
  final baseUrl = env['FYNONA_API_URL'] ?? '';
  final logPath = env['FYNONA_SERVER_LOG'] ?? '';
  final skip = baseUrl.isEmpty
      ? 'FYNONA_API_URL is not set; start the sandbox server and set it to run this test'
      : logPath.isEmpty
      ? 'FYNONA_SERVER_LOG is not set; point it at the sandbox server log'
      : false;

  Future<String> verificationToken(String email) async {
    final link = RegExp(r'verify-email\?token=([A-Za-z0-9_.~%-]+)');
    for (var attempt = 0; attempt < 50; attempt++) {
      for (final line in io.File(logPath).readAsLinesSync().reversed) {
        final match = link.firstMatch(line);
        if (match != null && line.contains(email)) {
          return Uri.decodeComponent(match[1]!);
        }
      }
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    throw StateError('no verification link for the new account in the log');
  }

  String money(Money m) => '${m.amount} ${m.currency}';
  String day(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  test(
    'manual custody account → buy → lots → price → capital with holdings',
    () async {
      final transport = ApiTransport(
        baseUrl: baseUrl,
        clientVersion: '0.1.0',
        platform: 'linux',
      );
      addTearDown(transport.close);
      final session = AuthSession(
        transport,
        mode: TokenMode.body,
        store: MemoryRefreshTokenStore(),
        device: 'e2e',
      );
      final stamp = DateTime.now().microsecondsSinceEpoch;
      final email = 'e2e-m5-inv-$stamp@example.com';
      const password = 'e2e-password-1';
      await transport.call(
        (api) => api.auth.registerAccount(
          body: RegisterRequest(
            email: Email(email),
            password: const NewPassword(password),
          ),
        ),
      );
      final token = await verificationToken(email);
      await transport.call(
        (api) => api.auth.verifyEmail(body: LinkTokenRequest(token: token)),
      );
      expect(
        await session.login(email: email, password: password),
        isA<SignedIn>(),
      );

      final profile = await transport.call(
        (api) => api.profiles.createProfile(
          idempotencyKey: UuidV7().next(),
          body: const FinanceProfileCreate(
            template: ProfileTemplate.investment,
            name: 'Інвестиції',
          ),
        ),
      );
      final broker = await transport.call(
        (api) => api.accounts.createAccount(
          idempotencyKey: UuidV7().next(),
          body: AccountCreate(
            profileId: profile.id,
            kind: AccountKind.brokerCash,
            currency: 'USD',
            name: 'Брокер',
            openingBalance: WireDecimal.parse('2000.00'),
          ),
        ),
      );

      final ticker = 'E${stamp % 100000000}';
      final instrument = await transport.call(
        (api) => api.investments.createInstrument(
          idempotencyKey: UuidV7().next(),
          body: InstrumentCreate(
            class2: InstrumentClass.stock,
            name: 'E2E Corp',
            scale: 0,
            ticker: ticker,
            exchange: 'XTST',
          ),
        ),
      );
      expect(instrument.reference, isFalse);

      // The instrument joins the account's set, as the app does on a buy.
      final read = await transport.getMoneyAccount(broker.id);
      await transport.updateMoneyAccount(
        broker.id,
        AccountUpdate(
          commodities: [...read.value.commodities, instrument.commodity],
        ),
        etag: read.etag,
      );

      final buy = await transport.call(
        (api) => api.investments.createInvestmentOperation(
          idempotencyKey: UuidV7().next(),
          body: InvestmentOperationCreate(
            accountId: broker.id,
            instrumentId: instrument.id,
            type: InvestmentOperationType.buy,
            occurredAt: DateTime.now().toUtc().subtract(
              const Duration(days: 2),
            ),
            quantity: WireDecimal.parse('10'),
            amount: Money(
              amount: WireDecimal.parse('1000.00'),
              currency: 'USD',
            ),
            fee: WireDecimal.parse('1.00'),
          ),
        ),
      );
      expect(buy.type, InvestmentOperationType.buy);

      final lots = await transport.call(
        (api) => api.investments.listLots(
          account: broker.id,
          instrument: instrument.id,
        ),
      );
      expect(lots.lots, hasLength(1));
      expect(lots.lots.single.quantity.toString(), '10');
      expect(money(lots.lots.single.cost), '1001.00 USD');
      expect(lots.sales, isEmpty);

      Future<Holding> holding() async {
        final list = await transport.call(
          (api) => api.investments.listHoldings(profile: profile.id),
        );
        return list.items.singleWhere((h) => h.instrumentId == instrument.id);
      }

      Future<Capital> capital() =>
          transport.call((api) => api.analytics.getCapital(scope: profile.id));

      final unpriced = await holding();
      expect(unpriced.price, isNull);
      final before = await capital();
      expect(before.unpriced, 1);
      expect(before.holdingsTotal.amount.unscaledValue, BigInt.zero);

      final asOf = day(DateTime.now().subtract(const Duration(days: 1)));
      final price = await transport.call(
        (api) => api.investments.createPrice(
          idempotencyKey: UuidV7().next(),
          body: PriceCreate(
            instrumentId: instrument.id,
            price: Money(amount: WireDecimal.parse('120.00'), currency: 'USD'),
            asOf: asOf,
          ),
        ),
      );
      expect(price.source, 'manual');
      final history = await transport.call(
        (api) => api.investments.listPrices(instrument: instrument.id),
      );
      expect(history.items.map((p) => money(p.price)), ['120.00 USD']);

      final priced = await holding();
      expect(money(priced.price!), '120.00 USD');
      expect(priced.priceSource, 'manual');
      expect(priced.priceAsOf, asOf);
      expect(money(priced.value!), '1200.00 USD');
      expect(priced.costBasis.map(money), ['1001.00 USD']);

      final after = await capital();
      print(
        'capital: ${money(after.total)}; holdings: '
        '${money(after.holdingsTotal)}; unpriced: ${after.unpriced}',
      );
      expect(after.unpriced, 0);
      expect(after.holdingsTotal.currency, after.total.currency);
      expect(after.holdingsTotal.amount.isNegative, isFalse);
      expect(after.holdingsTotal.amount.unscaledValue, isNot(BigInt.zero));
      expect(after.total.amount.compareTo(before.total.amount), greaterThan(0));
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
