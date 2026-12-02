// Profiles and manual accounts (CLI-11, CLI-12, CLI-13, CLI-1, DOM-1…DOM-6,
// DOM-20…DOM-22, MON-4): the switcher with real data remembered across
// restarts, Ще → Профілі with regimes and accounts, master-detail on wide
// windows.
import 'package:dio/dio.dart' show RequestOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:fynona/finance/finance.dart';
import 'package:fynona_api/fynona_api.dart' show WireDecimal;
import 'package:fynona/screens/account/account_widgets.dart';
import 'package:fynona/screens/account/subscription_screen.dart';
import 'package:fynona/screens/more_screen.dart' show moreEntryKey;
import 'package:fynona/screens/profiles/profile_dialogs.dart';
import 'package:fynona/screens/profiles/profile_labels.dart'
    show balanceDifference;
import 'package:fynona/screens/profiles/profiles_screen.dart';
import 'package:fynona/shell/profile_switcher.dart';
import 'package:fynona/shell/router.dart';
import 'package:material_ui/material_ui.dart';

import 'semantics_test.dart' show unlabelledInteractiveNodes;
import 'support/api_fakes.dart';
import 'support/auth_fakes.dart';
import 'support/finance_fakes.dart';
import 'support/harness.dart';

late FakeFinanceServer server;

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

Future<void> enter(WidgetTester tester, Key key, String text) async {
  await tester.enterText(find.byKey(key), text);
  await tester.pump();
}

Map<String, Object?> bodyOf(RequestOptions r) => FakeAuthServer.bodyOf(r);

Finder inSwitcher(String text) => find.descendant(
  of: find.byType(ProfileSwitcher),
  matching: find.text(text),
);

Future<void> pickDropdown(WidgetTester tester, Key key, String item) async {
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.text(item).last);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => server = FakeFinanceServer());

  group('profile switcher (CLI-11)', () {
    testWidgets('lists «Усі профілі» and the non-archived profiles', (
      tester,
    ) async {
      await pumpAt(tester, overviewPath);
      expect(inSwitcher('Усі профілі'), findsOneWidget);
      await tester.tap(find.byType(ProfileSwitcher));
      await tester.pumpAndSettle();
      expect(find.byKey(profileOptionKey(null)), findsOneWidget);
      expect(find.byKey(profileOptionKey(personalId)), findsOneWidget);
      expect(find.byKey(profileOptionKey(fopId)), findsOneWidget);
      expect(find.byKey(profileOptionKey(archivedId)), findsNothing);
    });

    testWidgets('the choice is remembered across restarts', (tester) async {
      final choices = MemoryProfileChoiceStore();
      await pumpAt(tester, overviewPath, choices: choices);
      await tester.tap(find.byType(ProfileSwitcher));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(profileOptionKey(fopId)));
      await tester.pumpAndSettle();
      expect(inSwitcher('ФОП Олена'), findsOneWidget);
      expect(await choices.read(), fopId);

      // A new run: a fresh app over the same store.
      await tester.pumpWidget(const SizedBox());
      await pumpAt(tester, analyticsPath, choices: choices);
      expect(inSwitcher('ФОП Олена'), findsOneWidget);
    });

    testWidgets('a remembered profile that is archived shows «Усі профілі»', (
      tester,
    ) async {
      await pumpAt(
        tester,
        overviewPath,
        choices: MemoryProfileChoiceStore(archivedId),
      );
      expect(inSwitcher('Усі профілі'), findsOneWidget);
    });
  });

  group('Ще → Профілі (CLI-12)', () {
    testWidgets('lists every profile, the archived one marked', (tester) async {
      await pumpAt(tester, morePath);
      await tapKey(tester, moreEntryKey(profilesPath));
      expect(find.byKey(profileTileKey(personalId)), findsOneWidget);
      expect(find.byKey(profileTileKey(fopId)), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(profileTileKey(archivedId)),
          matching: find.textContaining('В архіві'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('creates a profile from a template and a name', (tester) async {
      await pumpAt(tester, profilesPath);
      await tapKey(tester, profileCreateKey);
      await pickDropdown(tester, profileTemplateFieldKey, 'ТОВ');
      await enter(tester, profileNameFieldKey, 'ТОВ Ромашка');
      await tapKey(tester, editorSubmitKey);
      final post = server.to('POST', '/v1/profiles').single;
      expect(bodyOf(post), {
        'template': 'tov',
        'name': 'ТОВ Ромашка',
        'residency': 'UA',
      });
      expect(post.headers['Idempotency-Key'], isNotNull);
      // Compact: the new profile opens on its own screen.
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text('ТОВ Ромашка'), findsWidgets);
    });

    testWidgets('402 entitlement.exceeded shows the plan offer (MON-4)', (
      tester,
    ) async {
      server.profilesMax = 3;
      await pumpAt(tester, profilesPath);
      await tapKey(tester, profileCreateKey);
      await enter(tester, profileNameFieldKey, 'Ще один');
      await tapKey(tester, editorSubmitKey);
      expect(find.byKey(planOfferKey), findsOneWidget);
      expect(find.text('Ліміт вашого тарифу вичерпано'), findsOneWidget);
    });

    testWidgets('renames against the read version and archives', (
      tester,
    ) async {
      await pumpAt(tester, profilePath(personalId));
      await tapKey(tester, profileRenameKey);
      await enter(tester, profileNameFieldKey, 'Сім’я');
      await tapKey(tester, formDialogSubmitKey);
      final rename = server.to('PATCH', '/v1/profiles/$personalId').single;
      expect(rename.headers['If-Match'], '"1"');
      expect(bodyOf(rename), {'name': 'Сім’я'});
      expect(find.text('Сім’я'), findsWidgets);

      await tapKey(tester, profileArchiveKey);
      final archive = server.to('PATCH', '/v1/profiles/$personalId').last;
      expect(archive.headers['If-Match'], '"2"');
      expect(bodyOf(archive), {'archived': true});
      expect(find.text('Повернути з архіву'), findsOneWidget);

      await tapKey(tester, profileArchiveKey);
      expect(bodyOf(server.to('PATCH', '/v1/profiles/$personalId').last), {
        'archived': false,
      });
    });

    testWidgets('a changed profile (412) says so; a second Save succeeds', (
      tester,
    ) async {
      await pumpAt(tester, profilePath(personalId));
      await tapKey(tester, profileRenameKey);
      await enter(tester, profileNameFieldKey, 'Сім’я');
      server.changedElsewhere.add(personalId);
      await tapKey(tester, formDialogSubmitKey);
      expect(find.textContaining('змінено в іншому місці'), findsOneWidget);

      await tapKey(tester, formDialogSubmitKey);
      final patches = server.to('PATCH', '/v1/profiles/$personalId');
      expect([for (final p in patches) p.headers['If-Match']], ['"1"', '"2"']);
      expect(find.byKey(formDialogSubmitKey), findsNothing);
      expect(find.text('Сім’я'), findsWidgets);
    });

    testWidgets('deletes only after confirmation', (tester) async {
      await pumpAt(tester, profilePath(fopId));
      await tapKey(tester, profileDeleteKey);
      await tester.tap(find.text('Скасувати'));
      await tester.pumpAndSettle();
      expect(server.to('DELETE', '/v1/profiles/$fopId'), isEmpty);

      await tapKey(tester, profileDeleteKey);
      await tapKey(tester, confirmDialogOkKey);
      final delete = server.to('DELETE', '/v1/profiles/$fopId').single;
      expect(delete.headers['Idempotency-Key'], isNotNull);
      expect(find.byType(ProfilesScreen), findsOneWidget);
      expect(find.byKey(profileTileKey(fopId)), findsNothing);
    });
  });

  group('regime history (DOM-3)', () {
    testWidgets('shows the intervals of a fop profile', (tester) async {
      await pumpAt(tester, profilePath(fopId));
      expect(find.text('ФОП, 3 група'), findsOneWidget);
      expect(find.textContaining('без ПДВ'), findsOneWidget);
    });

    testWidgets('changes the regime from a date with the VAT attribute', (
      tester,
    ) async {
      await pumpAt(tester, profilePath(fopId));
      await tapKey(tester, regimeChangeKey);
      await pickDropdown(tester, regimeFieldKey, 'ФОП, загальна система');
      await tester.tap(find.byKey(regimeVatKey));
      await tester.pump();
      await enter(tester, regimeFromKey, '2026-07-01');
      await tapKey(tester, editorSubmitKey);
      final post = server.to('POST', '/v1/profiles/$fopId/regimes').single;
      expect(bodyOf(post), {
        'regime': 'fop_general',
        'vat_payer': true,
        'effective_from': '2026-07-01',
      });
      expect(find.text('ФОП, загальна система'), findsOneWidget);
      expect(find.textContaining('платник ПДВ'), findsOneWidget);
    });

    testWidgets('the server refusal is shown with its text', (tester) async {
      await pumpAt(tester, profilePath(fopId));
      await tapKey(tester, regimeChangeKey);
      await enter(tester, regimeFromKey, '2025-12-01');
      await tapKey(tester, editorSubmitKey);
      expect(
        find.text('Дата має бути пізніше початку чинного режиму'),
        findsOneWidget,
      );
    });

    testWidgets('a date that is not a date is not sent', (tester) async {
      await pumpAt(tester, profilePath(fopId));
      await tapKey(tester, regimeChangeKey);
      await enter(tester, regimeFromKey, '01.07.2026');
      await tapKey(tester, editorSubmitKey);
      expect(find.text('Дата у форматі РРРР-ММ-ДД'), findsOneWidget);
      expect(server.to('POST', '/v1/profiles/$fopId/regimes'), isEmpty);
    });

    testWidgets('a personal profile has no regime section', (tester) async {
      await pumpAt(tester, profilePath(personalId));
      expect(find.byKey(regimeChangeKey), findsNothing);
      expect(server.to('GET', '/v1/profiles/$personalId/regimes'), isEmpty);
    });
  });

  group('accounts (DOM-20…DOM-22, CLI-1)', () {
    testWidgets('balances are shown exactly as the server formats them', (
      tester,
    ) async {
      await pumpAt(tester, profilePath(personalId));
      expect(
        tester.widget<Text>(find.byKey(balanceKey(cashId))).data,
        '-1250.50 UAH',
      );
      expect(
        tester.widget<Text>(find.byKey(balanceLineKey(cardId, 'UAH'))).data,
        '1000000.07 UAH',
      );
      expect(
        tester.widget<Text>(find.byKey(balanceLineKey(cardId, 'USD'))).data,
        '12.30 USD',
      );
      final list = server.to('GET', '/v1/accounts').single;
      expect(list.queryParameters['profile_id'], personalId);
    });

    testWidgets('a single-currency account reads as one balance, as before', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpAt(tester, profilePath(personalId));
      final balance = find.byKey(balanceKey(cashId));
      expect(tester.widget(balance), isA<Text>());
      expect(find.byKey(balanceLineKey(cashId, 'UAH')), findsNothing);
      // The tile reads its name, kind and the one balance, as before.
      expect(
        tester.getSemantics(find.byKey(accountTileKey(cashId))).label,
        'Готівка\nГотівка\nЗалишок: -1250.50 UAH',
      );
      semantics.dispose();
    });

    testWidgets('a multi-currency account has one labelled balance each, '
        'the primary currency first', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpAt(tester, profilePath(personalId));
      final uah = find.byKey(balanceLineKey(cardId, 'UAH'));
      final usd = find.byKey(balanceLineKey(cardId, 'USD'));
      expect(tester.getRect(uah).top, lessThan(tester.getRect(usd).top));
      expect(
        tester.getSemantics(find.byKey(accountTileKey(cardId))).label,
        'Картка\nКартка\nЗалишок: 1000000.07 UAH\nЗалишок: 12.30 USD',
      );
      semantics.dispose();
    });

    testWidgets('a connected account shows what the bank reported and the '
        'difference per currency', (tester) async {
      server.accounts.add({
        'id': 'acc-conn',
        'profile_id': personalId,
        'kind': 'bank',
        'currency': 'UAH',
        'commodities': ['UAH', 'USD'],
        'source': 'connection',
        'name': 'Wise',
        'archived': false,
        'created_at': '2026-11-27T12:00:00Z',
        'balances': [
          {
            'commodity': 'UAH',
            'amount': '100.00',
            'reported': '100.50',
            'reported_at': '2026-11-30T08:00:00Z',
          },
          {'commodity': 'USD', 'amount': '20.00', 'reported': '20.00'},
        ],
      });
      server.balances['acc-conn'] = [
        {'amount': '100.00', 'currency': 'UAH'},
        {'amount': '20.00', 'currency': 'USD'},
      ];
      await pumpAt(tester, profilePath(personalId));
      expect(
        tester.widget<Text>(find.byKey(reportedKey('acc-conn', 'UAH'))).data,
        'Банк: 100.50 UAH · різниця -0.50 UAH',
      );
      expect(
        tester.widget<Text>(find.byKey(reportedKey('acc-conn', 'USD'))).data,
        'Банк: 20.00 USD · різниця 0.00 USD',
      );
      // A manual account has nothing reported.
      expect(find.byKey(reportedKey(cardId, 'UAH')), findsNothing);

      await tapKey(tester, accountMenuKey('acc-conn'));
      expect(find.byKey(accountCurrenciesKey), findsNothing);
      expect(find.byKey(accountExchangeKey), findsNothing);
    });

    testWidgets('a same-day provisional trade makes no difference and is '
        'shown apart', (tester) async {
      final semantics = tester.ensureSemantics();
      server.accounts.add({
        'id': 'acc-ibkr',
        'profile_id': personalId,
        'kind': 'broker_cash',
        'currency': 'USD',
        'source': 'connection',
        'name': 'U1234567',
        'archived': false,
        'created_at': '2026-11-27T12:00:00Z',
        'balances': [
          {
            'commodity': 'USD',
            'amount': '826.50',
            'reported': '1000.00',
            'reported_at': '2026-12-01T22:00:00Z',
            'provisional': '-173.50',
          },
        ],
      });
      server.balances['acc-ibkr'] = [
        {'amount': '826.50', 'currency': 'USD'},
      ];
      await pumpAt(tester, profilePath(personalId));
      expect(
        tester.widget<Text>(find.byKey(reportedKey('acc-ibkr', 'USD'))).data,
        'Банк: 1000.00 USD · різниця 0.00 USD',
      );
      final provisional = find.byKey(provisionalBalanceKey('acc-ibkr', 'USD'));
      expect(
        tester.widget<Text>(provisional).data,
        startsWith(
          'Попередні угоди: -173.50 USD — їх підтвердить наступна '
          'щоденна виписка',
        ),
      );
      expect(
        tester.getSemantics(find.byKey(accountTileKey('acc-ibkr'))).label,
        contains('Попередні угоди: -173.50 USD'),
      );
      semantics.dispose();
    });

    test('the reconciliation difference is exact at the larger scale', () {
      String diff(String a, String b) =>
          balanceDifference(WireDecimal.parse(a), WireDecimal.parse(b));
      expect(diff('100.00', '100.50'), '-0.50');
      expect(diff('10', '0.005'), '9.995');
      expect(diff('1.5', '-1.25'), '2.75');
      expect(diff('0.00', '0.00'), '0.00');
      expect(diff('-0.01', '0.00'), '-0.01');
      expect(diff('1000000.07', '7'), '999993.07');
      // The provisional part is left out, at the largest scale.
      expect(
        balanceDifference(
          WireDecimal.parse('826.50'),
          WireDecimal.parse('1000.00'),
          WireDecimal.parse('-173.5'),
        ),
        '0.00',
      );
      expect(
        balanceDifference(
          WireDecimal.parse('10'),
          WireDecimal.parse('8'),
          WireDecimal.parse('1.005'),
        ),
        '0.995',
      );
    });

    testWidgets('creates an account in several currencies', (tester) async {
      await pumpAt(tester, profilePath(personalId));
      await tapKey(tester, accountCreateKey);
      await enter(tester, accountNameFieldKey, 'Zen');
      expect(find.byKey(accountCommodityKey('UAH')), findsNothing);
      await tapKey(tester, accountCommodityKey('EUR'));
      await tapKey(tester, accountCommodityKey('USD'));
      await tapKey(tester, editorSubmitKey);
      final post = server.to('POST', '/v1/accounts').single;
      expect(bodyOf(post), {
        'profile_id': personalId,
        'kind': 'bank',
        'currency': 'UAH',
        'commodities': ['USD', 'EUR'],
        'name': 'Zen',
      });
      expect(find.text('Zen'), findsOneWidget);
    });

    testWidgets('adds a currency to a manual account against its version', (
      tester,
    ) async {
      await pumpAt(tester, profilePath(personalId));
      await tapKey(tester, accountMenuKey(cardId));
      await tapKey(tester, accountCurrenciesKey);
      expect(find.text('Основна валюта UAH лишається завжди'), findsOneWidget);
      await tapKey(tester, accountCommodityKey('EUR'));
      await tapKey(tester, editorSubmitKey);
      final patch = server.to('PATCH', '/v1/accounts/$cardId').single;
      expect(patch.headers['If-Match'], '"1"');
      expect(bodyOf(patch), {
        'commodities': ['UAH', 'USD', 'EUR'],
      });
      expect(find.byKey(editorSubmitKey), findsNothing);
    });

    testWidgets('removing a currency with operations shows the 409 in words', (
      tester,
    ) async {
      server.commoditiesInUse[cardId] = {'USD'};
      await pumpAt(tester, profilePath(personalId));
      await tapKey(tester, accountMenuKey(cardId));
      await tapKey(tester, accountCurrenciesKey);
      // The primary currency cannot be taken out.
      await tapKey(tester, accountCommodityKey('UAH'));
      await tapKey(tester, accountCommodityKey('USD'));
      await tapKey(tester, editorSubmitKey);
      expect(bodyOf(server.to('PATCH', '/v1/accounts/$cardId').single), {
        'commodities': ['UAH'],
      });
      expect(
        find.text('Цю валюту не можна прибрати: на рахунку є операції в ній.'),
        findsOneWidget,
      );
      expect(find.byKey(editorSubmitKey), findsOneWidget);
    });

    testWidgets('exchanges two currencies inside one account', (tester) async {
      await pumpAt(tester, profilePath(personalId));
      await tapKey(tester, accountMenuKey(cashId));
      expect(find.byKey(accountExchangeKey), findsNothing);
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();

      await tapKey(tester, accountMenuKey(cardId));
      await tapKey(tester, accountExchangeKey);
      await enter(tester, exchangeFromAmountKey, '1 000,00');
      await enter(tester, exchangeToAmountKey, '24.10');
      await enter(tester, exchangeDateKey, '2026-11-30');
      await tapKey(tester, editorSubmitKey);
      final post = server.to('POST', '/v1/accounts/$cardId/exchanges').single;
      expect(post.headers['Idempotency-Key'], isNotNull);
      expect(bodyOf(post), {
        'from': {'amount': '1000.00', 'currency': 'UAH'},
        'to': {'amount': '24.10', 'currency': 'USD'},
        'occurred_at': '2026-11-30T12:00:00.000Z',
      });
      expect(find.byKey(editorSubmitKey), findsNothing);
    });

    testWidgets('an exchange the server refuses shows its text at the amount', (
      tester,
    ) async {
      await pumpAt(tester, profilePath(personalId));
      await tapKey(tester, accountMenuKey(cardId));
      await tapKey(tester, accountExchangeKey);
      await enter(tester, exchangeFromAmountKey, '100');
      await enter(tester, exchangeToAmountKey, '2.405');
      await tapKey(tester, editorSubmitKey);
      expect(server.to('POST', '/v1/accounts/$cardId/exchanges'), hasLength(1));
      final message = find.text('USD має не більше 2 знаків після коми');
      expect(message, findsOneWidget);
      expect(
        find.descendant(of: find.byKey(exchangeToAmountKey), matching: message),
        findsOneWidget,
      );
      expect(find.byKey(editorSubmitKey), findsOneWidget);

      // The same currency on both sides is caught before sending.
      await pickDropdown(tester, exchangeToCurrencyKey, 'UAH');
      await tapKey(tester, editorSubmitKey);
      expect(find.text('Оберіть дві різні валюти'), findsOneWidget);
      expect(server.to('POST', '/v1/accounts/$cardId/exchanges'), hasLength(1));
    });

    testWidgets('creates a manual account with an opening balance string', (
      tester,
    ) async {
      await pumpAt(tester, profilePath(personalId));
      await tapKey(tester, accountCreateKey);
      await pickDropdown(tester, accountKindFieldKey, 'Банківський рахунок');
      await enter(tester, accountNameFieldKey, 'Депозит');
      await enter(tester, accountCurrencyFieldKey, 'usd');
      await enter(tester, accountOpeningFieldKey, '1250,10');
      await tapKey(tester, editorSubmitKey);
      final post = server.to('POST', '/v1/accounts').single;
      expect(bodyOf(post), {
        'profile_id': personalId,
        'kind': 'bank',
        'currency': 'USD',
        'name': 'Депозит',
        'opening_balance': '1250.10',
      });
      expect(post.headers['Idempotency-Key'], isNotNull);
      expect(find.text('Депозит'), findsOneWidget);
      expect(find.text('1250.10 USD'), findsOneWidget);
    });

    testWidgets('an opening balance that is not a decimal is not sent', (
      tester,
    ) async {
      await pumpAt(tester, profilePath(personalId));
      await tapKey(tester, accountCreateKey);
      await enter(tester, accountNameFieldKey, 'Депозит');
      await enter(tester, accountOpeningFieldKey, '1e5');
      await tapKey(tester, editorSubmitKey);
      expect(find.text('Число, наприклад 1250.50'), findsOneWidget);
      expect(server.to('POST', '/v1/accounts'), isEmpty);
    });

    testWidgets('storage kinds are offered only in investment profiles', (
      tester,
    ) async {
      await pumpAt(tester, profilePath(personalId));
      await tapKey(tester, accountCreateKey);
      await tester.tap(find.byKey(accountKindFieldKey));
      await tester.pumpAndSettle();
      expect(find.text('Гаманець'), findsNothing);
      expect(find.text('Брокерський рахунок'), findsNothing);
    });

    testWidgets('renames an account against its version', (tester) async {
      await pumpAt(tester, profilePath(personalId));
      await tapKey(tester, accountMenuKey(cashId));
      await tapKey(tester, accountRenameKey);
      await enter(tester, accountNameFieldKey, 'Гаманець');
      await tapKey(tester, formDialogSubmitKey);
      final patch = server.to('PATCH', '/v1/accounts/$cashId').single;
      expect(patch.headers['If-Match'], '"1"');
      expect(bodyOf(patch), {'name': 'Гаманець'});
      expect(find.text('Гаманець'), findsOneWidget);
    });

    testWidgets('a second Save after a 412 goes against the new version', (
      tester,
    ) async {
      await pumpAt(tester, profilePath(personalId));
      await tapKey(tester, accountMenuKey(cashId));
      await tapKey(tester, accountRenameKey);
      await enter(tester, accountNameFieldKey, 'Гаманець');
      server.changedElsewhere.add(cashId);
      await tapKey(tester, formDialogSubmitKey);
      expect(find.textContaining('змінено в іншому місці'), findsOneWidget);

      await tapKey(tester, formDialogSubmitKey);
      final patches = server.to('PATCH', '/v1/accounts/$cashId');
      expect([for (final p in patches) p.headers['If-Match']], ['"1"', '"2"']);
      expect(find.byKey(formDialogSubmitKey), findsNothing);
      expect(find.text('Гаманець'), findsOneWidget);
    });

    testWidgets('deletes an account only after confirmation', (tester) async {
      await pumpAt(tester, profilePath(personalId));
      await tapKey(tester, accountMenuKey(cardId));
      await tapKey(tester, accountDeleteKey);
      expect(find.textContaining('«Картка»'), findsOneWidget);
      await tapKey(tester, confirmDialogOkKey);
      expect(server.to('DELETE', '/v1/accounts/$cardId'), hasLength(1));
      expect(find.byKey(accountTileKey(cardId)), findsNothing);
    });
  });

  group('wide windows (CLI-13)', () {
    testWidgets('list and details side by side, without a new screen', (
      tester,
    ) async {
      await pumpAt(tester, profilesPath, size: const Size(1280, 800));
      expect(find.byKey(profilesMasterKey), findsOneWidget);
      expect(find.text('Оберіть профіль зі списку'), findsOneWidget);
      await tapKey(tester, profileTileKey(fopId));
      expect(find.byType(ProfileScreen), findsNothing);
      expect(find.byKey(profileDetailKey), findsOneWidget);
      expect(find.text('ФОП, 3 група'), findsOneWidget);
      expect(find.byKey(profileTileKey(personalId)), findsOneWidget);
    });

    testWidgets('balances per currency and the account dialogs in the detail '
        'pane are labelled', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpAt(tester, profilesPath, size: const Size(1280, 800));
      await tapKey(tester, profileTileKey(personalId));
      expect(
        find.descendant(
          of: find.byKey(profileDetailKey),
          matching: find.byKey(balanceLineKey(cardId, 'USD')),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('\nЗалишок: 12.30 USD')),
        findsOneWidget,
      );
      await tapKey(tester, accountMenuKey(cardId));
      await tapKey(tester, accountExchangeKey);
      expect(unlabelledInteractiveNodes(tester), isEmpty);
      await tester.tap(find.text('Скасувати'));
      await tester.pumpAndSettle();
      await tapKey(tester, accountMenuKey(cardId));
      await tapKey(tester, accountCurrenciesKey);
      expect(unlabelledInteractiveNodes(tester), isEmpty);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });
  });

  group('strings and semantics (CLI-40)', () {
    for (final (lang, title, accounts) in [
      ('uk', 'Профілі', 'Рахунки'),
      ('ru', 'Профили', 'Счета'),
      ('en', 'Profiles', 'Accounts'),
    ]) {
      testWidgets('profiles in $lang', (tester) async {
        final semantics = tester.ensureSemantics();
        await pumpAt(
          tester,
          profilesPath,
          locales: [Locale(lang)],
          size: const Size(1280, 800),
        );
        await tapKey(tester, profileTileKey(personalId));
        expect(find.text(title), findsWidgets);
        expect(find.text(accounts), findsOneWidget);
        expect(unlabelledInteractiveNodes(tester), isEmpty);
        semantics.dispose();
      });
    }
  });
}
