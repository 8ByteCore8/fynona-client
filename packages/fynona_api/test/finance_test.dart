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
