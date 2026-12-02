@Tags(['e2e'])
library;

import 'dart:io' as io;

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

/// End to end against a running sandbox server (card client-portfolio,
/// pre-publish verification): an investment profile holding a priced stock
/// and a priced bond, the server's unrealized P&L and capital parts, targets
/// refused at 99.99 % and saved at 100 %, the current allocation against
/// them, the calculator refused on Free (`402`), then, on the plan the
/// operator hook grants, a rebalance, a deposit and a withdrawal that only
/// suggest trades and ignore taxes.
///
/// ```sh
/// FYNONA_API_URL=http://127.0.0.1:8080 FYNONA_SERVER_LOG=/path/to/server.log \
/// FYNONA_E2E_PLAN_HOOK=/path/to/grant-plan dart test test/e2e_portfolio_test.dart
/// ```
void main() {
  final env = io.Platform.environment;
  final baseUrl = env['FYNONA_API_URL'] ?? '';
  final logPath = env['FYNONA_SERVER_LOG'] ?? '';
  final planHook = env['FYNONA_E2E_PLAN_HOOK'] ?? '';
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

  /// The exact sum of decimals that share one scale, as the wire string.
  String sumOf(Iterable<WireDecimal> values) {
    final list = values.toList();
    final scale = list.first.scale;
    expect(list.every((v) => v.scale == scale), isTrue);
    final sum = list.fold(BigInt.zero, (s, v) => s + v.unscaledValue);
    final digits = sum.toString().padLeft(scale + 1, '0');
    final point = digits.length - scale;
    return scale == 0
        ? digits
        : '${digits.substring(0, point)}.${digits.substring(point)}';
  }

  test(
    'targets → current allocation → 402 on Free → calculations per mode',
    () async {
      if (planHook.isEmpty) {
        fail(
          'FYNONA_E2E_PLAN_HOOK is not set: the calculator needs a plan with '
          'investments.rebalance granted by the operator hook',
        );
      }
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
      final email = 'e2e-m5-pf-$stamp@example.com';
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
            openingBalance: WireDecimal.parse('5000.00'),
          ),
        ),
      );

      Future<Instrument> instrument(InstrumentClass cls, String suffix) =>
          transport.call(
            (api) => api.investments.createInstrument(
              idempotencyKey: UuidV7().next(),
              body: InstrumentCreate(
                class2: cls,
                name: 'E2E $suffix',
                scale: 0,
                ticker: '$suffix${stamp % 10000000}',
                exchange: 'XTST',
              ),
            ),
          );
      final stock = await instrument(InstrumentClass.stock, 'S');
      final bond = await instrument(InstrumentClass.bond, 'B');

      final read = await transport.getMoneyAccount(broker.id);
      await transport.updateMoneyAccount(
        broker.id,
        AccountUpdate(
          commodities: [
            ...read.value.commodities,
            stock.commodity,
            bond.commodity,
          ],
        ),
        etag: read.etag,
      );

      final asOf = day(DateTime.now().subtract(const Duration(days: 1)));
      for (final (held, quantity, cost, price) in [
        (stock, '10', '1000.00', '120.00'),
        (bond, '20', '2000.00', '100.00'),
      ]) {
        await transport.call(
          (api) => api.investments.createInvestmentOperation(
            idempotencyKey: UuidV7().next(),
            body: InvestmentOperationCreate(
              accountId: broker.id,
              instrumentId: held.id,
              type: InvestmentOperationType.buy,
              occurredAt: DateTime.now().toUtc().subtract(
                const Duration(days: 2),
              ),
              quantity: WireDecimal.parse(quantity),
              amount: Money(amount: WireDecimal.parse(cost), currency: 'USD'),
            ),
          ),
        );
        await transport.call(
          (api) => api.investments.createPrice(
            idempotencyKey: UuidV7().next(),
            body: PriceCreate(
              instrumentId: held.id,
              price: Money(amount: WireDecimal.parse(price), currency: 'USD'),
              asOf: asOf,
            ),
          ),
        );
      }

      // The server's unrealized P&L and capital parts (card criterion 4a).
      final holdings = await transport.call(
        (api) => api.investments.listHoldings(profile: profile.id),
      );
      final stockHolding = holdings.items.singleWhere(
        (h) => h.instrumentId == stock.id,
      );
      expect(money(stockHolding.unrealizedPnl!), '200.00 USD');
      expect(stockHolding.displayUnrealizedPnl, isNotNull);
      final capital = await transport.call(
        (api) => api.analytics.getCapital(scope: profile.id),
      );
      expect(
        sumOf([capital.moneyTotal.amount, capital.holdingsTotal.amount]),
        capital.total.amount.toString(),
      );
      expect(capital.classes.map((c) => c.class2), [
        InstrumentClass.bond,
        InstrumentClass.stock,
      ]);
      expect(
        sumOf(capital.classes.map((c) => c.total.amount)),
        capital.holdingsTotal.amount.toString(),
      );

      final empty = await transport.call(
        (api) => api.investments.getPortfolioTargets(id: profile.id),
      );
      expect(empty.basis, isNull);
      expect(empty.targets, isEmpty);
      expect(empty.allocation.every((a) => !a.targeted), isTrue);

      PortfolioTargetsUpdate byClass(List<(InstrumentClass, String)> list) =>
          PortfolioTargetsUpdate(
            targets: [
              for (final (cls, weight) in list)
                PortfolioTargetInput(
                  class2: cls,
                  weight: WireDecimal.parse(weight),
                ),
            ],
          );

      await expectLater(
        transport.call(
          (api) => api.investments.setPortfolioTargets(
            id: profile.id,
            idempotencyKey: UuidV7().next(),
            body: byClass([
              (InstrumentClass.stock, '33.33'),
              (InstrumentClass.bond, '33.33'),
              (InstrumentClass.crypto, '33.33'),
            ]),
          ),
        ),
        throwsA(
          isA<ApiProblemException>()
              .having((e) => e.status, 'status', 422)
              .having((e) => e.code, 'code', 'portfolio.targets_sum'),
        ),
      );

      final saved = await transport.call(
        (api) => api.investments.setPortfolioTargets(
          id: profile.id,
          idempotencyKey: UuidV7().next(),
          body: byClass([
            (InstrumentClass.stock, '60'),
            (InstrumentClass.bond, '40'),
          ]),
        ),
      );
      expect(saved.basis, PortfolioBasis.class2);
      expect(saved.targets.map((t) => t.class2), [
        InstrumentClass.stock,
        InstrumentClass.bond,
      ]);
      final portfolio = await transport.call(
        (api) => api.investments.getPortfolioTargets(id: profile.id),
      );
      expect(portfolio.allocation.take(2).every((a) => a.targeted), isTrue);
      expect(sumOf(portfolio.allocation.map((a) => a.weight)), '100.00');
      expect(
        sumOf(portfolio.allocation.map((a) => a.value.amount)),
        portfolio.total.amount.toString(),
      );
      print(
        'portfolio: ${money(portfolio.total)}; '
        '${portfolio.allocation.map((a) => '${a.class2?.toJson()} ${a.weight}/${a.targetWeight}').join(', ')}',
      );

      Future<RebalanceCalculation> calculate(
        RebalanceCalculationRequestMode mode, [
        String? amount,
      ]) => transport.call(
        (api) => api.investments.createRebalanceCalculation(
          id: profile.id,
          idempotencyKey: UuidV7().next(),
          body: RebalanceCalculationRequest(
            mode: mode,
            amount: amount == null ? null : WireDecimal.parse(amount),
          ),
        ),
      );

      await expectLater(
        calculate(RebalanceCalculationRequestMode.rebalance),
        throwsA(
          isA<EntitlementExceededException>().having(
            (e) => e.entitlement,
            'entitlement',
            'investments.rebalance',
          ),
        ),
      );

      final granted = await io.Process.run(planHook, [email]);
      expect(
        granted.exitCode,
        0,
        reason: 'plan hook failed:\n${granted.stdout}\n${granted.stderr}',
      );

      final rebalance = await calculate(
        RebalanceCalculationRequestMode.rebalance,
      );
      expect(rebalance.taxesIgnored, RebalanceCalculationTaxesIgnored.true2);
      expect(rebalance.trades, isNotEmpty);
      expect(
        rebalance.trades.map((t) => t.side).toSet(),
        containsAll([RebalanceTradeSide.buy, RebalanceTradeSide.sell]),
      );
      final deposit = await calculate(
        RebalanceCalculationRequestMode.deposit,
        '20000.00',
      );
      expect(
        deposit.trades.every((t) => t.side == RebalanceTradeSide.buy),
        isTrue,
      );
      expect(deposit.trades, isNotEmpty);
      final withdraw = await calculate(
        RebalanceCalculationRequestMode.withdraw,
        '10000.00',
      );
      expect(
        withdraw.trades.every((t) => t.side == RebalanceTradeSide.sell),
        isTrue,
      );
      expect(withdraw.trades, isNotEmpty);
      for (final c in [rebalance, deposit, withdraw]) {
        print(
          '${c.mode.toJson()}: '
          '${c.trades.map((t) => '${t.side.toJson()} ${t.quantity} ${t.commodity} = ${money(t.amount)}').join('; ')}'
          '; cash left ${money(c.cashLeft)}',
        );
      }

      // Nothing was executed: the holdings are as they were.
      final after = await transport.call(
        (api) => api.investments.listHoldings(profile: profile.id),
      );
      expect(
        after.items.map((h) => '${h.commodity} ${h.quantity}').toSet(),
        holdings.items.map((h) => '${h.commodity} ${h.quantity}').toSet(),
      );
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
