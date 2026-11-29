// Операції with real data, operation detail, manual operations, categories
// and rules (CLI-1, CLI-12, CLI-13, CLI-20…CLI-22, DOM-12, DOM-15, DOM-16,
// DOM-30…DOM-32).
import 'package:dio/dio.dart' show RequestOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:fynona/finance/finance.dart';
import 'package:fynona/screens/account/account_widgets.dart';
import 'package:fynona/screens/categories/categories_screen.dart';
import 'package:fynona/screens/operations/operation_detail.dart';
import 'package:fynona/screens/operations/operation_dialogs.dart';
import 'package:fynona/screens/operations_screen.dart';
import 'package:fynona/shell/router.dart';
import 'package:material_ui/material_ui.dart';

import 'semantics_test.dart' show unlabelledInteractiveNodes;
import 'support/api_fakes.dart';
import 'support/auth_fakes.dart';
import 'support/harness.dart';
import 'support/operations_fakes.dart';

late FakeOperationsServer server;

Future<void> pumpAt(
  WidgetTester tester,
  String at, {
  Size size = const Size(390, 844),
  List<Locale> locales = const [Locale('uk')],
  ProfileChoiceStore? choices,
}) => pumpApp(
  tester,
  initialLocation: at,
  size: size,
  locales: locales,
  transport: fakeApiTransport(server.adapter),
  choices: choices,
);

Future<void> tapKey(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key).first);
  await tester.pumpAndSettle();
}

/// Taps a control in the pinned header without scrolling the list first
/// (scrolling would collapse the header over it).
Future<void> tapInHeader(WidgetTester tester, Key key) async {
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).first);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).first);
  await tester.pumpAndSettle();
}

Future<void> enter(WidgetTester tester, Key key, String text) async {
  await tester.enterText(find.byKey(key), text);
  await tester.pump();
}

Future<void> pickDropdown(WidgetTester tester, Key key, String item) async {
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.text(item).last);
  await tester.pumpAndSettle();
}

Map<String, Object?> bodyOf(RequestOptions r) => FakeAuthServer.bodyOf(r);

List<RequestOptions> listCalls() => server.to('GET', '/v1/transactions');

Finder get listScrollable => find
    .descendant(
      of: find.byKey(operationsListKey),
      matching: find.byType(Scrollable),
    )
    .first;

void main() {
  setUp(() => server = FakeOperationsServer());

  group('Операції list (CLI-20…CLI-22)', () {
    testWidgets('real operations by local date, newest first, server amounts', (
      tester,
    ) async {
      await pumpAt(tester, operationsPath);
      expect(find.text('Операція 1'), findsOneWidget);
      expect(find.text('Сільпо'), findsOneWidget);
      expect(find.text('-1.00 UAH'), findsOneWidget);
      expect(find.text('-99.90 UAH'), findsOneWidget);
      expect(find.byKey(operationDayKey('2026-11-28')), findsOneWidget);
      expect(find.byKey(operationDayKey('2026-11-27')), findsOneWidget);
      final first = listCalls().single.queryParameters;
      expect(first['limit'], 50);
      expect(first.containsKey('cursor'), isFalse);
      expect(first.containsKey('profile_id'), isFalse);
    });

    testWidgets('scrolling down reads the next pages by the server cursor', (
      tester,
    ) async {
      await pumpAt(tester, operationsPath);
      await tester.scrollUntilVisible(
        find.text('Операція 60'),
        500,
        scrollable: listScrollable,
      );
      expect(listCalls()[1].queryParameters['cursor'], '50');
      await tester.scrollUntilVisible(
        find.text('Операція 120'),
        500,
        scrollable: listScrollable,
      );
      await tester.pumpAndSettle();
      expect(
        [for (final r in listCalls()) r.queryParameters['cursor']],
        [null, '50', '100'],
      );
      expect(find.byKey(operationsEmptyKey), findsNothing);
    });

    testWidgets('filters live in one row and a bottom sheet', (tester) async {
      await pumpAt(tester, operationsPath);
      expect(find.text('Усі операції · Фільтри'), findsOneWidget);
      await tapInHeader(tester, operationsFilterKey);
      await pickDropdown(tester, filterAccountKey, 'Monobank');
      await pickDropdown(tester, filterKindKey, 'Витрата');
      await tapKey(tester, filterApplyKey);
      final query = listCalls().last.queryParameters;
      expect(query['account_id'], monoId);
      expect(query['kind'], 'expense');
      expect(find.text('2 фільтри'), findsOneWidget);
      expect(find.text('Сільпо'), findsOneWidget);
      expect(find.text('Операція 1'), findsNothing);

      await tapInHeader(tester, operationsFilterKey);
      await tapKey(tester, filterResetKey);
      await tapKey(tester, filterApplyKey);
      expect(listCalls().last.queryParameters.containsKey('account_id'), false);
      expect(find.text('Операція 1'), findsOneWidget);
    });

    testWidgets('the selected profile is the list context', (tester) async {
      await pumpAt(
        tester,
        operationsPath,
        choices: MemoryProfileChoiceStore(fopId),
      );
      expect(listCalls().last.queryParameters['profile_id'], fopId);
      expect(find.byKey(operationsEmptyKey), findsOneWidget);
    });

    testWidgets('a failed page shows the error and retries', (tester) async {
      final respond = server.adapter.respond;
      server.adapter.respond = (o) => o.path == '/v1/transactions'
          ? problem(400, 'request.invalid')(o)
          : respond(o);
      await pumpAt(tester, operationsPath);
      expect(find.byKey(operationsRetryKey), findsOneWidget);
      server.adapter.respond = respond;
      await tapKey(tester, operationsRetryKey);
      expect(find.text('Операція 1'), findsOneWidget);
    });
  });

  group('operation detail (DOM-12, DOM-15)', () {
    testWidgets('a manual operation: its fields, edit and delete', (
      tester,
    ) async {
      await pumpAt(tester, operationsPath);
      await tapText(tester, 'Операція 2');
      expect(find.byType(OperationScreen), findsOneWidget);
      final amount = tester.widget<Text>(find.byKey(operationAmountKey));
      expect(amount.data, '-2.00 UAH');
      expect(find.text('Готівка'), findsOneWidget);
      expect(find.text('Продукти · вибрано вручну'), findsOneWidget);
      expect(find.text('Ручне введення'), findsOneWidget);
      expect(find.byKey(operationEditKey), findsOneWidget);

      await tapKey(tester, operationDeleteKey);
      await tapKey(tester, confirmDialogOkKey);
      final delete = server
          .to('DELETE', '/v1/transactions/${operationId(2)}')
          .single;
      expect(delete.headers['Idempotency-Key'], isNotNull);
      expect(find.byType(OperationScreen), findsNothing);
      expect(find.text('Операція 2'), findsNothing);
    });

    testWidgets('editing a manual operation sends the typed decimal string', (
      tester,
    ) async {
      await pumpAt(tester, operationsPath);
      await tapText(tester, 'Операція 2');
      await tapKey(tester, operationEditKey);
      await enter(tester, operationAmountFieldKey, '250,75');
      await tapKey(tester, operationSubmitKey);
      final patch = server
          .to('PATCH', '/v1/transactions/${operationId(2)}')
          .single;
      expect(patch.headers['If-Match'], '"1"');
      expect(bodyOf(patch)['amount'], '250.75');
      expect(bodyOf(patch)['kind'], 'expense');
      expect(bodyOf(patch).containsKey('occurred_at'), isFalse);
      expect(find.text('-250.75 UAH'), findsOneWidget);
    });

    testWidgets('a connector operation: no edit, category and note change', (
      tester,
    ) async {
      await pumpAt(tester, operationsPath);
      await tapText(tester, 'Сільпо');
      expect(find.byKey(operationEditKey), findsNothing);
      expect(find.byKey(operationDeleteKey), findsNothing);
      expect(find.text('monobank'), findsOneWidget);
      expect(
        find.textContaining('Суму операції з підключення'),
        findsOneWidget,
      );

      await tapKey(tester, operationCategoryKey);
      await tapKey(tester, categoryChoiceKey(cafeId));
      final patch = server
          .to('PATCH', '/v1/transactions/$monoOperationId')
          .single;
      expect(patch.headers['If-Match'], '"1"');
      expect(bodyOf(patch), {'category_id': cafeId});
      expect(find.text('Кафе · вибрано вручну'), findsOneWidget);

      await tapKey(tester, operationNoteKey);
      await enter(tester, operationNoteFieldKey, 'обід');
      await tapKey(tester, formDialogSubmitKey);
      final note = server.to('PATCH', '/v1/transactions/$monoOperationId').last;
      expect(note.headers['If-Match'], '"2"');
      expect(bodyOf(note), {'note': 'обід'});
      expect(find.text('обід'), findsOneWidget);
    });

    testWidgets('a manual transfer: no edit or delete, the note changes', (
      tester,
    ) async {
      server.operations.firstWhere((o) => o['id'] == operationId(2))['kind'] =
          'transfer';
      await pumpAt(tester, operationsPath);
      await tapText(tester, 'Операція 2');
      expect(find.byType(OperationScreen), findsOneWidget);
      expect(find.byKey(operationEditKey), findsNothing);
      expect(find.byKey(operationDeleteKey), findsNothing);

      await tapKey(tester, operationNoteKey);
      await enter(tester, operationNoteFieldKey, 'між рахунками');
      await tapKey(tester, formDialogSubmitKey);
      final note = server
          .to('PATCH', '/v1/transactions/${operationId(2)}')
          .single;
      expect(bodyOf(note), {'note': 'між рахунками'});
      expect(find.text('між рахунками'), findsOneWidget);
    });

    testWidgets('after a 412 the next try goes against the new version', (
      tester,
    ) async {
      await pumpAt(tester, operationsPath);
      await tapText(tester, 'Сільпо');
      server.versions[monoOperationId] = 2;
      await tapKey(tester, operationNoteKey);
      await enter(tester, operationNoteFieldKey, 'обід');
      await tapKey(tester, formDialogSubmitKey);
      expect(find.textContaining('Дані змінено'), findsOneWidget);
      await tapKey(tester, formDialogSubmitKey);
      final tries = server.to('PATCH', '/v1/transactions/$monoOperationId');
      expect([for (final r in tries) r.headers['If-Match']], ['"1"', '"2"']);
      expect(find.text('обід'), findsOneWidget);
    });

    testWidgets('wide windows show the list and the detail side by side', (
      tester,
    ) async {
      await pumpAt(tester, operationsPath, size: const Size(1280, 800));
      expect(find.text('Виберіть операцію'), findsOneWidget);
      await tapText(tester, 'Операція 2');
      expect(find.byKey(operationsMasterKey), findsOneWidget);
      expect(find.byKey(operationDetailKey), findsOneWidget);
      expect(find.byType(OperationScreen), findsNothing);
      expect(find.byKey(operationEditKey), findsOneWidget);
    });
  });

  group('manual operation create (DOM-15, DOM-16, API-20)', () {
    testWidgets('typed decimal string, account currency, key kept on retry', (
      tester,
    ) async {
      server.failNextCreate = true;
      await pumpAt(tester, operationsPath);
      await tapInHeader(tester, operationCreateKey);
      expect(find.text('UAH'), findsOneWidget);
      await enter(tester, operationAmountFieldKey, '120,50');
      await enter(tester, operationDescriptionFieldKey, 'Кава');
      await tapKey(tester, operationSubmitKey);
      final posts = server.to('POST', '/v1/transactions');
      expect(posts, hasLength(2));
      final keys = {for (final r in posts) r.headers['Idempotency-Key']};
      expect(keys, hasLength(1));
      expect(keys.single, isNotNull);
      final body = bodyOf(posts.last);
      expect(body['account_id'], cashId);
      expect(body['kind'], 'expense');
      expect(body['amount'], '120.50');
      expect(body['description'], 'Кава');
      expect(body.containsKey('category_id'), isFalse);
      expect(find.byKey(operationSubmitKey), findsNothing);
      expect(find.text('Кава'), findsOneWidget);
    });

    testWidgets('a repeat of the same request reuses its key', (tester) async {
      await pumpAt(tester, operationsPath);
      await tapInHeader(tester, operationCreateKey);
      await enter(tester, operationAmountFieldKey, '10');
      final respond = server.adapter.respond;
      server.adapter.respond = problem(422, 'request.unprocessable');
      await tapKey(tester, operationSubmitKey);
      await tapKey(tester, operationSubmitKey);
      await enter(tester, operationAmountFieldKey, '11');
      server.adapter.respond = respond;
      await tapKey(tester, operationSubmitKey);
      final keys = [
        for (final r in server.adapter.requests)
          if (r.method == 'POST' && r.path == '/v1/transactions')
            r.headers['Idempotency-Key'],
      ];
      expect(keys, hasLength(3));
      expect(keys[0], keys[1]);
      expect(keys[2], isNot(keys[0]));
    });

    testWidgets('a kind change drops a category that no longer fits', (
      tester,
    ) async {
      await pumpAt(tester, operationsPath);
      await tapInHeader(tester, operationCreateKey);
      await enter(tester, operationAmountFieldKey, '10');
      await pickDropdown(tester, operationCategoryFieldKey, 'Продукти');
      await pickDropdown(tester, operationKindFieldKey, 'Дохід');
      await tapKey(tester, operationSubmitKey);
      final body = bodyOf(server.to('POST', '/v1/transactions').single);
      expect(body['kind'], 'income');
      expect(body.containsKey('category_id'), isFalse);
    });

    testWidgets('a kindless category stays across a kind change', (
      tester,
    ) async {
      await pumpAt(tester, operationsPath);
      await tapInHeader(tester, operationCreateKey);
      await enter(tester, operationAmountFieldKey, '10');
      await pickDropdown(tester, operationCategoryFieldKey, 'Неразобране');
      await pickDropdown(tester, operationKindFieldKey, 'Дохід');
      await tapKey(tester, operationSubmitKey);
      final body = bodyOf(server.to('POST', '/v1/transactions').single);
      expect(body['category_id'], uncategorisedId);
    });

    testWidgets('an account of another profile drops the category', (
      tester,
    ) async {
      server.accounts.add({
        ...server.accounts.first,
        'id': 'acc-fop-cash',
        'profile_id': fopId,
        'name': 'Каса ФОП',
      });
      await pumpAt(tester, operationsPath);
      await tapInHeader(tester, operationCreateKey);
      await enter(tester, operationAmountFieldKey, '10');
      await pickDropdown(tester, operationCategoryFieldKey, 'Продукти');
      await pickDropdown(tester, operationAccountFieldKey, 'Каса ФОП');
      await tapKey(tester, operationSubmitKey);
      final body = bodyOf(server.to('POST', '/v1/transactions').single);
      expect(body['account_id'], 'acc-fop-cash');
      expect(body.containsKey('category_id'), isFalse);
    });

    testWidgets('a wrong amount stays in the form', (tester) async {
      await pumpAt(tester, operationsPath);
      await tapInHeader(tester, operationCreateKey);
      await enter(tester, operationAmountFieldKey, '-5');
      await tapKey(tester, operationSubmitKey);
      expect(find.text('Додатне число, наприклад 120.50'), findsOneWidget);
      expect(server.to('POST', '/v1/transactions'), isEmpty);
    });
  });

  group('Ще → Категорії та правила (DOM-30…DOM-32)', () {
    testWidgets('the entry opens the trees of every profile', (tester) async {
      await pumpAt(tester, morePath);
      await tapText(tester, 'Категорії та правила');
      expect(find.byType(CategoriesScreen), findsOneWidget);
      expect(find.text('Категорії: Особистий'), findsOneWidget);
      expect(find.byKey(categoryTileKey(foodId)), findsOneWidget);
      expect(find.byKey(categoryTileKey(cafeId)), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Виручка'), 300);
      expect(find.text('Виручка'), findsOneWidget);
    });

    testWidgets('create, rename and delete a user category', (tester) async {
      await pumpAt(tester, categoriesPath);
      await tapKey(tester, categoryCreateKey(personalId));
      await enter(tester, categoryNameFieldKey, 'Транспорт');
      await tapKey(tester, categorySubmitKey);
      final post = server.to('POST', '/v1/categories').single;
      expect(bodyOf(post), {
        'profile_id': personalId,
        'kind': 'expense',
        'name': 'Транспорт',
      });
      expect(find.text('Транспорт'), findsOneWidget);

      await tapKey(tester, categoryMenuKey(cafeId));
      await tapKey(tester, categoryRenameKey);
      await enter(tester, categoryNameFieldKey, 'Ресторани');
      await tapKey(tester, formDialogSubmitKey);
      final patch = server.to('PATCH', '/v1/categories/$cafeId').single;
      expect(patch.headers['If-Match'], '"1"');
      expect(bodyOf(patch), {'name': 'Ресторани'});
      expect(find.text('Ресторани'), findsOneWidget);

      await tapKey(tester, categoryMenuKey(cafeId));
      await tapKey(tester, categoryDeleteKey);
      await tapKey(tester, confirmDialogOkKey);
      expect(server.to('DELETE', '/v1/categories/$cafeId'), hasLength(1));
      expect(find.text('Ресторани'), findsNothing);
    });

    testWidgets('a subcategory takes its parent; refusals show server texts', (
      tester,
    ) async {
      await pumpAt(tester, categoriesPath);
      expect(find.byKey(categoryDeleteKey), findsNothing);
      await tapKey(tester, categoryMenuKey(foodId));
      expect(find.byKey(categoryRenameKey), findsNothing);
      await tapKey(tester, categoryAddChildKey);
      expect(find.byKey(categoryKindFieldKey), findsNothing);
      await enter(tester, categoryNameFieldKey, 'Овочі');
      await tapKey(tester, categorySubmitKey);
      final post = server.to('POST', '/v1/categories').single;
      expect(bodyOf(post), {
        'profile_id': personalId,
        'parent_id': foodId,
        'name': 'Овочі',
      });

      server.categories.firstWhere((c) => c['id'] == cafeId)['system'] = true;
      await tapKey(tester, categoryMenuKey(cafeId));
      await tapKey(tester, categoryDeleteKey);
      await tapKey(tester, confirmDialogOkKey);
      expect(find.text('Системну категорію не можна змінити'), findsOneWidget);
    });

    testWidgets('rules: list, create, edit, apply to past with the count', (
      tester,
    ) async {
      await pumpAt(tester, categoriesPath);
      expect(find.text('контрагент «Сільпо» · пріоритет 100'), findsOneWidget);

      await tapKey(tester, ruleMenuKey(ruleId));
      await tapKey(tester, ruleApplyKey);
      expect(
        server.to('POST', '/v1/category-rules/$ruleId/apply'),
        hasLength(1),
      );
      expect(find.text('Змінено 1 операцію'), findsOneWidget);

      await tapKey(tester, ruleMenuKey(ruleId));
      await tapKey(tester, ruleEditKey);
      await enter(tester, ruleDescriptionFieldKey, 'АТБ');
      await enter(tester, rulePriorityFieldKey, '5');
      await tapKey(tester, ruleSubmitKey);
      final patch = server.to('PATCH', '/v1/category-rules/$ruleId').single;
      expect(patch.headers['If-Match'], '"1"');
      expect(bodyOf(patch), {
        'category_id': foodId,
        'match': {'counterparty': 'Сільпо', 'description': 'АТБ'},
        'priority': 5,
      });

      await tapKey(tester, ruleCreateKey(personalId));
      await pickDropdown(tester, ruleCategoryFieldKey, '  Кафе');
      await tapKey(tester, ruleSubmitKey);
      expect(find.text('Вкажіть хоча б одну умову'), findsOneWidget);
      await enter(tester, ruleMccFieldKey, '5812');
      await enter(tester, rulePriorityFieldKey, '10');
      await tapKey(tester, ruleSubmitKey);
      final post = server.to('POST', '/v1/category-rules').single;
      expect(bodyOf(post), {
        'profile_id': personalId,
        'category_id': cafeId,
        'match': {'mcc': '5812'},
        'priority': 10,
      });
      expect(find.text('MCC 5812 · пріоритет 10'), findsOneWidget);
    });
  });

  group('strings and semantics (CLI-40)', () {
    for (final (lang, filters, title) in [
      ('uk', 'Усі операції · Фільтри', 'Категорії: Особистий'),
      ('ru', 'Все операции · Фильтры', 'Категории: Особистий'),
      ('en', 'All operations · Filters', 'Categories: Особистий'),
    ]) {
      testWidgets('$lang: list and detail are labelled', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpAt(
          tester,
          operationsPath,
          locales: [Locale(lang)],
          size: const Size(1280, 800),
        );
        expect(find.text(filters), findsOneWidget);
        await tapText(tester, 'Сільпо');
        expect(find.byKey(operationDetailKey), findsOneWidget);
        expect(unlabelledInteractiveNodes(tester), isEmpty);
        semantics.dispose();
      });

      testWidgets('$lang: categories and rules are labelled', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpAt(tester, categoriesPath, locales: [Locale(lang)]);
        expect(find.text(title), findsOneWidget);
        expect(unlabelledInteractiveNodes(tester), isEmpty);
        semantics.dispose();
      });
    }
  });
}
