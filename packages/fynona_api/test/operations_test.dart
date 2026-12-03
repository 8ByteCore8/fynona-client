import 'dart:convert';

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

import 'support/fakes.dart';

const _profileId = '0193a1b2-0000-7000-8000-0000000000b1';
const _accountId = '0193a1b2-0000-7000-8000-0000000000c1';
const _transactionId = '0193a1b2-0000-7000-8000-0000000000d1';
const _categoryId = '0193a1b2-0000-7000-8000-0000000000e1';
const _ruleId = '0193a1b2-0000-7000-8000-0000000000f1';

const _transaction = <String, Object?>{
  'id': _transactionId,
  'profile_id': _profileId,
  'account_id': _accountId,
  'kind': 'expense',
  'status': 'posted',
  'occurred_at': '2026-11-27T12:00:00Z',
  'local_date': '2026-11-27',
  'amount': {'amount': '-120.50', 'currency': 'UAH'},
  'category_id': _categoryId,
  'category_source': 'user',
  'description': 'Кава',
  'counterparty': 'Кав\'ярня',
  'note': '',
  'source': 'manual',
};

const _rule = <String, Object?>{
  'id': _ruleId,
  'profile_id': _profileId,
  'category_id': _categoryId,
  'match': {'counterparty': 'Сільпо', 'mcc': '5411'},
  'priority': 10,
  'created_at': '2026-11-27T12:00:00Z',
};

void main() {
  group('manual operation create (DOM-15, API-20)', () {
    test('sends the typed decimal string and keeps the key on retry', () async {
      final adapter = FakeAdapter([
        status(503),
        networkError(),
        status(201, json: _transaction),
      ]);
      final t = fakeTransport(adapter);
      final created = await t.transport.call(
        (api) => api.transactions.createTransaction(
          idempotencyKey: '0193a1b2-0000-7000-8000-00000000aaaa',
          body: TransactionCreate(
            accountId: _accountId,
            kind: TransactionCreateKind.expense,
            amount: WireDecimal.parse('120.50'),
            occurredAt: DateTime.utc(2026, 11, 27, 12),
            categoryId: _categoryId,
            description: 'Кава',
          ),
        ),
      );
      expect(adapter.requests, hasLength(3));
      expect(
        {for (final r in adapter.requests) r.headers['Idempotency-Key']},
        {'0193a1b2-0000-7000-8000-00000000aaaa'},
      );
      final body = jsonDecode(adapter.requests.first.body!) as Map;
      expect(body['amount'], '120.50');
      expect(body['kind'], 'expense');
      expect('${created.amount.amount}', '-120.50');
    });
  });

  group('versioned operation, category and rule calls (API-23)', () {
    test(
      'a transaction comes with its ETag and is patched against it',
      () async {
        final adapter = FakeAdapter([
          status(200, json: _transaction, headers: {'ETag': '"4"'}),
          status(
            200,
            json: {..._transaction, 'note': 'на роботі'},
            headers: {'ETag': '"5"'},
          ),
        ]);
        final t = fakeTransport(adapter);
        final read = await t.transport.getVersionedTransaction(_transactionId);
        expect(read.etag, '"4"');
        final updated = await t.transport.updateVersionedTransaction(
          _transactionId,
          const TransactionUpdate(note: 'на роботі'),
          etag: read.etag,
        );
        final patch = adapter.requests.last;
        expect(patch.method, 'PATCH');
        expect(patch.path, '/v1/transactions/$_transactionId');
        expect(patch.headers['If-Match'], '"4"');
        expect(patch.headers['Idempotency-Key'], isNotNull);
        expect(jsonDecode(patch.body!), {'note': 'на роботі'});
        expect(updated.value.note, 'на роботі');
        expect(updated.etag, '"5"');
      },
    );

    test('a category is renamed against its version', () async {
      final adapter = FakeAdapter([
        status(
          200,
          json: {
            'id': _categoryId,
            'profile_id': _profileId,
            'kind': 'expense',
            'name': 'Кава',
            'system': false,
            'revenue': false,
          },
          headers: {'ETag': '"2"'},
        ),
      ]);
      final t = fakeTransport(adapter);
      final updated = await t.transport.updateVersionedCategory(
        _categoryId,
        const CategoryUpdate(name: 'Кава'),
        etag: '"1"',
      );
      final patch = adapter.requests.single;
      expect(patch.path, '/v1/categories/$_categoryId');
      expect(patch.headers['If-Match'], '"1"');
      expect(updated.value.name, 'Кава');
      expect(updated.etag, '"2"');
    });

    test('a rule replaces its criteria against its version', () async {
      final adapter = FakeAdapter([
        status(200, json: _rule, headers: {'ETag': '"1"'}),
        status(200, json: {..._rule, 'priority': 5}, headers: {'ETag': '"2"'}),
      ]);
      final t = fakeTransport(adapter);
      final read = await t.transport.getVersionedCategoryRule(_ruleId);
      expect(read.value.match.mcc?.value, '5411');
      await t.transport.updateVersionedCategoryRule(
        _ruleId,
        const CategoryRuleUpdate(
          match: CategoryRuleMatch(counterparty: 'Сільпо'),
          priority: 5,
        ),
        etag: read.etag,
      );
      final patch = adapter.requests.last;
      expect(patch.path, '/v1/category-rules/$_ruleId');
      expect(patch.headers['If-Match'], '"1"');
      expect(jsonDecode(patch.body!), {
        'match': {'counterparty': 'Сільпо'},
        'priority': 5,
      });
    });

    test('apply to past returns the count the server counted', () async {
      final adapter = FakeAdapter([
        status(200, json: {'count': 3}),
      ]);
      final t = fakeTransport(adapter);
      final applied = await t.transport.call(
        (api) => api.categories.applyCategoryRule(
          id: _ruleId,
          idempotencyKey: '0193a1b2-0000-7000-8000-00000000bbbb',
        ),
      );
      expect(applied.count, 3);
      expect(adapter.requests.single.path, '/v1/category-rules/$_ruleId/apply');
    });
  });
}
