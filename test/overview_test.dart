// ignore_for_file: avoid_print
// Огляд with the server's capital and the latest operations, the statement
// import, transfers and Звірка (CLI-1, CLI-20…CLI-24, DOM-16, DOM-40…DOM-43,
// DOM-61, DOM-63).
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fynona/finance/analytics.dart';
import 'package:fynona/finance/finance.dart';
import 'package:fynona/finance/imports.dart';
import 'package:fynona/finance/links.dart';
import 'package:fynona/l10n/gen/app_localizations.dart';
import 'package:fynona/screens/account/account_widgets.dart';
import 'package:fynona/screens/imports/import_screen.dart';
import 'package:fynona/screens/links/link_widgets.dart';
import 'package:fynona/screens/links/reconciliation_screen.dart';
import 'package:fynona/screens/links/transfers_screen.dart';
import 'package:fynona/screens/more_screen.dart';
import 'package:fynona/screens/operations/operation_detail.dart';
import 'package:fynona/screens/operations_screen.dart';
import 'package:fynona/screens/overview_screen.dart';
import 'package:fynona/shell/app_shell.dart';
import 'package:fynona/shell/router.dart';
import 'package:fynona_api/fynona_api.dart' show ImportRow;
import 'package:fynona_ui/fynona_ui.dart';
import 'package:material_ui/material_ui.dart';

import 'semantics_test.dart' show unlabelledInteractiveNodes;
import 'support/api_fakes.dart';
import 'support/auth_fakes.dart';
import 'support/harness.dart';
import 'support/ledger_fakes.dart';

late FakeLedgerServer server;

/// Picks the next of [files] each time; null when they run out.
final class FakePicker implements StatementPicker {
  FakePicker(this.files);

  final List<StatementFile> files;

  @override
  Future<StatementFile?> pick() async =>
      files.isEmpty ? null : files.removeAt(0);
}

StatementFile file(String name) =>
    (name: name, bytes: Uint8List.fromList(utf8.encode('Дата;Сума\n')));

Future<void> pumpAt(
  WidgetTester tester,
  String at, {
  Size size = const Size(390, 844),
  double textScale = 1,
  List<Locale> locales = const [Locale('uk')],
  ProfileChoiceStore? choices,
  List<StatementFile> files = const [],
}) => pumpApp(
  tester,
  initialLocation: at,
  size: size,
  textScale: textScale,
  locales: locales,
  transport: fakeApiTransport(server.adapter),
  choices: choices,
  overrides: [
    statementPickerProvider.overrideWithValue(FakePicker([...files])),
  ],
);

/// Scrolls the import screen until [key] is built.
Future<void> reveal(WidgetTester tester, Key key) async {
  await tester.scrollUntilVisible(
    find.byKey(key),
    200,
    scrollable: find
        .descendant(
          of: find.byType(ImportScreen),
          matching: find.byType(Scrollable),
        )
        .first,
  );
  await tester.pumpAndSettle();
}

Future<void> tapKey(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key).first);
  await tester.pumpAndSettle();
}

/// Opens the dropdown [key] and picks [text] in its menu.
Future<void> choose(WidgetTester tester, Key key, String text) async {
  await tapKey(tester, key);
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

Rect rectOf(WidgetTester tester, Finder f) => tester.getRect(f);

/// [text] in the capital block of V1 (the capital widget below repeats it).
Finder inCapital(String text) => find.descendant(
  of: find.byKey(overviewCapitalKey),
  matching: find.text(text),
);

void main() {
  setUp(() => server = FakeLedgerServer());

  group('Огляд (CLI-23)', () {
    testWidgets('capital and recent operations visible at 360×640', (
      tester,
    ) async {
      await pumpAt(tester, overviewPath, size: const Size(360, 640));
      expect(inCapital('12345.67 UAH'), findsOneWidget);
      expect(inCapital('10270.67 UAH · 50.00 USD'), findsOneWidget);
      final capital = server.to('GET', '/v1/analytics/capital').single;
      expect(capital.queryParameters['scope'], 'all');
      expect(capital.queryParameters.containsKey('currency'), isFalse);
      final recent = server.to('GET', '/v1/transactions').single;
      expect(recent.queryParameters['limit'], 5);
      final barTop = rectOf(tester, find.byKey(navBarKey)).top;
      expect(
        rectOf(tester, find.byKey(overviewTotalKey)).bottom,
        lessThan(barTop),
      );
      for (final id in [operationId(1), monoOperationId, operationId(2)]) {
        final row = rectOf(tester, find.byKey(recentOperationKey(id)));
        print('recent $id bottom=${row.bottom} bar=$barTop');
        expect(row.bottom, lessThanOrEqualTo(barTop), reason: id);
      }
      expect(find.byKey(recentOperationKey(operationId(4))), findsOneWidget);
      expect(find.byKey(recentOperationKey(operationId(5))), findsNothing);
    });

    testWidgets('one profile asks the capital of that profile', (tester) async {
      await pumpAt(
        tester,
        overviewPath,
        choices: MemoryProfileChoiceStore(personalId),
      );
      expect(inCapital('2345.67 UAH'), findsOneWidget);
      expect(
        server.to('GET', '/v1/analytics/capital').last.queryParameters['scope'],
        personalId,
      );
      expect(
        server.to('GET', '/v1/transactions').last.queryParameters['profile_id'],
        personalId,
      );
    });

    testWidgets('503 rates.unavailable: balances per account, no total', (
      tester,
    ) async {
      server.ratesUnavailable = true;
      await pumpAt(tester, overviewPath, size: const Size(360, 640));
      expect(find.byKey(overviewTotalKey), findsNothing);
      expect(find.byKey(overviewRatesNoteKey), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(overviewBalanceKey(cashId)),
          matching: find.text('-7260.00 UAH'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(overviewBalanceKey(monoId)),
          matching: find.text('50.00 USD'),
        ),
        findsOneWidget,
      );
      expect(find.byKey(recentOperationKey(operationId(1))), findsOneWidget);
      // Nothing converted on the client: no rate is asked for either.
      expect(server.to('GET', '/v1/rates'), isEmpty);

      server.ratesUnavailable = false;
      await tapKey(tester, overviewRetryKey);
      expect(inCapital('12345.67 UAH'), findsOneWidget);
      expect(find.byKey(overviewRatesNoteKey), findsNothing);
    });

    testWidgets('a recent operation opens its detail', (tester) async {
      await pumpAt(tester, overviewPath);
      await tapKey(tester, recentOperationKey(monoOperationId));
      expect(find.byKey(operationAmountKey), findsOneWidget);
      expect(find.text('-99.90 UAH'), findsWidgets);
    });

    testWidgets('«all» opens Операції', (tester) async {
      await pumpAt(tester, overviewPath);
      await tapKey(tester, overviewAllOperationsKey);
      expect(find.byKey(operationsListKey), findsOneWidget);
    });

    testWidgets('wide window: no overflow, capital and rows shown', (
      tester,
    ) async {
      await pumpAt(tester, overviewPath, size: const Size(1280, 800));
      expect(inCapital('12345.67 UAH'), findsOneWidget);
      expect(find.byKey(recentOperationKey(operationId(1))), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('text 2.0 at 320×568: no overflow', (tester) async {
      await pumpAt(
        tester,
        overviewPath,
        size: const Size(320, 568),
        textScale: 2,
      );
      expect(find.byKey(overviewTotalKey), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    for (final (lang, label) in [
      ('uk', 'Капітал: 12345.67 UAH'),
      ('ru', 'Капитал: 12345.67 UAH'),
      ('en', 'Capital: 12345.67 UAH'),
    ]) {
      testWidgets('$lang: capital is read as one labelled node', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await pumpAt(tester, overviewPath, locales: [Locale(lang)]);
        expect(find.bySemanticsLabel(label), findsOneWidget);
        expect(unlabelledInteractiveNodes(tester), isEmpty);
        semantics.dispose();
      });
    }
  });

  group('Імпорт (DOM-16)', () {
    testWidgets('Операції opens the import', (tester) async {
      await pumpAt(tester, operationsPath);
      await tester.tap(find.byKey(operationImportKey));
      await tester.pumpAndSettle();
      expect(find.byKey(importPickKey), findsOneWidget);
    });

    testWidgets('CSV: preview statuses, mapping, override, subset post', (
      tester,
    ) async {
      await pumpAt(tester, importPath, files: [file('statement.csv')]);
      // Only the manual account is offered.
      expect(find.text('Готівка · UAH'), findsOneWidget);
      expect(find.text('Monobank · UAH'), findsNothing);
      await tapKey(tester, importPickKey);
      expect(find.text('statement.csv'), findsOneWidget);
      await tapKey(tester, importUploadKey);

      final upload = server.uploads.single;
      expect(upload['account_id'], cashId);
      expect(upload['file'], 'statement.csv');
      expect(upload.containsKey('date_column'), isFalse);
      expect(
        find.text('Нових: 2 · дублікатів: 1 · з помилками: 1'),
        findsOneWidget,
      );
      expect(find.byKey(importMappingKey(MappingColumn.date)), findsOneWidget);
      await reveal(tester, importRowKey(2));
      await tapKey(tester, importCategoryKey(2));
      await tester.tap(find.textContaining('Кафе').last);
      await tester.pumpAndSettle();
      await reveal(tester, importRowKey(4));
      expect(
        find.textContaining('Дублікат · вже є на рахунку'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Помилка · сума не читається'),
        findsOneWidget,
      );
      expect(find.byKey(importIncludeKey(3)), findsNothing);
      await reveal(tester, importIncludeKey(5));
      await tapKey(tester, importIncludeKey(5));
      await reveal(tester, importPostKey);
      expect(find.text('Провести 1 операцію'), findsOneWidget);
      await tapKey(tester, importPostKey);

      final post = server.posts.single;
      expect(post['rows'], [2]);
      expect(post['categories'], [
        {'line': 2, 'category_id': cafeId},
      ]);
      final key = server
          .to('POST', '/v1/imports/$importId/post')
          .single
          .headers['Idempotency-Key'];
      expect(key, isNotNull);
      expect(find.byKey(importResultKey), findsOneWidget);
      expect(find.text('Проведено 1 операцію'), findsOneWidget);
      await tapKey(tester, importDoneKey);
      expect(find.byKey(operationsListKey), findsOneWidget);
    });

    testWidgets('a post reads the Операції totals and Аналітика again', (
      tester,
    ) async {
      await pumpAt(tester, importPath, files: [file('statement.csv')]);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(ImportScreen)),
      );
      final totals = container.listen(transactionTotalsProvider, (_, _) {});
      final cashFlow = container.listen(cashFlowProvider, (_, _) {});
      addTearDown(totals.close);
      addTearDown(cashFlow.close);
      await tester.pumpAndSettle();
      int reads(String path) => server.to('GET', path).length;
      final totalsBefore = reads('/v1/transactions/totals');
      final cashFlowBefore = reads('/v1/analytics/cash-flow');
      expect(totalsBefore, greaterThan(0));
      expect(cashFlowBefore, greaterThan(0));

      await tapKey(tester, importPickKey);
      await tapKey(tester, importUploadKey);
      await reveal(tester, importPostKey);
      await tapKey(tester, importPostKey);
      expect(server.posts, hasLength(1));
      expect(reads('/v1/transactions/totals'), greaterThan(totalsBefore));
      expect(reads('/v1/analytics/cash-flow'), greaterThan(cashFlowBefore));
    });

    testWidgets('a multi-currency account asks for the rows\' currency', (
      tester,
    ) async {
      server.accounts.add({
        'id': 'acc-zen',
        'profile_id': personalId,
        'kind': 'card',
        'currency': 'UAH',
        'commodities': ['UAH', 'USD', 'EUR'],
        'source': 'manual',
        'name': 'Zen',
        'archived': false,
        'created_at': '2026-11-27T12:00:00Z',
      });
      await pumpAt(tester, importPath, files: [file('statement.csv')]);
      // A single-currency account is read as before: no question.
      expect(find.byKey(importCurrencyKey), findsNothing);
      await choose(tester, importAccountKey, 'Zen · UAH, USD, EUR');
      expect(find.byKey(importCurrencyKey), findsOneWidget);
      expect(find.text('Зі стовпця «Валюта» файлу'), findsOneWidget);
      await choose(tester, importCurrencyKey, 'USD');
      await tapKey(tester, importPickKey);
      await tapKey(tester, importUploadKey);
      final upload = server.uploads.single;
      expect(upload['account_id'], 'acc-zen');
      expect(upload['currency'], 'USD');
    });

    testWidgets('a multi-currency account can map a currency column instead', (
      tester,
    ) async {
      server.accounts.add({
        'id': 'acc-zen',
        'profile_id': personalId,
        'kind': 'card',
        'currency': 'UAH',
        'commodities': ['UAH', 'USD'],
        'source': 'manual',
        'name': 'Zen',
        'archived': false,
        'created_at': '2026-11-27T12:00:00Z',
      });
      await pumpAt(tester, importPath, files: [file('statement.csv')]);
      await choose(tester, importAccountKey, 'Zen · UAH, USD');
      await tapKey(tester, importPickKey);
      await tapKey(tester, importUploadKey);
      expect(server.uploads.single.containsKey('currency'), isFalse);
      await choose(
        tester,
        importMappingKey(MappingColumn.currency),
        'Контрагент',
      );
      await tapKey(tester, importRereadKey);
      expect(server.uploads.last['currency_column'], 'Контрагент');
      expect(server.uploads.last.containsKey('currency'), isFalse);
    });

    test('a row without the currency a multi-currency account needs', () {
      final row = ImportRow.fromJson({
        'line': 2,
        'status': 'invalid',
        'reason': 'currency_missing',
        'description': '',
        'counterparty': '',
      });
      for (final (lang, text) in [
        ('uk', 'не вказано валюту рядка'),
        ('ru', 'не указана валюта строки'),
        ('en', 'no currency in the row'),
      ]) {
        expect(rowReasonLabel(lookupAppLocalizations(Locale(lang)), row), text);
      }
    });

    testWidgets('CSV: a changed column is sent when reading again', (
      tester,
    ) async {
      await pumpAt(tester, importPath, files: [file('statement.csv')]);
      await tapKey(tester, importPickKey);
      await tapKey(tester, importUploadKey);
      await choose(
        tester,
        importMappingKey(MappingColumn.counterparty),
        'Контрагент',
      );
      await tapKey(tester, importRereadKey);
      expect(server.uploads, hasLength(2));
      final again = server.uploads.last;
      expect(again['counterparty_column'], 'Контрагент');
      expect(again['date_column'], 'Дата');
      expect(again['amount_column'], 'Сума');
      final keys = server
          .to('POST', '/v1/imports')
          .map((r) => r.headers['Idempotency-Key'])
          .toSet();
      expect(keys, hasLength(2), reason: 'another request, another key');
    });

    testWidgets('XLSX: Privat24 format, no column mapping', (tester) async {
      await pumpAt(tester, importPath, files: [file('p24.xlsx')]);
      await tapKey(tester, importPickKey);
      expect(find.text('Виписка Приват24 (XLSX)'), findsOneWidget);
      await tapKey(tester, importUploadKey);
      expect(server.uploads.single['format'], '<value>');
      expect(find.byKey(importMappingKey(MappingColumn.date)), findsNothing);
      expect(find.byKey(importRowKey(2)), findsOneWidget);
    });

    testWidgets('expired preview: 410 tells to upload again', (tester) async {
      server.importExpired = true;
      await pumpAt(tester, importPath, files: [file('statement.csv')]);
      await tapKey(tester, importPickKey);
      await tapKey(tester, importUploadKey);
      await reveal(tester, importPostKey);
      await tapKey(tester, importPostKey);
      await tester.scrollUntilVisible(
        find.byKey(importUploadKey),
        -200,
        scrollable: find
            .descendant(
              of: find.byType(ImportScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(
        find.text('Попередній перегляд застарів. Завантажте файл ще раз.'),
        findsOneWidget,
      );
      expect(find.byKey(importUploadKey), findsOneWidget);
      expect(find.byKey(importRowKey(2)), findsNothing);
    });

    testWidgets('after 410 the same file uploads again with a new key', (
      tester,
    ) async {
      server.importExpired = true;
      await pumpAt(tester, importPath, files: [file('statement.csv')]);
      await tapKey(tester, importPickKey);
      await tapKey(tester, importUploadKey);
      await reveal(tester, importPostKey);
      await tapKey(tester, importPostKey);
      server.importExpired = false;
      await tester.scrollUntilVisible(
        find.byKey(importUploadKey),
        -200,
        scrollable: find
            .descendant(
              of: find.byType(ImportScreen),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tapKey(tester, importUploadKey);
      final keys = server
          .to('POST', '/v1/imports')
          .map((r) => r.headers['Idempotency-Key'])
          .toList();
      expect(keys, hasLength(2));
      expect(keys.toSet(), hasLength(2));
      expect(server.uploads, hasLength(2));
      expect(find.byKey(importCountsKey), findsOneWidget);
      await reveal(tester, importPostKey);
      await tapKey(tester, importPostKey);
      expect(find.byKey(importResultKey), findsOneWidget);
    });

    testWidgets('a refused upload shows the server text; resend keeps key', (
      tester,
    ) async {
      server.accounts.first['source'] = 'connection';
      server.accounts.add({
        ...server.accounts.first,
        'id': 'acc-manual-2',
        'name': 'Скарбничка',
        'source': 'manual',
      });
      await pumpAt(tester, importPath, files: [file('statement.csv')]);
      await tapKey(tester, importPickKey);
      // The account turned into a connection after the list was read.
      server.accounts.last['source'] = 'connection';
      await tapKey(tester, importUploadKey);
      expect(find.text('Імпорт лише для ручних рахунків'), findsOneWidget);
      await tapKey(tester, importUploadKey);
      final keys = server
          .to('POST', '/v1/imports')
          .map((r) => r.headers['Idempotency-Key'])
          .toList();
      expect(keys, hasLength(2));
      expect(keys.toSet(), hasLength(1));
    });

    testWidgets('wide window: no overflow', (tester) async {
      await pumpAt(
        tester,
        importPath,
        size: const Size(1280, 800),
        files: [file('statement.csv')],
      );
      await tapKey(tester, importPickKey);
      await tapKey(tester, importUploadKey);
      expect(find.byKey(importCountsKey), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('text 2.0 at 320×568: no overflow', (tester) async {
      await pumpAt(
        tester,
        importPath,
        size: const Size(320, 568),
        textScale: 2,
        files: [file('statement.csv')],
      );
      await tapKey(tester, importPickKey);
      await tapKey(tester, importUploadKey);
      expect(tester.takeException(), isNull);
    });
  });

  group('Перекази (DOM-40…DOM-44)', () {
    setUp(() => server = FakeLedgerServer(transfers: true));

    testWidgets('detail: a suggestion is confirmed with its own key', (
      tester,
    ) async {
      await pumpAt(tester, operationPath(operationId(1)));
      expect(find.byKey(linkTileKey(suggestedLinkId)), findsOneWidget);
      expect(find.textContaining('Пропозиція'), findsOneWidget);
      await tapKey(tester, linkMenuKey(suggestedLinkId));
      await tester.tap(find.byKey(linkActionKey(LinkAction.confirm)));
      await tester.pumpAndSettle();
      final confirm = server
          .to('POST', '/v1/links/$suggestedLinkId/confirm')
          .single;
      expect(confirm.headers['Idempotency-Key'], isNotNull);
      expect(find.textContaining('Підтверджено'), findsOneWidget);
      // An operation in an active link offers no new link.
      expect(find.byKey(operationLinkProfileKey), findsNothing);
    });

    testWidgets('list: reject a suggestion, break a confirmed link', (
      tester,
    ) async {
      await pumpAt(tester, transfersPath);
      expect(find.byKey(linkTileKey(suggestedLinkId)), findsOneWidget);
      expect(find.byKey(linkTileKey(confirmedLinkId)), findsOneWidget);
      expect(
        find.textContaining('-2.00 UAH Готівка → 2.00 UAH Monobank'),
        findsOneWidget,
      );

      await tapKey(tester, linkMenuKey(suggestedLinkId));
      await tester.tap(find.byKey(linkActionKey(LinkAction.reject)));
      await tester.pumpAndSettle();
      expect(
        server.to('POST', '/v1/links/$suggestedLinkId/reject'),
        hasLength(1),
      );

      await tapKey(tester, linkMenuKey(confirmedLinkId));
      expect(find.byKey(linkActionKey(LinkAction.confirm)), findsNothing);
      await tester.tap(find.byKey(linkActionKey(LinkAction.breakLink)));
      await tester.pumpAndSettle();
      await tapKey(tester, confirmDialogOkKey);
      expect(server.to('DELETE', '/v1/links/$confirmedLinkId'), hasLength(1));
      expect(find.textContaining('Розірвано'), findsOneWidget);

      await tester.tap(find.byKey(transfersSuggestedOnlyKey));
      await tester.pumpAndSettle();
      expect(
        server.to('GET', '/v1/links').last.queryParameters['status'],
        'suggested',
      );
      expect(find.byKey(transfersEmptyKey), findsOneWidget);
    });

    testWidgets('a link between profiles is made with its kind', (
      tester,
    ) async {
      await pumpAt(tester, operationPath(incomeId));
      await tapKey(tester, operationLinkProfileKey);
      await choose(tester, linkProfileFieldKey, 'ФОП');
      await tapKey(tester, linkOperationFieldKey);
      await tester.tap(find.textContaining('-5000.00 UAH').last);
      await tester.pumpAndSettle();
      await choose(tester, linkKindFieldKey, 'Виведення прибутку');
      await tester.tap(find.byKey(linkSubmitKey));
      await tester.pumpAndSettle();
      final create = server.to('POST', '/v1/links').single;
      expect(FakeAuthServer.bodyOf(create), {
        'operation_ids': [incomeId, fopOutId],
        'kind': 'profit_withdrawal',
      });
      expect(create.headers['Idempotency-Key'], isNotNull);
      expect(
        find.textContaining('Між профілями · Виведення прибутку'),
        findsOneWidget,
      );
    });

    testWidgets('the link dialog asks for the profile, operation and kind', (
      tester,
    ) async {
      await pumpAt(tester, operationPath(incomeId));
      await tapKey(tester, operationLinkProfileKey);
      await tester.tap(find.byKey(linkSubmitKey));
      await tester.pumpAndSettle();
      expect(find.text('Оберіть профіль'), findsOneWidget);
      expect(find.text('Оберіть вид'), findsOneWidget);
      expect(server.to('POST', '/v1/links'), isEmpty);
    });

    for (final lang in ['uk', 'ru', 'en']) {
      testWidgets('$lang: transfers are labelled', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpAt(tester, transfersPath, locales: [Locale(lang)]);
        expect(find.byKey(linkTileKey(suggestedLinkId)), findsOneWidget);
        expect(unlabelledInteractiveNodes(tester), isEmpty);
        semantics.dispose();
      });
    }
  });

  group('Звірка (DOM-43)', () {
    setUp(() => server = FakeLedgerServer(unreconciled: 120));

    testWidgets('Ще opens Звірка', (tester) async {
      await pumpAt(tester, morePath);
      await tapKey(tester, moreEntryKey(reconciliationPath));
      expect(find.byKey(reconciliationListKey), findsOneWidget);
    });

    testWidgets('Ще opens Перекази', (tester) async {
      await pumpAt(tester, morePath);
      await tapKey(tester, moreEntryKey(transfersPath));
      expect(find.byKey(transfersListKey), findsOneWidget);
    });

    testWidgets('amount with currency and age; the scope filter', (
      tester,
    ) async {
      await pumpAt(tester, reconciliationPath);
      final first = find.byKey(unreconciledKey('posting-1'));
      expect(
        find.descendant(of: first, matching: find.text('-1.00 USD')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: first, matching: find.text('40 днів')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(reconciliationScopeKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(reconciliationScopeChoiceKey('acquiring')));
      await tester.pumpAndSettle();
      expect(
        server.to('GET', '/v1/reconciliation').last.queryParameters['scope'],
        'acquiring',
      );
      expect(find.byKey(unreconciledKey('posting-1')), findsNothing);
      expect(find.byKey(unreconciledKey('posting-2')), findsOneWidget);
    });

    testWidgets('a row opens its operation', (tester) async {
      await pumpAt(tester, reconciliationPath);
      await tapKey(tester, unreconciledKey('posting-3'));
      expect(find.byKey(operationAmountKey), findsOneWidget);
      expect(find.text('-3.00 UAH'), findsWidgets);
    });

    testWidgets('pages with the cursor', (tester) async {
      await pumpAt(tester, reconciliationPath);
      await tester.drag(
        find.byKey(reconciliationListKey),
        const Offset(0, -4000),
      );
      await tester.pumpAndSettle();
      final cursors = server
          .to('GET', '/v1/reconciliation')
          .map((r) => r.queryParameters['cursor'])
          .toList();
      expect(cursors.take(2), [null, '50']);
    });

    testWidgets('empty: everything reconciled', (tester) async {
      server = FakeLedgerServer();
      await pumpAt(tester, reconciliationPath);
      expect(find.byKey(reconciliationEmptyKey), findsOneWidget);
    });

    double share(WidgetTester tester) {
      final h = windowHeight(tester);
      final header = rectOf(tester, find.byKey(reconciliationHeaderKey));
      final list = rectOf(tester, find.byKey(reconciliationListKey));
      final bar = rectOf(tester, find.byKey(navBarKey));
      final bottom = [bar.top, list.bottom, h].reduce((a, b) => a < b ? a : b);
      return (bottom - header.bottom) / h;
    }

    for (final size in const [Size(320, 568), Size(360, 640), Size(390, 844)]) {
      for (final scale in const [1.0, 2.0]) {
        final label =
            '${size.width.toInt()}×${size.height.toInt()}, text $scale';
        testWidgets('work zone: ≥ 60 % then ≥ 85 % at $label', (tester) async {
          await pumpAt(
            tester,
            reconciliationPath,
            size: size,
            textScale: scale,
          );
          expect(barVisible(tester), isTrue);
          final initial = share(tester);
          await tester.drag(
            find.byKey(reconciliationListKey),
            const Offset(0, -400),
          );
          await tester.pumpAndSettle();
          expect(barVisible(tester), isFalse);
          final scrolled = share(tester);
          print(
            'reconciliation work-zone $label '
            'initial=${(initial * 100).toStringAsFixed(1)}% '
            'scrolled=${(scrolled * 100).toStringAsFixed(1)}%',
          );
          expect(
            initial,
            greaterThanOrEqualTo(FynonaTokens.layoutWorkZoneInitial),
          );
          expect(
            scrolled,
            greaterThanOrEqualTo(FynonaTokens.layoutWorkZoneScrolled),
          );
          expect(tester.takeException(), isNull);
        });
      }
    }

    for (final lang in ['uk', 'ru', 'en']) {
      testWidgets('$lang: Звірка is labelled', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpAt(tester, reconciliationPath, locales: [Locale(lang)]);
        expect(unlabelledInteractiveNodes(tester), isEmpty);
        semantics.dispose();
      });
    }
  });
}
