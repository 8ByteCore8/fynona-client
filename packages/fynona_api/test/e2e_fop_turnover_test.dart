@Tags(['e2e'])
library;

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

import 'support/e2e.dart';

/// End to end against a running sandbox server (M6 FOP turnover, DOM-5,
/// card client-e2e): a ФОП of the first group earns against the limit
/// version in effect today, `ok` below 80 % and `warning` from it; then the
/// operator adds a limit version through the hook (`fop-limit-add`) and the
/// answer takes the version in effect on its date: a closed 2024 version
/// (no seeded version covers 2024) asked with an `as_of` inside it.
///
/// Limit versions are platform reference data that persist for the whole
/// e2e database: this suite owns the first group's 2024 version and its
/// versions from next year on, and a version it added in an earlier run of
/// the same database is refused as an overlap.
///
/// ```sh
/// FYNONA_API_URL=http://127.0.0.1:8080 FYNONA_SERVER_LOG=/path/to/server.log \
/// FYNONA_E2E_PLAN_HOOK=/path/to/hook dart test test/e2e_fop_turnover_test.dart
/// ```
void main() {
  final e2e = E2e.fromEnvironment();

  /// Minor units of a two-decimal amount.
  BigInt cents(String wire) {
    final parts = wire.split('.');
    final fraction = (parts.length > 1 ? parts[1] : '').padRight(2, '0');
    return BigInt.parse(parts[0]) * BigInt.from(100) +
        BigInt.parse(fraction.substring(0, 2));
  }

  String wire(BigInt minor) =>
      '${minor ~/ BigInt.from(100)}.'
      '${(minor % BigInt.from(100)).toString().padLeft(2, '0')}';

  String status(FopTurnover t) => t.status.toJson();

  test(
    'revenue against the limit, the 80 % warning, a limit version added by '
    'the operator',
    () async {
      final transport = e2e.transport();
      await e2e.signUp(transport, e2e.email('fop'));
      final fop = await transport.call(
        (api) => api.profiles.createProfile(
          idempotencyKey: UuidV7().next(),
          body: const FinanceProfileCreate(
            template: ProfileTemplate.fop,
            name: 'ФОП e2e',
          ),
        ),
      );
      Future<FopTurnover> turnover() => transport.call(
        (api) => api.analytics.getFopTurnover(profileId: fop.id),
      );

      // No regime yet: not applicable, never an error.
      final none = await turnover();
      expect(status(none), 'not_applicable');
      expect(none.reason!.toJson(), 'no_regime');

      final year = DateTime.now().toUtc().year;
      await transport.call(
        (api) => api.profiles.addRegime(
          id: fop.id,
          idempotencyKey: UuidV7().next(),
          body: RegimeCreate(
            regime: RegimeCode.fopG1,
            vatPayer: false,
            effectiveFrom: '$year-01-01',
          ),
        ),
      );

      // A year without a limit version: the operator adds one from 1
      // January, and the answer follows it.
      var start = await turnover();
      if (status(start) == 'not_applicable') {
        expect(start.reason!.toJson(), 'no_limit_version');
        await addVersion(e2e, '$year-01-01', '1000000');
        start = await turnover();
        expect(start.limit!.effectiveFrom, '$year-01-01');
        expect('${start.limit!.annualLimit.amount}', '1000000.00');
      }
      expect(status(start), 'ok');
      expect(start.regime!.toJson(), 'fop_g1');
      final limit = start.limit!;
      expect(limit.regime.toJson(), 'fop_g1');
      expect(limit.annualLimit.currency, 'UAH');
      final limitCents = cents('${limit.annualLimit.amount}');
      print(
        'fop_g1 limit ${limit.annualLimit.amount} UAH '
        'from ${limit.effectiveFrom} to ${limit.effectiveTo ?? 'open'}',
      );

      final account = await transport.call(
        (api) => api.accounts.createAccount(
          idempotencyKey: UuidV7().next(),
          body: AccountCreate(
            profileId: fop.id,
            kind: AccountKind.bank,
            currency: 'UAH',
            name: 'Рахунок ФОП',
          ),
        ),
      );
      final sales = (await transport.call(
        (api) => api.categories.listCategories(profileId: fop.id),
      )).items.firstWhere((c) => c.kind == CategoryKind.income && c.revenue);
      Future<void> sell(BigInt minor) => transport.call(
        (api) => api.transactions.createTransaction(
          idempotencyKey: UuidV7().next(),
          body: TransactionCreate(
            accountId: account.id,
            kind: TransactionCreateKind.income,
            amount: WireDecimal.parse(wire(minor)),
            occurredAt: DateTime.now().toUtc().subtract(
              const Duration(minutes: 5),
            ),
            description: 'Оплата за послуги',
            categoryId: sales.id,
          ),
        ),
      );

      // Half the limit: ok.
      final half = limitCents ~/ BigInt.two;
      await sell(half);
      final ok = await turnover();
      expect(status(ok), 'ok');
      expect('${ok.revenue.amount}', wire(half));
      expect(ok.partial, isFalse);
      expect(ok.months, isNotEmpty);

      // Up to 85 % of it: the warning from 80 %.
      final more = limitCents * BigInt.from(85) ~/ BigInt.from(100) - half;
      await sell(more);
      final warning = await turnover();
      expect(status(warning), 'warning');
      expect('${warning.revenue.amount}', wire(half + more));
      final percent = cents('${warning.percent}');
      expect(percent >= BigInt.from(8000), isTrue, reason: '$percent');
      expect(percent < BigInt.from(8600), isTrue, reason: '$percent');
      print(
        'revenue ${warning.revenue.amount} UAH: ${warning.percent} % '
        '(${status(warning)})',
      );

      // A version from next year: today's answer keeps the version in
      // effect today.
      await addVersion(e2e, '${year + 1}-01-01', '2000000');
      final after = await turnover();
      expect(after.limit!.id, limit.id);
      expect(status(after), 'warning');
    },
    skip: e2e.skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );

  test(
    'the operator adds a limit version and the answer follows it',
    () async {
      final transport = e2e.transport();
      await e2e.signUp(transport, e2e.email('fop-version'));
      final fop = await transport.call(
        (api) => api.profiles.createProfile(
          idempotencyKey: UuidV7().next(),
          body: const FinanceProfileCreate(
            template: ProfileTemplate.fop,
            name: 'ФОП e2e 2024',
          ),
        ),
      );
      await transport.call(
        (api) => api.profiles.addRegime(
          id: fop.id,
          idempotencyKey: UuidV7().next(),
          body: const RegimeCreate(
            regime: RegimeCode.fopG1,
            vatPayer: false,
            effectiveFrom: _versionFrom,
          ),
        ),
      );
      Future<FopTurnover> turnover() => transport.call(
        (api) =>
            api.analytics.getFopTurnover(profileId: fop.id, asOf: _versionAsOf),
      );

      // 2024 has no seeded version (they cover 2025 and 2026): until the
      // operator adds one, the answer is not applicable. A database reused
      // from an earlier run already holds the version.
      final before = await turnover();
      if (status(before) == 'not_applicable') {
        expect(before.reason!.toJson(), 'no_limit_version');
        expect(before.limit, isNull);
      }

      await addVersion(e2e, _versionFrom, '1000000', to: _versionTo);
      final after = await turnover();
      expect(status(after), 'ok');
      expect(after.asOf, _versionAsOf);
      expect(after.regime!.toJson(), 'fop_g1');
      expect(after.limit!.regime.toJson(), 'fop_g1');
      expect(after.limit!.effectiveFrom, _versionFrom);
      expect(after.limit!.effectiveTo, _versionTo);
      expect(money(after.limit!.annualLimit), '1000000.00 UAH');
      expect('${after.revenue.amount}', '0.00');

      // Revenue inside that year is measured against the added version.
      final account = await transport.call(
        (api) => api.accounts.createAccount(
          idempotencyKey: UuidV7().next(),
          body: AccountCreate(
            profileId: fop.id,
            kind: AccountKind.bank,
            currency: 'UAH',
            name: 'Рахунок ФОП 2024',
          ),
        ),
      );
      final sales = (await transport.call(
        (api) => api.categories.listCategories(profileId: fop.id),
      )).items.firstWhere((c) => c.kind == CategoryKind.income && c.revenue);
      await transport.call(
        (api) => api.transactions.createTransaction(
          idempotencyKey: UuidV7().next(),
          body: TransactionCreate(
            accountId: account.id,
            kind: TransactionCreateKind.income,
            amount: WireDecimal.parse('850000.00'),
            occurredAt: DateTime.utc(2024, 5, 15, 12),
            description: 'Оплата за послуги',
            categoryId: sales.id,
          ),
        ),
      );
      final warning = await turnover();
      expect(status(warning), 'warning');
      expect(warning.limit!.id, after.limit!.id);
      expect('${warning.revenue.amount}', '850000.00');
      expect('${warning.percent}', '85.00');
      print(
        'fop_g1 limit ${money(warning.limit!.annualLimit)} '
        '$_versionFrom..$_versionTo, as of $_versionAsOf: '
        '${warning.percent} % (${status(warning)})',
      );
    },
    skip: e2e.skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}

/// The closed version this suite adds for the first group: a year without
/// seeded versions, which no other suite uses.
const _versionFrom = '2024-01-01';
const _versionTo = '2024-12-31';
const _versionAsOf = '2024-06-30';

/// Adds a limit version of the first group from [from] through the operator
/// hook, open-ended or closed on [to]; the same version from an earlier run
/// of this database is refused as an overlap.
Future<void> addVersion(
  E2e e2e,
  String from,
  String amount, {
  String? to,
}) async {
  final result = await e2e.operator([
    'fop-limit-add',
    '1',
    from,
    amount,
    if (to != null) to,
  ]);
  if (result.exitCode == 1 &&
      '${result.stderr}'.contains('422 fop_limit.overlap')) {
    print('fop_g1 version from $from was added by an earlier run');
    return;
  }
  expect(
    result.exitCode,
    0,
    reason: 'operator hook fop-limit-add failed:\n${result.stderr}',
  );
}
