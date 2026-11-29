@Tags(['e2e'])
library;

import 'dart:io' as io;

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

/// End to end against a running sandbox server (card client-operations
/// criterion 7): a manual account, manual operations with keys and
/// versions, the list read by cursor, a recategorisation by the user, a
/// category rule applied to past operations that never overwrites the
/// user's choice, and the balance as the server computes it.
///
/// ```sh
/// FYNONA_API_URL=http://127.0.0.1:8080 FYNONA_SERVER_LOG=/path/to/server.log \
///   dart test test/e2e_operations_test.dart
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

  test(
    'manual account → manual operation → recategorise → rule apply',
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
          'e2e-ops-${DateTime.now().microsecondsSinceEpoch}@example.com';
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
            template: ProfileTemplate.personal,
            name: 'Особистий e2e',
          ),
        ),
      );
      final account = await transport.call(
        (api) => api.accounts.createAccount(
          idempotencyKey: UuidV7().next(),
          body: AccountCreate(
            profileId: profile.id,
            kind: AccountKind.cash,
            currency: 'UAH',
            name: 'Готівка',
            openingBalance: WireDecimal.parse('1000'),
          ),
        ),
      );
      expect(account.source, AccountSource.manual);

      // The profile's tree (DOM-30) and a user category under it.
      final tree = await transport.call(
        (api) => api.categories.listCategories(profileId: profile.id),
      );
      final systemExpense = tree.items.firstWhere(
        (c) => c.system && c.kind == CategoryKind.expense,
      );
      final coffee = await transport.call(
        (api) => api.categories.createCategory(
          idempotencyKey: UuidV7().next(),
          body: CategoryCreate(
            profileId: profile.id,
            kind: CategoryKind.expense,
            name: 'Кава e2e',
          ),
        ),
      );
      final coffeeRead = await transport.getVersionedCategory(coffee.id);
      final renamed = await transport.updateVersionedCategory(
        coffee.id,
        const CategoryUpdate(name: 'Кава'),
        etag: coffeeRead.etag,
      );
      expect(renamed.value.name, 'Кава');
      await expectLater(
        transport.updateVersionedCategory(
          systemExpense.id,
          const CategoryUpdate(name: 'Інше'),
          etag: (await transport.getVersionedCategory(systemExpense.id)).etag,
        ),
        throwsA(isA<ApiProblemException>()),
      );

      // A manual expense; the same key repeats as a replay (API-20).
      final key = UuidV7().next();
      Future<Transaction> create() => transport.call(
        (api) => api.transactions.createTransaction(
          idempotencyKey: key,
          body: TransactionCreate(
            accountId: account.id,
            kind: TransactionCreateKind.expense,
            amount: WireDecimal.parse('120.50'),
            occurredAt: DateTime.utc(2026, 11, 27, 12),
            counterparty: 'Кавʼярня Зерно',
            description: 'Капучино',
          ),
        ),
      );
      final first = await create();
      final replay = await create();
      expect(replay.id, first.id);
      expect('${first.amount.amount} ${first.amount.currency}', '-120.50 UAH');
      expect(first.localDate, '2026-11-27');
      expect(first.source, 'manual');
      expect(first.categorySource, isNot(CategorySource.user));

      final second = await transport.call(
        (api) => api.transactions.createTransaction(
          idempotencyKey: UuidV7().next(),
          body: TransactionCreate(
            accountId: account.id,
            kind: TransactionCreateKind.expense,
            amount: WireDecimal.parse('30'),
            occurredAt: DateTime.utc(2026, 11, 28, 12),
            counterparty: 'Кавʼярня Зерно',
          ),
        ),
      );

      // The list by cursor, newest first (API-32).
      final page1 = await transport.call(
        (api) => api.transactions.listTransactions(
          profileId: profile.id,
          accountId: account.id,
          kind: OperationKind.expense,
          limit: 1,
        ),
      );
      expect([for (final t in page1.items) t.id], [second.id]);
      expect(page1.nextCursor, isNotNull);
      final page2 = await transport.call(
        (api) => api.transactions.listTransactions(
          profileId: profile.id,
          accountId: account.id,
          kind: OperationKind.expense,
          limit: 1,
          cursor: page1.nextCursor,
        ),
      );
      expect([for (final t in page2.items) t.id], [first.id]);

      // The user recategorises the second one; the edit of a manual
      // amount goes against its version.
      final secondRead = await transport.getVersionedTransaction(second.id);
      final recategorised = await transport.updateVersionedTransaction(
        second.id,
        TransactionUpdate(categoryId: systemExpense.id),
        etag: secondRead.etag,
      );
      expect(recategorised.value.categorySource, CategorySource.user);
      final edited = await transport.updateVersionedTransaction(
        second.id,
        TransactionUpdate(amount: WireDecimal.parse('35.25')),
        etag: recategorised.etag,
      );
      expect('${edited.value.amount.amount}', '-35.25');
      await expectLater(
        transport.updateVersionedTransaction(
          second.id,
          const TransactionUpdate(note: 'стара версія'),
          etag: secondRead.etag,
        ),
        throwsA(
          isA<ApiProblemException>().having(
            (e) => e.code,
            'code',
            'precondition.failed',
          ),
        ),
      );

      // A rule on the counterparty applied to the past (DOM-32): the first
      // operation moves, the user's choice on the second stays.
      final rule = await transport.call(
        (api) => api.categories.createCategoryRule(
          idempotencyKey: UuidV7().next(),
          body: CategoryRuleCreate(
            profileId: profile.id,
            categoryId: coffee.id,
            match: const CategoryRuleMatch(counterparty: 'Кавʼярня Зерно'),
            priority: 10,
          ),
        ),
      );
      final applied = await transport.call(
        (api) => api.categories.applyCategoryRule(
          id: rule.id,
          idempotencyKey: UuidV7().next(),
        ),
      );
      expect(applied.count, 1);
      final firstNow = await transport.getVersionedTransaction(first.id);
      expect(firstNow.value.categoryId, coffee.id);
      expect(firstNow.value.categorySource, CategorySource.rule);
      final secondNow = await transport.getVersionedTransaction(second.id);
      expect(secondNow.value.categoryId, systemExpense.id);
      expect(secondNow.value.categorySource, CategorySource.user);

      final ruleRead = await transport.getVersionedCategoryRule(rule.id);
      final ruleEdited = await transport.updateVersionedCategoryRule(
        rule.id,
        const CategoryRuleUpdate(priority: 5),
        etag: ruleRead.etag,
      );
      expect(ruleEdited.value.priority, 5);
      expect(ruleEdited.value.match.counterparty, 'Кавʼярня Зерно');

      // The balance as the server computes it (CLI-1): 1000 − 120.50 − 35.25.
      final balances = await transport.call(
        (api) => api.accounts.getAccountBalances(id: account.id),
      );
      expect(
        [for (final m in balances.items) '${m.amount} ${m.currency}'],
        ['844.25 UAH'],
      );

      // Deleting a manual operation, the rule and the user category.
      await transport.call(
        (api) => api.transactions.deleteTransaction(
          id: second.id,
          idempotencyKey: UuidV7().next(),
        ),
      );
      await transport.call(
        (api) => api.categories.deleteCategoryRule(
          id: rule.id,
          idempotencyKey: UuidV7().next(),
        ),
      );
      await transport.call(
        (api) => api.categories.deleteCategory(
          id: coffee.id,
          idempotencyKey: UuidV7().next(),
        ),
      );
      final left = await transport.call(
        (api) => api.transactions.listTransactions(
          profileId: profile.id,
          kind: OperationKind.expense,
        ),
      );
      expect([for (final t in left.items) t.id], [first.id]);
      expect(left.items.single.categoryId, isNot(coffee.id));
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
