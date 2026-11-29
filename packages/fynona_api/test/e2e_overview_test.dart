@Tags(['e2e'])
library;

import 'dart:convert';
import 'dart:io' as io;

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

/// End to end against a running sandbox server (card client-overview
/// criterion 7, the M3 done scenario): a manual account, a CSV statement
/// imported through the preview with a category chosen per row, the same
/// file again seen as duplicates, a transfer between two profiles linked
/// with its kind, what is left unreconciled, and the capital the server
/// converts (sandbox: fixed fake rates, no outbound calls).
///
/// The Free plan allows one profile (MON-1). Granting a plan is an operator
/// action outside the public API, so the test calls the executable named by
/// FYNONA_E2E_PLAN_HOOK with the test user's email and expects exit 0 once
/// that user has a plan allowing two profiles.
///
/// ```sh
/// FYNONA_API_URL=http://127.0.0.1:8080 FYNONA_SERVER_LOG=/path/to/server.log \
/// FYNONA_E2E_PLAN_HOOK=/path/to/grant-plan dart test test/e2e_overview_test.dart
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

  /// Asks the operator hook to give [email] a plan allowing two profiles.
  Future<void> grantPlan(String email) async {
    final result = await io.Process.run(planHook, [email]);
    expect(
      result.exitCode,
      0,
      reason: 'plan hook failed:\n${result.stdout}\n${result.stderr}',
    );
  }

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
    'manual account → import CSV → categorise → transfer between profiles',
    () async {
      if (planHook.isEmpty) {
        fail(
          'FYNONA_E2E_PLAN_HOOK is not set: the second profile needs a plan '
          'granted by the operator hook (an executable taking the user email)',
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
      final email =
          'e2e-m3-${DateTime.now().microsecondsSinceEpoch}@example.com';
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

      Future<FinanceProfile> profile(ProfileTemplate t, String name) =>
          transport.call(
            (api) => api.profiles.createProfile(
              idempotencyKey: UuidV7().next(),
              body: FinanceProfileCreate(template: t, name: name),
            ),
          );
      final personal = await profile(ProfileTemplate.personal, 'Особистий');
      await grantPlan(email);
      final fop = await profile(ProfileTemplate.fop, 'ФОП');

      Future<Account> account(String profileId, String name, String opening) =>
          transport.call(
            (api) => api.accounts.createAccount(
              idempotencyKey: UuidV7().next(),
              body: AccountCreate(
                profileId: profileId,
                kind: AccountKind.bank,
                currency: 'UAH',
                name: name,
                openingBalance: WireDecimal.parse(opening),
              ),
            ),
          );
      final card = await account(personal.id, 'Картка', '0');
      final fopBank = await account(fop.id, 'Рахунок ФОП', '10000');
      expect(card.source, AccountSource.manual);

      // Import: the server reads the file and keeps a preview (DOM-16).
      final csv = utf8.encode(
        'Дата;Сума;Опис\n'
        '20.11.2026;-120,50;АТБ\n'
        '22.11.2026;1000,00;Повернення\n',
      );
      Future<Import> upload() => transport.call(
        (api) => api.imports.createImport(
          idempotencyKey: UuidV7().next(),
          file: statementPart(csv, 'statement.csv'),
          accountId: card.id,
          format: ImportFormat.csv,
          dateColumn: 'Дата',
          amountColumn: 'Сума',
          descriptionColumn: 'Опис',
        ),
      );
      final created = await upload();
      expect(created.status, ImportStatus.preview);
      expect(created.counts.new2, 2);
      final preview = await transport.call(
        (api) => api.imports.getImport(id: created.id),
      );
      expect(preview.columns, ['Дата', 'Сума', 'Опис']);
      final rows = {for (final r in preview.rows) r.description: r};
      expect(rows['АТБ']!.status, ImportRowStatus.new2);
      expect(money(rows['АТБ']!.amount!), '-120.50 UAH');
      expect(money(rows['Повернення']!.amount!), '1000.00 UAH');

      // Categorise one row while posting (category_source user).
      final tree = await transport.call(
        (api) => api.categories.listCategories(profileId: personal.id),
      );
      final expense = tree.items.firstWhere(
        (c) => c.system && c.kind == CategoryKind.expense,
      );
      final posted = await transport.call(
        (api) => api.imports.postImport(
          id: created.id,
          idempotencyKey: UuidV7().next(),
          body: ImportPost(
            categories: [
              ImportPostCategoriesItem(
                line: rows['АТБ']!.line,
                categoryId: expense.id,
              ),
            ],
          ),
        ),
      );
      expect(posted.status, ImportStatus.posted);
      expect(posted.counts.posted, 2);
      final ops = await transport.call(
        (api) => api.transactions.listTransactions(accountId: card.id),
      );
      final atb = ops.items.firstWhere((t) => t.description == 'АТБ');
      expect(atb.categoryId, expense.id);
      expect(atb.categorySource, CategorySource.user);
      expect(atb.source, 'import');

      // The same file again: both rows are duplicates.
      final again = await upload();
      expect(again.counts.new2, 0);
      expect(again.counts.duplicate, 2);

      // A transfer between profiles (DOM-42): FOP pays out, personal gets.
      Future<Transaction> manual(
        String accountId,
        TransactionCreateKind kind,
      ) => transport.call(
        (api) => api.transactions.createTransaction(
          idempotencyKey: UuidV7().next(),
          body: TransactionCreate(
            accountId: accountId,
            kind: kind,
            amount: WireDecimal.parse('5000'),
            occurredAt: DateTime.utc(2026, 11, 25, 12),
            description: 'Виведення прибутку',
          ),
        ),
      );
      final out = await manual(fopBank.id, TransactionCreateKind.expense);
      final inflow = await manual(card.id, TransactionCreateKind.income);
      final link = await transport.call(
        (api) => api.links.createLink(
          idempotencyKey: UuidV7().next(),
          body: LinkCreate(
            operationIds: [inflow.id, out.id],
            kind: LinkKind.profitWithdrawal,
          ),
        ),
      );
      expect(link.type, LinkType.interProfile);
      expect(link.status, LinkStatus.confirmed);
      expect(link.kind, LinkKind.profitWithdrawal);
      expect(link.legs.first.operationId, out.id);
      final byOperation = await transport.call(
        (api) => api.links.listLinks(operationId: out.id),
      );
      expect([for (final l in byOperation.items) l.id], [link.id]);

      // Nothing of the linked pair is left unreconciled.
      final open = await transport.call(
        (api) => api.links.listReconciliation(profileId: personal.id),
      );
      expect(open.items.where((u) => u.operationId == inflow.id), isEmpty);

      // The capital the server computed (DOM-61, DOM-63): personal
      // −120.50 + 1000 + 5000, FOP 10000 − 5000.
      final all = await transport.call(
        (api) => api.analytics.getCapital(scope: 'all'),
      );
      expect(money(all.total), '10879.50 UAH');
      final mine = await transport.call(
        (api) => api.analytics.getCapital(scope: personal.id),
      );
      expect(money(mine.total), '5879.50 UAH');
      final inUsd = await transport.call(
        (api) => api.analytics.getCapital(scope: 'all', currency: 'USD'),
      );
      expect(inUsd.total.currency, 'USD');
      expect(inUsd.rates, isNotEmpty);

      // Breaking the link keeps it as broken (DOM-44).
      await transport.call(
        (api) =>
            api.links.breakLink(id: link.id, idempotencyKey: UuidV7().next()),
      );
      final broken = await transport.call(
        (api) => api.links.getLink(id: link.id),
      );
      expect(broken.status, LinkStatus.broken);
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
