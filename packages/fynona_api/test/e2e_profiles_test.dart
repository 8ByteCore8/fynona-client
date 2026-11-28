@Tags(['e2e'])
library;

import 'dart:io' as io;

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

/// End to end against a running sandbox server (card client-profiles
/// criterion 7): a `fop` profile with its regime history, the Free plan's
/// `profiles.max` as `402`, rename and archive with versions, a manual
/// account with an opening balance whose balance comes back as the server
/// formats it, and deletion of both.
///
/// ```sh
/// FYNONA_API_URL=http://127.0.0.1:8080 FYNONA_SERVER_LOG=/path/to/server.log \
///   dart test test/e2e_profiles_test.dart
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

  Matcher unprocessable() => throwsA(
    isA<ApiProblemException>().having(
      (e) => e.code,
      'code',
      'request.unprocessable',
    ),
  );

  test(
    'profile → regimes → 402 → rename/archive → account with balance → delete',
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
          'e2e-prof-${DateTime.now().microsecondsSinceEpoch}@example.com';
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

      // A fop profile from its template (DOM-1, DOM-2).
      final profile = await transport.call(
        (api) => api.profiles.createProfile(
          idempotencyKey: UuidV7().next(),
          body: const FinanceProfileCreate(
            template: ProfileTemplate.fop,
            name: 'ФОП e2e',
          ),
        ),
      );
      expect(profile.baseCurrency, 'UAH');
      expect(profile.archived, isFalse);

      // Regime history (DOM-3): a change from a date closes the open one.
      Future<List<Regime>> addRegime(RegimeCode code, String from, bool vat) =>
          transport
              .call(
                (api) => api.profiles.addRegime(
                  id: profile.id,
                  idempotencyKey: UuidV7().next(),
                  body: RegimeCreate(
                    regime: code,
                    vatPayer: vat,
                    effectiveFrom: from,
                  ),
                ),
              )
              .then((list) => list.items);
      await addRegime(RegimeCode.fopG3, '2026-01-01', false);
      final history = await addRegime(
        RegimeCode.fopGeneral,
        '2026-07-01',
        true,
      );
      expect(
        [for (final r in history) r.regime],
        [RegimeCode.fopG3, RegimeCode.fopGeneral],
      );
      expect(history.first.effectiveTo, '2026-06-30');
      expect(history.last.effectiveTo, isNull);
      expect(history.last.vatPayer, isTrue);
      await expectLater(
        addRegime(RegimeCode.fopG2, '2026-03-01', false),
        unprocessable(),
      );
      await expectLater(
        addRegime(RegimeCode.tovG3, '2026-09-01', false),
        unprocessable(),
      );
      final listed = await transport.call(
        (api) => api.profiles.listRegimes(id: profile.id),
      );
      expect(listed.items, hasLength(2));

      // Free allows one profile (MON-4).
      await expectLater(
        transport.call(
          (api) => api.profiles.createProfile(
            idempotencyKey: UuidV7().next(),
            body: const FinanceProfileCreate(
              template: ProfileTemplate.personal,
              name: 'Другий',
            ),
          ),
        ),
        throwsA(
          isA<EntitlementExceededException>().having(
            (e) => e.entitlement,
            'entitlement',
            'profiles.max',
          ),
        ),
      );

      // Rename and archive against the read version (API-23, DOM-6).
      final read = await transport.getFinanceProfile(profile.id);
      expect(read.etag, isNotNull);
      final renamed = await transport.updateFinanceProfile(
        profile.id,
        const FinanceProfileUpdate(name: 'ФОП e2e 2'),
        etag: read.etag,
      );
      expect(renamed.value.name, 'ФОП e2e 2');
      await expectLater(
        transport.updateFinanceProfile(
          profile.id,
          const FinanceProfileUpdate(archived: true),
          etag: read.etag,
        ),
        throwsA(
          isA<ApiProblemException>().having(
            (e) => e.code,
            'code',
            'precondition.failed',
          ),
        ),
      );
      final archived = await transport.updateFinanceProfile(
        profile.id,
        const FinanceProfileUpdate(archived: true),
        etag: renamed.etag,
      );
      expect(archived.value.archived, isTrue);
      final unarchived = await transport.updateFinanceProfile(
        profile.id,
        const FinanceProfileUpdate(archived: false),
        etag: archived.etag,
      );
      expect(unarchived.value.archived, isFalse);

      // A manual account with an opening balance (DOM-20, DOM-22); the
      // balance comes back as the server formats it (CLI-1).
      final account = await transport.call(
        (api) => api.accounts.createAccount(
          idempotencyKey: UuidV7().next(),
          body: AccountCreate(
            profileId: profile.id,
            kind: AccountKind.cash,
            currency: 'UAH',
            name: 'Каса',
            openingBalance: WireDecimal.parse('1250.5'),
          ),
        ),
      );
      expect(account.source, AccountSource.manual);
      final balances = await transport.call(
        (api) => api.accounts.getAccountBalances(id: account.id),
      );
      expect(
        [for (final m in balances.items) '${m.amount} ${m.currency}'],
        ['1250.50 UAH'],
      );
      await expectLater(
        transport.call(
          (api) => api.accounts.createAccount(
            idempotencyKey: UuidV7().next(),
            body: AccountCreate(
              profileId: profile.id,
              kind: AccountKind.wallet,
              currency: 'UAH',
              name: 'Гаманець',
            ),
          ),
        ),
        unprocessable(),
      );
      final accountRead = await transport.getMoneyAccount(account.id);
      final accountRenamed = await transport.updateMoneyAccount(
        account.id,
        const AccountUpdate(name: 'Каса 2'),
        etag: accountRead.etag,
      );
      expect(accountRenamed.value.name, 'Каса 2');
      final accounts = await transport.call(
        (api) => api.accounts.listAccounts(profileId: profile.id),
      );
      expect([for (final a in accounts.items) a.name], ['Каса 2']);

      // Deletion of the account, then of the profile with its book.
      await transport.call(
        (api) => api.accounts.removeAccount(
          id: account.id,
          idempotencyKey: UuidV7().next(),
        ),
      );
      await transport.call(
        (api) => api.profiles.deleteProfile(
          id: profile.id,
          idempotencyKey: UuidV7().next(),
        ),
      );
      final left = await transport.call((api) => api.profiles.listProfiles());
      expect(left.items, isEmpty);
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
