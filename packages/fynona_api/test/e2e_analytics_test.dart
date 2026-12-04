@Tags(['e2e'])
library;

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

import 'support/e2e.dart';

/// End to end against a running sandbox server (M6 analytics, card
/// client-e2e): on a fixture of a personal and a ФОП profile in UAH, the
/// server's cash flow, category totals, capital history and transaction
/// totals, with a transfer between the profiles that `scope=all` leaves out
/// (DOM-42, DOM-63) and one profile shows apart.
///
/// The second profile needs a plan (MON-1), granted by the operator hook
/// named by FYNONA_E2E_PLAN_HOOK.
///
/// ```sh
/// FYNONA_API_URL=http://127.0.0.1:8080 FYNONA_SERVER_LOG=/path/to/server.log \
/// FYNONA_E2E_PLAN_HOOK=/path/to/hook dart test test/e2e_analytics_test.dart
/// ```
void main() {
  final e2e = E2e.fromEnvironment();

  test(
    'cash flow, categories, capital history and totals; all leaves out the '
    'transfer between profiles',
    () async {
      final transport = e2e.transport();
      final email = e2e.email('analytics');
      await e2e.signUp(transport, email);

      Future<FinanceProfile> profile(ProfileTemplate t, String name) =>
          transport.call(
            (api) => api.profiles.createProfile(
              idempotencyKey: UuidV7().next(),
              body: FinanceProfileCreate(template: t, name: name),
            ),
          );
      final personal = await profile(ProfileTemplate.personal, 'Особистий');
      await e2e.operatorOk([email]);
      final fop = await profile(ProfileTemplate.fop, 'ФОП');

      Future<Account> account(String profileId, String name) => transport.call(
        (api) => api.accounts.createAccount(
          idempotencyKey: UuidV7().next(),
          body: AccountCreate(
            profileId: profileId,
            kind: AccountKind.bank,
            currency: 'UAH',
            name: name,
          ),
        ),
      );
      final card = await account(personal.id, 'Картка');
      final fopBank = await account(fop.id, 'Рахунок ФОП');

      Future<List<Category>> categories(String profileId) async =>
          (await transport.call(
            (api) => api.categories.listCategories(profileId: profileId),
          )).items;
      final personalTree = await categories(personal.id);
      final groceries = personalTree.firstWhere(
        (c) => c.system && c.kind == CategoryKind.expense,
      );
      final salary = personalTree.firstWhere(
        (c) => c.system && c.kind == CategoryKind.income,
      );
      final sales = (await categories(fop.id))
          .firstWhere((c) => c.kind == CategoryKind.income && c.revenue);

      // An hour ago: inside today's period whatever the time zone.
      final at = DateTime.now().toUtc().subtract(const Duration(hours: 1));
      Future<Transaction> book(
        String accountId,
        TransactionCreateKind kind,
        String amount,
        String description, {
        String? categoryId,
      }) => transport.call(
        (api) => api.transactions.createTransaction(
          idempotencyKey: UuidV7().next(),
          body: TransactionCreate(
            accountId: accountId,
            kind: kind,
            amount: WireDecimal.parse(amount),
            occurredAt: at,
            description: description,
            categoryId: categoryId,
          ),
        ),
      );
      await book(
        card.id,
        TransactionCreateKind.expense,
        '300.25',
        'АТБ',
        categoryId: groceries.id,
      );
      await book(
        card.id,
        TransactionCreateKind.income,
        '1000',
        'Зарплата',
        categoryId: salary.id,
      );
      await book(
        fopBank.id,
        TransactionCreateKind.income,
        '5000',
        'Оплата за послуги',
        categoryId: sales.id,
      );
      // The ФОП pays the owner out (DOM-42): one pair between profiles.
      final out = await book(
        fopBank.id,
        TransactionCreateKind.expense,
        '2000',
        'Виведення прибутку',
      );
      final inflow = await book(
        card.id,
        TransactionCreateKind.income,
        '2000',
        'Виведення прибутку',
      );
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

      final from = isoDate(at.subtract(const Duration(days: 40)));

      // Cash flow: all profiles leave the pair out; one profile shows it.
      final all = await transport.call(
        (api) => api.analytics.getCashFlow(
          scope: 'all',
          currency: 'UAH',
          from: from,
          interval: GetCashFlowInterval.month,
        ),
      );
      expect(all.partial, isFalse);
      expect(money(all.total.inflow), '6000.00 UAH');
      expect(money(all.total.outflow), '300.25 UAH');
      expect(money(all.total.net), '5699.75 UAH');
      expect(all.total.interProfileIn, isNull);
      expect(all.buckets, isNotEmpty);
      print(
        'cash flow all: ${all.buckets.length} buckets, '
        'net ${money(all.total.net)}',
      );
      final mine = await transport.call(
        (api) => api.analytics.getCashFlow(
          scope: personal.id,
          currency: 'UAH',
          from: from,
          interval: GetCashFlowInterval.month,
        ),
      );
      expect(money(mine.total.inflow), '1000.00 UAH');
      expect(money(mine.total.outflow), '300.25 UAH');
      expect(money(mine.total.interProfileIn!), '2000.00 UAH');
      final theirs = await transport.call(
        (api) => api.analytics.getCashFlow(
          scope: fop.id,
          currency: 'UAH',
          from: from,
        ),
      );
      expect(money(theirs.total.inflow), '5000.00 UAH');
      expect(money(theirs.total.interProfileOut!), '2000.00 UAH');

      // Category totals: the same flows per category.
      final byCategory = await transport.call(
        (api) => api.analytics.getCategoryTotals(
          scope: 'all',
          currency: 'UAH',
          from: from,
        ),
      );
      expect(money(byCategory.inflow), '6000.00 UAH');
      expect(money(byCategory.outflow), '300.25 UAH');
      CategoryTotal row(String id) =>
          byCategory.items.singleWhere((r) => r.categoryId == id);
      expect(money(row(groceries.id).total.outflow), '300.25 UAH');
      expect(money(row(salary.id).total.inflow), '1000.00 UAH');
      expect(money(row(sales.id).total.inflow), '5000.00 UAH');
      print('category totals: ${byCategory.items.length} rows');

      // Capital history: the last point is today's capital, the pair
      // moving money between the profiles changes nothing of it.
      final history = await transport.call(
        (api) => api.analytics.getCapitalHistory(
          scope: 'all',
          currency: 'UAH',
          from: from,
          interval: GetCapitalHistoryInterval.month,
        ),
      );
      expect(history.points, isNotEmpty);
      expect(money(history.points.last.total), '5699.75 UAH');
      expect(money(history.points.first.total), '0.00 UAH');
      final personalHistory = await transport.call(
        (api) => api.analytics.getCapitalHistory(
          scope: personal.id,
          currency: 'UAH',
          from: from,
        ),
      );
      expect(money(personalHistory.points.last.total), '2699.75 UAH');
      print(
        'capital history: ${history.points.length} points, last '
        '${money(history.points.last.total)}',
      );

      // Transaction totals of each account (the profile report).
      final cardTotals = await transport.call(
        (api) => api.transactions.getTransactionTotals(
          accountId: card.id,
          currency: 'UAH',
        ),
      );
      expect(cardTotals.count, 3);
      final uah = cardTotals.items.single;
      expect(uah.currency.value, 'UAH');
      expect('${uah.inflow}', '3000.00');
      expect('${uah.outflow}', '300.25');
      expect('${uah.net}', '2699.75');
      expect(money(cardTotals.display.net), '2699.75 UAH');
      final fopTotals = await transport.call(
        (api) => api.transactions.getTransactionTotals(
          accountId: fopBank.id,
          currency: 'UAH',
        ),
      );
      expect(fopTotals.count, 2);
      expect('${fopTotals.items.single.net}', '3000.00');
    },
    skip: e2e.skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
