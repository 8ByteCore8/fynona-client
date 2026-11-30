import 'dart:convert';

import 'package:dio/dio.dart';

import 'api_fakes.dart';
import 'auth_fakes.dart';

const personalId = '0193a1b2-0000-7000-8000-0000000000b1';
const fopId = '0193a1b2-0000-7000-8000-0000000000b2';
const archivedId = '0193a1b2-0000-7000-8000-0000000000b3';
const cashId = '0193a1b2-0000-7000-8000-0000000000c1';
const cardId = '0193a1b2-0000-7000-8000-0000000000c2';

/// A fake Fynona server for profiles, regimes and accounts: a personal
/// profile with a cash and a card account, a `fop` profile with one open
/// regime since 2026-01-01 and an archived investment profile. Profiles and
/// accounts carry versions (`ETag`, `If-Match`); a profile beyond
/// [profilesMax] is `402 entitlement.exceeded`; a regime that does not start
/// after the open one is `422` with the server's text.
final class FakeFinanceServer {
  int profilesMax = 5;
  int _next = 0;

  final profiles = <Map<String, Object?>>[
    _profile(personalId, 'personal', 'Особистий'),
    _profile(fopId, 'fop', 'ФОП Олена'),
    _profile(archivedId, 'investment', 'Брокер', archived: true),
  ];

  final versions = <String, int>{};

  final regimes = <String, List<Map<String, Object?>>>{
    fopId: [
      {
        'id': 'r1',
        'regime': 'fop_g3',
        'vat_payer': false,
        'effective_from': '2026-01-01',
      },
    ],
  };

  final accounts = <Map<String, Object?>>[
    _account(cashId, personalId, 'cash', 'Готівка'),
    {
      ..._account(cardId, personalId, 'card', 'Картка'),
      'commodities': ['UAH', 'USD'],
    },
  ];

  /// Balances per account, as the server formats them.
  final balances = <String, List<Map<String, Object?>>>{
    cashId: [
      {'amount': '-1250.50', 'currency': 'UAH'},
    ],
    cardId: [
      {'amount': '1000000.07', 'currency': 'UAH'},
      {'amount': '12.30', 'currency': 'USD'},
    ],
  };

  final requests = <RequestOptions>[];
  late final adapter = ScriptedAdapter(_respond);

  /// Requests to [path] with [method], in order.
  List<RequestOptions> to(String method, String path) => [
    for (final r in requests)
      if (r.method == method && r.path == path) r,
  ];

  static Map<String, Object?> _profile(
    String id,
    String template,
    String name, {
    bool archived = false,
  }) => {
    'id': id,
    'template': template,
    'name': name,
    'residency': 'UA',
    'base_currency': 'UAH',
    'archived': archived,
    'created_at': '2026-11-27T12:00:00Z',
  };

  static Map<String, Object?> _account(
    String id,
    String profileId,
    String kind,
    String name, {
    String currency = 'UAH',
  }) => {
    'id': id,
    'profile_id': profileId,
    'kind': kind,
    'currency': currency,
    'source': 'manual',
    'name': name,
    'archived': false,
    'created_at': '2026-11-27T12:00:00Z',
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

  ResponseBody _unprocessable(String field, String detail) =>
      ResponseBody.fromString(
        jsonEncode({
          'type': 'urn:fynona:problem:request.unprocessable',
          'title': 'Unprocessable',
          'status': 422,
          'code': 'request.unprocessable',
          'request_id': 'req-422',
          'errors': [
            {'field': field, 'code': 'rule', 'detail': detail},
          ],
        }),
        422,
        headers: {
          Headers.contentTypeHeader: ['application/problem+json'],
        },
      );

  String _etag(String id) => '"${versions[id] ?? 1}"';

  Map<String, Object?>? _find(List<Map<String, Object?>> list, String id) =>
      list.where((e) => e['id'] == id).firstOrNull;

  /// Ids changed elsewhere right before their next PATCH: that PATCH sees a
  /// new version and gets `412`.
  final changedElsewhere = <String>{};

  /// Commodities with postings, by account: taking one out of the set is
  /// `409 account.commodity_in_use`.
  final commoditiesInUse = <String, Set<String>>{};

  /// Exchanges booked inside an account, by account id.
  final exchanges = <String, List<Map<String, Object?>>>{};

  /// Applies a PATCH to [item] when `If-Match` is its version; [json] is
  /// what the item reads as.
  ResponseBody _patch(
    RequestOptions o,
    Map<String, Object?> item, [
    Map<String, Object?> Function(Map<String, Object?> item)? json,
  ]) {
    final id = item['id']! as String;
    if (changedElsewhere.remove(id)) versions[id] = (versions[id] ?? 1) + 1;
    if (o.headers['If-Match'] != _etag(id)) {
      return problem(412, 'precondition.failed')(o);
    }
    final body = FakeAuthServer.bodyOf(o);
    if (body['commodities'] case final List<Object?> next) {
      final old = (item['commodities'] as List?) ?? [item['currency']];
      if (old.any(
        (c) => !next.contains(c) && (commoditiesInUse[id] ?? {}).contains(c),
      )) {
        return problem(409, 'account.commodity_in_use')(o);
      }
    }
    item.addAll(body);
    versions[id] = (versions[id] ?? 1) + 1;
    return _json(200, json == null ? item : json(item), etag: _etag(id));
  }

  ResponseBody _exchange(RequestOptions o, Map<String, Object?> account) {
    final body = FakeAuthServer.bodyOf(o);
    final from = body['from']! as Map;
    final to = body['to']! as Map;
    final set = (account['commodities'] as List?) ?? [account['currency']];
    for (final (field, leg) in [('from', from), ('to', to)]) {
      if (!set.contains(leg['currency'])) {
        return _unprocessable(
          '/$field',
          'Рахунок не тримає ${leg['currency']}',
        );
      }
      if ('${leg['amount']}'.contains('.') &&
          '${leg['amount']}'.split('.').last.length > 2) {
        return _unprocessable(
          '/$field',
          '${leg['currency']} має не більше 2 знаків після коми',
        );
      }
    }
    final id = account['id']! as String;
    (exchanges[id] ??= []).add(body);
    return _json(201, {
      'id': 'exchange-${_next++}',
      'profile_id': account['profile_id'],
      'account_id': id,
      'kind': 'transfer',
      'status': 'posted',
      'occurred_at': body['occurred_at'],
      'local_date': '${body['occurred_at']}'.substring(0, 10),
      'amount': {'amount': '-${from['amount']}', 'currency': from['currency']},
      'category_source': 'default',
      'description': '',
      'counterparty': '',
      'note': '',
      'source': 'manual',
    });
  }

  ResponseBody _respond(RequestOptions o) {
    requests.add(o);
    final path = o.path;
    final segments = path.split('/');
    final notFound = problem(404, 'not_found')(o);
    switch ((o.method, path)) {
      case ('GET', '/v1/meta'):
        return meta()(o);
      case ('GET', '/v1/profiles'):
        return _json(200, {'items': profiles});
      case ('POST', '/v1/profiles'):
        if (profiles.length >= profilesMax) {
          return ResponseBody.fromString(
            jsonEncode({
              'type': 'urn:fynona:problem:entitlement.exceeded',
              'title': 'Problem',
              'status': 402,
              'code': 'entitlement.exceeded',
              'request_id': 'req-402',
              'entitlement': 'profiles.max',
            }),
            402,
            headers: {
              Headers.contentTypeHeader: ['application/problem+json'],
            },
          );
        }
        final body = FakeAuthServer.bodyOf(o);
        final created = _profile(
          'new-profile-${_next++}',
          body['template']! as String,
          body['name']! as String,
        );
        profiles.add(created);
        return _json(201, created, etag: _etag(created['id']! as String));
      case ('GET', '/v1/accounts'):
        final profileId = o.queryParameters['profile_id'];
        return _json(200, {
          'items': [
            for (final a in accounts)
              if (profileId == null || a['profile_id'] == profileId)
                accountJson(a, balances[a['id']]),
          ],
        });
      case ('POST', '/v1/accounts'):
        final body = FakeAuthServer.bodyOf(o);
        final profile = _find(profiles, body['profile_id']! as String);
        if (profile == null) return notFound;
        final kind = body['kind']! as String;
        if ((kind == 'broker_cash' || kind == 'wallet') &&
            profile['template'] != 'investment') {
          return _unprocessable('/kind', 'Лише для інвестиційного профілю');
        }
        final created = _account(
          'new-account-${_next++}',
          profile['id']! as String,
          kind,
          body['name']! as String,
          currency: body['currency']! as String,
        );
        final commodities = [
          body['currency'],
          ...(body['commodities'] as List?) ?? const [],
        ];
        created['commodities'] = commodities;
        accounts.add(created);
        balances[created['id']! as String] = [
          {
            'amount': body['opening_balance'] ?? '0.00',
            'currency': body['currency'],
          },
          for (final c in commodities.skip(1))
            {'amount': '0.00', 'currency': c},
        ];
        return _json(
          201,
          accountJson(created, balances[created['id']]),
          etag: _etag(created['id']! as String),
        );
    }
    if (segments.length >= 4 && segments[2] == 'profiles') {
      final profile = _find(profiles, segments[3]);
      if (profile == null) return notFound;
      final id = profile['id']! as String;
      if (segments.length == 5 && segments[4] == 'regimes') {
        final history = regimes[id];
        if (history == null) {
          return _unprocessable('/id', 'Режим є лише у ФОП і ТОВ');
        }
        if (o.method == 'GET') return _json(200, {'items': history});
        final body = FakeAuthServer.bodyOf(o);
        final from = DateTime.parse(body['effective_from']! as String);
        final open = history.last;
        if (!from.isAfter(DateTime.parse(open['effective_from']! as String))) {
          return _unprocessable(
            '/effective_from',
            'Дата має бути пізніше початку чинного режиму',
          );
        }
        final to = from.subtract(const Duration(days: 1));
        open['effective_to'] = to.toIso8601String().substring(0, 10);
        history.add({
          'id': 'r${history.length + 1}',
          'regime': body['regime'],
          'vat_payer': body['vat_payer'],
          'effective_from': body['effective_from'],
        });
        return _json(201, {'items': history});
      }
      switch (o.method) {
        case 'GET':
          return _json(200, profile, etag: _etag(id));
        case 'PATCH':
          return _patch(o, profile);
        case 'DELETE':
          profiles.remove(profile);
          accounts.removeWhere((a) => a['profile_id'] == id);
          return FakeAuthServer.empty(204);
      }
    }
    if (segments.length >= 4 && segments[2] == 'accounts') {
      final account = _find(accounts, segments[3]);
      if (account == null) return notFound;
      final id = account['id']! as String;
      if (segments.length == 5 && segments[4] == 'balances') {
        return _json(200, {'items': balances[id] ?? const []});
      }
      if (segments.length == 5 && segments[4] == 'exchanges') {
        return _exchange(o, account);
      }
      switch (o.method) {
        case 'GET':
          return _json(
            200,
            accountJson(account, balances[id]),
            etag: _etag(id),
          );
        case 'PATCH':
          return _patch(o, account, (a) => accountJson(a, balances[id]));
        case 'DELETE':
          accounts.remove(account);
          return FakeAuthServer.empty(204);
      }
    }
    return notFound;
  }
}
