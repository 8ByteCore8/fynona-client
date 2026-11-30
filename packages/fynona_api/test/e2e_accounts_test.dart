@Tags(['e2e'])
library;

import 'dart:io' as io;

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

/// End to end against a running sandbox server (card client-accounts,
/// pre-publish verification): a manual account in UAH and USD, an exchange
/// inside it, its balance per commodity and the capital the server adds up.
/// Removing a currency the account holds is `409`, an exchange the server
/// refuses names the leg.
///
/// ```sh
/// FYNONA_API_URL=http://127.0.0.1:8080 FYNONA_SERVER_LOG=/path/to/server.log \
/// dart test test/e2e_accounts_test.dart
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

  test(
    'manual UAH+USD account → exchange → balances → capital',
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
      final email =
          'e2e-m5-${DateTime.now().microsecondsSinceEpoch}@example.com';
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

      final personal = await transport.call(
        (api) => api.profiles.createProfile(
          idempotencyKey: UuidV7().next(),
          body: const FinanceProfileCreate(
            template: ProfileTemplate.personal,
            name: 'Особистий',
          ),
        ),
      );
      Future<Capital> capital() =>
          transport.call((api) => api.analytics.getCapital(scope: personal.id));

      // A single-currency account: the capital is its balance, as before.
      final cash = await transport.call(
        (api) => api.accounts.createAccount(
          idempotencyKey: UuidV7().next(),
          body: AccountCreate(
            profileId: personal.id,
            kind: AccountKind.cash,
            currency: 'UAH',
            name: 'Готівка',
            openingBalance: WireDecimal.parse('500.00'),
          ),
        ),
      );
      expect(cash.commodities, ['UAH']);
      expect(money((await capital()).total), '500.00 UAH');

      final zen = await transport.call(
        (api) => api.accounts.createAccount(
          idempotencyKey: UuidV7().next(),
          body: AccountCreate(
            profileId: personal.id,
            kind: AccountKind.card,
            currency: 'UAH',
            commodities: const ['USD'],
            name: 'Zen',
            openingBalance: WireDecimal.parse('10000.00'),
          ),
        ),
      );
      expect(zen.commodities, ['UAH', 'USD']);
      expect(
        [for (final b in zen.balances) '${b.amount} ${b.commodity}'],
        ['10000.00 UAH', '0.00 USD'],
      );

      final booked = await transport.call(
        (api) => api.accounts.createAccountExchange(
          id: zen.id,
          idempotencyKey: UuidV7().next(),
          body: AccountExchangeCreate(
            from: Money(amount: WireDecimal.parse('1000.00'), currency: 'UAH'),
            to: Money(amount: WireDecimal.parse('24.10'), currency: 'USD'),
            occurredAt: DateTime.now().toUtc(),
          ),
        ),
      );
      expect(booked.kind, OperationKind.transfer);

      final balances = await transport.call(
        (api) => api.accounts.getAccountBalances(id: zen.id),
      );
      expect(balances.items.map(money), ['9000.00 UAH', '24.10 USD']);
      final read = await transport.getMoneyAccount(zen.id);
      expect(
        [for (final b in read.value.balances) '${b.amount} ${b.commodity}'],
        ['9000.00 UAH', '24.10 USD'],
      );

      final after = await capital();
      print(
        'capital: ${money(after.total)}; items: '
        '${after.items.map(money).join(', ')}',
      );
      expect(after.items.map(money), containsAll(['9500.00 UAH', '24.10 USD']));
      expect(after.total.currency, 'UAH');

      // USD has postings now: taking it out is refused with 409.
      await expectLater(
        transport.updateMoneyAccount(
          zen.id,
          const AccountUpdate(commodities: ['UAH']),
          etag: read.etag,
        ),
        throwsA(
          isA<ApiProblemException>().having(
            (e) => e.code,
            'code',
            'account.commodity_in_use',
          ),
        ),
      );

      // More decimals than USD has: the refusal names the `to` leg.
      try {
        await transport.call(
          (api) => api.accounts.createAccountExchange(
            id: zen.id,
            idempotencyKey: UuidV7().next(),
            body: AccountExchangeCreate(
              from: Money(amount: WireDecimal.parse('10.00'), currency: 'UAH'),
              to: Money(amount: WireDecimal.parse('0.245'), currency: 'USD'),
              occurredAt: DateTime.now().toUtc(),
            ),
          ),
        );
        fail('an over-scale exchange was accepted');
      } on ApiProblemException catch (e) {
        expect(e.code, 'request.unprocessable');
        final fields = [for (final f in e.problem.errors ?? []) f.field];
        print('exchange refusal fields: $fields');
        expect(fields.single.replaceAll('/', ''), 'to');
      }
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
