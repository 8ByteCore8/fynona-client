import 'dart:convert';

import 'package:dio/dio.dart';

import 'api_fakes.dart';
import 'auth_fakes.dart';
import 'finance_fakes.dart' show cashId, fopId, personalId;

export 'finance_fakes.dart' show cashId, fopId, personalId;

const monoId = '0193a1b2-0000-7000-8000-0000000000c3';
const foodId = 'cat-food';
const cafeId = 'cat-cafe';
const salaryId = 'cat-salary';
const uncategorisedId = 'cat-uncategorised';
const fopIncomeId = 'cat-fop-income';
const monoOperationId = 'op-mono';
const ruleId = 'rule-1';

/// Id of the [n]-th generated manual operation (1 is the newest).
String operationId(int n) => 'op-$n';

/// A fake Fynona server for operations, categories and rules. The personal
/// profile has a manual cash account with [count] generated expenses
/// («Операція 1» is the newest, three a day) and a monobank account with one
/// connector operation in «Неразобранне» as the second row. Resources carry
/// versions; what the real server refuses (manual input on a connected
/// account, a connector amount, a system category) is `422` with its text.
/// [failNextCreate] answers the next `POST /v1/transactions` with `503`.
base class FakeOperationsServer {
  FakeOperationsServer({int count = 120}) {
    for (var n = 1; n <= count; n++) {
      operations.add(
        _operation(
          operationId(n),
          cashId,
          day: _dayOf(n),
          amount: '-$n.00',
          description: 'Операція $n',
          categoryId: foodId,
          source: 'manual',
          categorySource: 'user',
        ),
      );
      if (n == 1) {
        operations.add(
          _operation(
            monoOperationId,
            monoId,
            day: _dayOf(1),
            amount: '-99.90',
            counterparty: 'Сільпо',
            categoryId: uncategorisedId,
            source: 'monobank',
            categorySource: 'default',
            mcc: '5411',
          ),
        );
      }
    }
  }

  bool failNextCreate = false;
  int _next = 0;

  final profiles = <Map<String, Object?>>[
    _profile(personalId, 'personal', 'Особистий'),
    _profile(fopId, 'fop', 'ФОП'),
  ];

  final accounts = <Map<String, Object?>>[
    _account(cashId, 'Готівка', 'manual'),
    _account(monoId, 'Monobank', 'connection'),
  ];

  final categories = <Map<String, Object?>>[
    _category(foodId, 'Продукти', kind: 'expense', system: true),
    _category(cafeId, 'Кафе', kind: 'expense', parentId: foodId),
    _category(salaryId, 'Зарплата', kind: 'income', system: true),
    _category(uncategorisedId, 'Неразобране', system: true),
    _category(
      fopIncomeId,
      'Виручка',
      kind: 'income',
      system: true,
      profileId: fopId,
    ),
  ];

  final rules = <Map<String, Object?>>[
    {
      'id': ruleId,
      'profile_id': personalId,
      'category_id': foodId,
      'match': {'counterparty': 'Сільпо'},
      'priority': 100,
      'created_at': '2026-11-27T12:00:00Z',
    },
  ];

  final operations = <Map<String, Object?>>[];
  final versions = <String, int>{};

  /// Responses of the creates by `Idempotency-Key`, replayed on a repeat.
  final _created = <String, Map<String, Object?>>{};

  final requests = <RequestOptions>[];
  late final adapter = ScriptedAdapter(_respond);

  /// Requests to [path] with [method], in order.
  List<RequestOptions> to(String method, String path) => [
    for (final r in requests)
      if (r.method == method && r.path == path) r,
  ];

  static String _dayOf(int n) => DateTime.utc(
    2026,
    11,
    28,
  ).subtract(Duration(days: (n - 1) ~/ 3)).toIso8601String().substring(0, 10);

  static Map<String, Object?> _profile(
    String id,
    String template,
    String name,
  ) => {
    'id': id,
    'template': template,
    'name': name,
    'residency': 'UA',
    'base_currency': 'UAH',
    'archived': false,
    'created_at': '2026-11-27T12:00:00Z',
  };

  static Map<String, Object?> _account(String id, String name, String source) =>
      {
        'id': id,
        'profile_id': personalId,
        'kind': 'card',
        'currency': 'UAH',
        'source': source,
        'name': name,
        'archived': false,
        'created_at': '2026-11-27T12:00:00Z',
      };

  static Map<String, Object?> _category(
    String id,
    String name, {
    String? kind,
    String? parentId,
    bool system = false,
    String profileId = personalId,
  }) => {
    'id': id,
    'profile_id': profileId,
    'parent_id': ?parentId,
    'kind': ?kind,
    'name': name,
    'system': system,
    'revenue': id == fopIncomeId,
  };

  static Map<String, Object?> _operation(
    String id,
    String accountId, {
    required String day,
    required String amount,
    required String source,
    required String categorySource,
    String description = '',
    String counterparty = '',
    String? categoryId,
    String? mcc,
    String kind = 'expense',
  }) => {
    'id': id,
    'profile_id': personalId,
    'account_id': accountId,
    'kind': kind,
    'status': 'posted',
    'occurred_at': '${day}T10:00:00Z',
    'local_date': day,
    'amount': {'amount': amount, 'currency': 'UAH'},
    'category_id': ?categoryId,
    'category_source': categorySource,
    'description': description,
    'counterparty': counterparty,
    'note': '',
    'mcc': ?mcc,
    'source': source,
  };

  ResponseBody _json(int status, Object body, {String? etag}) =>
      ResponseBody.fromString(
        jsonEncode(body),
        status,
        headers: {
          Headers.contentTypeHeader: ['application/json'],
          if (etag != null) 'etag': [etag],
        },
      );

  ResponseBody _unprocessable(String detail) => ResponseBody.fromString(
    jsonEncode({
      'type': 'urn:fynona:problem:request.unprocessable',
      'title': 'Unprocessable',
      'status': 422,
      'code': 'request.unprocessable',
      'detail': detail,
      'request_id': 'req-422',
    }),
    422,
    headers: {
      Headers.contentTypeHeader: ['application/problem+json'],
    },
  );

  String _etag(String id) => '"${versions[id] ?? 1}"';

  Map<String, Object?>? _find(List<Map<String, Object?>> list, String id) =>
      list.where((e) => e['id'] == id).firstOrNull;

  bool _stale(RequestOptions o, String id) =>
      o.headers['If-Match'] != _etag(id);

  ResponseBody _list(RequestOptions o) {
    final q = o.queryParameters;
    bool keep(Map<String, Object?> t) {
      final day = t['local_date']! as String;
      return (q['profile_id'] == null || t['profile_id'] == q['profile_id']) &&
          (q['account_id'] == null || t['account_id'] == q['account_id']) &&
          (q['category_id'] == null || t['category_id'] == q['category_id']) &&
          (q['kind'] == null || t['kind'] == q['kind']) &&
          (q['from'] == null || day.compareTo(q['from']! as String) >= 0) &&
          (q['to'] == null || day.compareTo(q['to']! as String) <= 0);
    }

    final all = operations.where(keep).toList();
    final limit = q['limit'] as int? ?? 50;
    final start = int.parse((q['cursor'] as String?) ?? '0');
    final end = start + limit < all.length ? start + limit : all.length;
    return _json(200, {
      'items': all.sublist(start, end),
      if (end < all.length) 'next_cursor': '$end',
    });
  }

  ResponseBody _create(RequestOptions o) {
    final key = o.headers['Idempotency-Key'] as String?;
    if (failNextCreate) {
      failNextCreate = false;
      return problem(503, 'unavailable')(o);
    }
    final replay = _created[key];
    if (replay != null) return _json(201, replay);
    final body = FakeAuthServer.bodyOf(o);
    final account = _find(accounts, body['account_id']! as String);
    if (account == null) return problem(404, 'not_found')(o);
    if (account['source'] != 'manual') {
      return _unprocessable('Ручне введення лише для ручних рахунків');
    }
    final kind = body['kind']! as String;
    final amount = body['amount']! as String;
    final created = _operation(
      'new-op-${_next++}',
      account['id']! as String,
      day: (body['occurred_at']! as String).substring(0, 10),
      amount: kind == 'expense' ? '-$amount' : amount,
      kind: kind,
      description: body['description'] as String? ?? '',
      counterparty: body['counterparty'] as String? ?? '',
      categoryId: body['category_id'] as String? ?? uncategorisedId,
      categorySource: body['category_id'] == null ? 'default' : 'user',
      source: 'manual',
    );
    operations.insert(0, created);
    if (key != null) _created[key] = created;
    return _json(201, created, etag: _etag(created['id']! as String));
  }

  ResponseBody _operationCall(RequestOptions o, Map<String, Object?> op) {
    final id = op['id']! as String;
    final manual = op['source'] == 'manual';
    switch (o.method) {
      case 'GET':
        return _json(200, op, etag: _etag(id));
      case 'DELETE':
        if (!manual) {
          return _unprocessable('Операцію з підключення не видалити');
        }
        operations.remove(op);
        return FakeAuthServer.empty(204);
    }
    if (_stale(o, id)) return problem(412, 'precondition.failed')(o);
    final body = FakeAuthServer.bodyOf(o);
    if (!manual && body.keys.any((k) => k != 'category_id' && k != 'note')) {
      return _unprocessable('Суму операції з підключення не змінити');
    }
    for (final MapEntry(:key, :value) in body.entries) {
      switch (key) {
        case 'amount':
          final kind = body['kind'] ?? op['kind'];
          op['amount'] = {
            'amount': kind == 'expense' ? '-$value' : value,
            'currency': 'UAH',
          };
        case 'category_id':
          op['category_id'] = value;
          op['category_source'] = 'user';
        case 'occurred_at':
          op['local_date'] = (value! as String).substring(0, 10);
          op['occurred_at'] = value;
        default:
          op[key] = value;
      }
    }
    versions[id] = (versions[id] ?? 1) + 1;
    return _json(200, op, etag: _etag(id));
  }

  ResponseBody _categoryCall(RequestOptions o, Map<String, Object?> c) {
    final id = c['id']! as String;
    if (o.method == 'GET') return _json(200, c, etag: _etag(id));
    if (c['system'] == true) {
      return _unprocessable('Системну категорію не можна змінити');
    }
    if (o.method == 'DELETE') {
      categories.remove(c);
      return FakeAuthServer.empty(204);
    }
    if (_stale(o, id)) return problem(412, 'precondition.failed')(o);
    c['name'] = FakeAuthServer.bodyOf(o)['name'];
    versions[id] = (versions[id] ?? 1) + 1;
    return _json(200, c, etag: _etag(id));
  }

  ResponseBody _ruleCall(RequestOptions o, Map<String, Object?> r, bool apply) {
    final id = r['id']! as String;
    if (apply) {
      final match = r['match']! as Map<String, Object?>;
      var count = 0;
      for (final t in operations) {
        final open =
            t['category_source'] == 'default' || t['category_source'] == 'rule';
        if (open && t['counterparty'] == match['counterparty']) {
          t['category_id'] = r['category_id'];
          t['category_source'] = 'rule';
          count++;
        }
      }
      return _json(200, {'count': count});
    }
    switch (o.method) {
      case 'GET':
        return _json(200, r, etag: _etag(id));
      case 'DELETE':
        rules.remove(r);
        return FakeAuthServer.empty(204);
    }
    if (_stale(o, id)) return problem(412, 'precondition.failed')(o);
    r.addAll(FakeAuthServer.bodyOf(o));
    versions[id] = (versions[id] ?? 1) + 1;
    return _json(200, r, etag: _etag(id));
  }

  /// Answers the routes a subclass adds; null leaves [o] to this server.
  ResponseBody? respondMore(RequestOptions o) => null;

  ResponseBody _respond(RequestOptions o) {
    requests.add(o);
    final more = respondMore(o);
    if (more != null) return more;
    final segments = o.path.split('/');
    final notFound = problem(404, 'not_found')(o);
    switch ((o.method, o.path)) {
      case ('GET', '/v1/meta'):
        return meta()(o);
      case ('GET', '/v1/profiles'):
        return _json(200, {'items': profiles});
      case ('GET', '/v1/accounts'):
        return _json(200, {'items': accounts.map(accountJson).toList()});
      case ('GET', '/v1/transactions'):
        return _list(o);
      case ('POST', '/v1/transactions'):
        return _create(o);
      case ('GET', '/v1/categories'):
        return _json(200, {'items': categories});
      case ('POST', '/v1/categories'):
        final body = FakeAuthServer.bodyOf(o);
        final parent = _find(categories, body['parent_id'] as String? ?? '');
        final created = _category(
          'new-cat-${_next++}',
          body['name']! as String,
          kind: (parent?['kind'] ?? body['kind']) as String?,
          parentId: parent?['id'] as String?,
          profileId: body['profile_id']! as String,
        );
        categories.add(created);
        return _json(201, created, etag: _etag(created['id']! as String));
      case ('GET', '/v1/category-rules'):
        return _json(200, {'items': rules});
      case ('POST', '/v1/category-rules'):
        final body = FakeAuthServer.bodyOf(o);
        final created = {
          'id': 'new-rule-${_next++}',
          'profile_id': body['profile_id'],
          'category_id': body['category_id'],
          'match': body['match'],
          'priority': body['priority'] ?? 100,
          'created_at': '2026-11-28T12:00:00Z',
        };
        rules.add(created);
        return _json(201, created, etag: _etag(created['id']! as String));
    }
    if (segments.length < 4) return notFound;
    final id = segments[3];
    switch (segments[2]) {
      case 'transactions':
        final op = _find(operations, id);
        return op == null ? notFound : _operationCall(o, op);
      case 'categories':
        final c = _find(categories, id);
        return c == null ? notFound : _categoryCall(o, c);
      case 'category-rules':
        final r = _find(rules, id);
        return r == null
            ? notFound
            : _ruleCall(o, r, segments.length == 5 && segments[4] == 'apply');
    }
    return notFound;
  }
}
