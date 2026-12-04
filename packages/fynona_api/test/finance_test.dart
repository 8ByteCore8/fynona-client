import 'dart:convert';

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

import 'support/fakes.dart';

const _profileId = '0193a1b2-0000-7000-8000-0000000000b1';
const _accountId = '0193a1b2-0000-7000-8000-0000000000c1';

const _profile = <String, Object?>{
  'id': _profileId,
  'template': 'fop',
  'name': 'ФОП',
  'residency': 'UA',
  'base_currency': 'UAH',
  'archived': false,
  'created_at': '2026-11-27T12:00:00Z',
};

const _account = <String, Object?>{
  'id': _accountId,
  'profile_id': _profileId,
  'kind': 'cash',
  'currency': 'UAH',
  'commodities': ['UAH'],
  'balances': [
    {'commodity': 'UAH', 'amount': '-1250.50', 'difference': null},
  ],
  'source': 'manual',
  'name': 'Готівка',
  'archived': false,
  'created_at': '2026-11-27T12:00:00Z',
};

void main() {
  group('profile and account calls with versions (API-23)', () {
    test('getFinanceProfile returns the profile and its ETag', () async {
      final adapter = FakeAdapter([
        status(200, json: _profile, headers: {'ETag': '"2"'}),
      ]);
      final t = fakeTransport(adapter);
      final profile = await t.transport.getFinanceProfile(_profileId);
      expect(profile.value.template, ProfileTemplate.fop);
      expect(profile.etag, '"2"');
      expect(adapter.requests.single.path, '/v1/profiles/$_profileId');
    });

    test('updateFinanceProfile sends If-Match, a key and the change', () async {
      final adapter = FakeAdapter([
        status(
          200,
          json: {..._profile, 'archived': true},
          headers: {'ETag': '"3"'},
        ),
      ]);
      final t = fakeTransport(adapter);
      final updated = await t.transport.updateFinanceProfile(
        _profileId,
        const FinanceProfileUpdate(archived: true),
        etag: '"2"',
      );
      final request = adapter.requests.single;
      expect(request.method, 'PATCH');
      expect(request.headers['If-Match'], '"2"');
      expect(request.headers['Idempotency-Key'], isNotNull);
      expect(jsonDecode(request.body!), {'archived': true});
      expect(updated.value.archived, isTrue);
      expect(updated.etag, '"3"');
    });

    test('updateMoneyAccount renames against the read version', () async {
      final adapter = FakeAdapter([
        status(200, json: _account, headers: {'ETag': '"1"'}),
        status(
          200,
          json: {..._account, 'name': 'Гаманець'},
          headers: {'ETag': '"2"'},
        ),
      ]);
      final t = fakeTransport(adapter);
      final read = await t.transport.getMoneyAccount(_accountId);
      final updated = await t.transport.updateMoneyAccount(
        _accountId,
        const AccountUpdate(name: 'Гаманець'),
        etag: read.etag,
      );
      final patch = adapter.requests.last;
      expect(patch.path, '/v1/accounts/$_accountId');
      expect(patch.headers['If-Match'], '"1"');
      expect(patch.headers['Idempotency-Key'], isNotNull);
      expect(updated.value.name, 'Гаманець');
    });

    test('a commodity set change sends the whole set; balances per '
        'commodity keep the server strings', () async {
      final adapter = FakeAdapter([
        status(
          200,
          json: {
            ..._account,
            'commodities': ['UAH', 'USD'],
            'balances': [
              {
                'commodity': 'UAH',
                'amount': '-1250.50',
                'reported': '-1250.5',
                'reported_at': '2026-11-30T08:00:00Z',
                'difference': '0.00',
              },
              {'commodity': 'USD', 'amount': '0.00', 'difference': null},
            ],
          },
          headers: {'ETag': '"2"'},
        ),
      ]);
      final t = fakeTransport(adapter);
      final updated = await t.transport.updateMoneyAccount(
        _accountId,
        const AccountUpdate(commodities: ['UAH', 'USD']),
        etag: '"1"',
      );
      expect(jsonDecode(adapter.requests.single.body!), {
        'commodities': ['UAH', 'USD'],
      });
      final balances = updated.value.balances;
      expect([for (final b in balances) b.commodity], ['UAH', 'USD']);
      expect('${balances.first.amount}', '-1250.50');
      expect('${balances.first.reported}', '-1250.5');
      expect('${balances.first.difference}', '0.00');
      expect(balances.last.reported, isNull);
      expect(balances.last.difference, isNull);
    });

    test('an exchange inside an account sends both legs as strings', () async {
      final adapter = FakeAdapter([
        status(
          201,
          json: {
            'id': '0193a1b2-0000-7000-8000-0000000000e1',
            'profile_id': _profileId,
            'account_id': _accountId,
            'kind': 'transfer',
            'status': 'posted',
            'occurred_at': '2026-11-30T12:00:00Z',
            'local_date': '2026-11-30',
            'amount': {'amount': '-1000.00', 'currency': 'UAH'},
            'category_source': 'default',
            'description': '',
            'counterparty': '',
            'note': '',
            'source': 'manual',
          },
        ),
      ]);
      final t = fakeTransport(adapter);
      await t.transport.call(
        (api) => api.accounts.createAccountExchange(
          id: _accountId,
          idempotencyKey: 'key-1',
          body: AccountExchangeCreate(
            from: Money(amount: WireDecimal.parse('1000.00'), currency: 'UAH'),
            to: Money(amount: WireDecimal.parse('24.10'), currency: 'USD'),
            occurredAt: DateTime.utc(2026, 11, 30, 12),
          ),
        ),
      );
      final request = adapter.requests.single;
      expect(request.path, '/v1/accounts/$_accountId/exchanges');
      expect(request.headers['Idempotency-Key'], 'key-1');
      expect(jsonDecode(request.body!), {
        'from': {'amount': '1000.00', 'currency': 'UAH'},
        'to': {'amount': '24.10', 'currency': 'USD'},
        'occurred_at': '2026-11-30T12:00:00.000Z',
      });
    });

    test('a balance keeps the server string, scale included', () async {
      final adapter = FakeAdapter([
        status(
          200,
          json: {
            'items': [
              {'amount': '-1250.50', 'currency': 'UAH'},
              {'amount': '0.00', 'currency': 'USD'},
            ],
          },
        ),
      ]);
      final t = fakeTransport(adapter);
      final balances = await t.transport.call(
        (api) => api.accounts.getAccountBalances(id: _accountId),
      );
      expect(
        [for (final m in balances.items) '${m.amount}'],
        ['-1250.50', '0.00'],
      );
    });

    test('an opening balance goes out as the typed decimal string', () {
      final body = AccountCreate(
        profileId: _profileId,
        kind: AccountKind.cash,
        currency: 'UAH',
        name: 'Готівка',
        openingBalance: WireDecimal.parse('100.10'),
      ).toJson();
      expect(jsonEncode(body), contains('"opening_balance":"100.10"'));
    });
  });
}
