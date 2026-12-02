import 'dart:convert';

import 'package:dio/dio.dart';

import 'api_fakes.dart';
import 'auth_fakes.dart';
import 'ledger_fakes.dart';

export 'ledger_fakes.dart';

/// Id of the seeded connection with [status].
String connectionId(String status) => 'conn-$status';

/// Ids of the two accounts connection [id] discovers.
String discoveredCardId(String id) => '$id-card';
String discoveredBankId(String id) => '$id-bank';

/// A [FakeLedgerServer] with connections (DOM-20…DOM-23, INT-12, INT-14).
///
/// The catalog has `fake` (token), `duo` (token and request id), `wallet`
/// (public address), `future` (a credential kind this build does not know),
/// `checkbox` (licence and PIN) and the tokens of `monobank_qr` and
/// `privat24_business`. One connection is seeded per [statuses]. A
/// connection discovers a UAH card and a USD bank account (`monobank_qr` an
/// acquiring merchant, `checkbox` a cash register); assigning one adds a
/// money account with
/// `source` `connection` to the ledger. The token `bad` is `422
/// connection.credentials_invalid`; a connection beyond [connectionsMax] is
/// `402 entitlement.exceeded`. New credentials of an existing connection
/// make it `active` under the same id; the token `other` is `422
/// connection.credentials_mismatch`. A sync run moves queued → running →
/// succeeded (or failed with [syncError]) one step per read.
///
/// [investment] adds the investment connectors `ibkr_flex` and
/// `onchain_btc`, `onchain_evm`, `onchain_tron` (capability `positions`):
/// IBKR discovers a broker account, a wallet one wallet named by its masked
/// address. The token `ip` is `503 connection.provider_unavailable` without
/// `Retry-After` (as the server answers an IP restriction), `rate` the same
/// with `Retry-After: 600` (IBKR's rate limit). [statusConnector] is the
/// connector of the seeded connections.
final class FakeConnectionsServer {
  FakeConnectionsServer({
    List<String> statuses = const [],
    this.connectionsMax = 2,
    this.syncError,
    this.reportProgress = false,
    this.investment = false,
    String statusConnector = 'fake',
    FakeLedgerServer? ledger,
  }) : ledger = ledger ?? FakeLedgerServer(count: 3) {
    for (final (i, s) in statuses.indexed) {
      final id = statuses.indexOf(s) == i ? connectionId(s) : 'conn-$s-$i';
      _add(id, statusConnector, s);
    }
  }

  final FakeLedgerServer ledger;
  final bool investment;
  int connectionsMax;
  String? syncError;

  /// A running run already reports counters (as `sync_run.progress` does).
  bool reportProgress;

  /// The server's text of `422 connection.credentials_mismatch`.
  static const mismatchDetail = 'Ці дані належать іншому клієнту провайдера';

  final connections = <Map<String, Object?>>[];
  final discovered = <String, List<Map<String, Object?>>>{};
  final runs = <String, Map<String, Object?>>{};

  late final adapter = ScriptedAdapter(_respond);

  /// Every request, the ledger's included.
  List<RequestOptions> get requests => ledger.requests;

  /// Requests to [path] with [method], in order.
  List<RequestOptions> to(String method, String path) =>
      ledger.to(method, path);

  static const connectors = [
    ('fake', 'Fake Bank', 'token'),
    ('duo', 'Duo Bank', 'token_request_id'),
    ('wallet', 'Wallet', 'public_address'),
    ('future', 'Future Bank', 'licence_pin'),
    ('checkbox', 'Checkbox', 'license_pin'),
    ('monobank_qr', 'monobank QR', 'token'),
    ('privat24_business', 'Приват24 для бізнесу', 'token'),
  ];

  static const investmentConnectors = [
    ('ibkr_flex', 'Interactive Brokers (Flex)', 'token_request_id'),
    ('onchain_btc', 'Bitcoin', 'public_address'),
    ('onchain_evm', 'Ethereum', 'public_address'),
    ('onchain_tron', 'Tron', 'public_address'),
  ];

  /// The masked address a wallet connection discovers.
  static const maskedWallet = 'bc1qw5…f3t4';

  void _add(String id, String connector, String status) {
    connections.add({
      'id': id,
      'connector': connector,
      'status': status,
      'created_at': '2026-11-28T12:00:00Z',
      if (status == 'active') 'last_sync_at': '2026-11-28T12:05:00Z',
      if (status == 'rate_limited') 'next_sync_at': '2026-11-28T13:00:00Z',
    });
    discovered[id] = switch (connector) {
      'monobank_qr' => [
        _discovered(discoveredBankId(id), 'Мерчант QR', 'acquiring', 'UAH'),
      ],
      'checkbox' => [_discovered(discoveredBankId(id), 'Каса', 'cash', 'UAH')],
      'ibkr_flex' => [
        _discovered(discoveredBankId(id), 'U1234567', 'broker_cash', 'USD'),
      ],
      'onchain_btc' || 'onchain_evm' || 'onchain_tron' => [
        _discovered(
          discoveredBankId(id),
          'Bitcoin $maskedWallet',
          'wallet',
          'USD',
        ),
      ],
      _ => [
        _discovered(discoveredCardId(id), 'Картка', 'card', 'UAH'),
        _discovered(discoveredBankId(id), 'Рахунок USD', 'bank', 'USD'),
      ],
    };
  }

  static Map<String, Object?> _discovered(
    String id,
    String name,
    String kind,
    String currency,
  ) => {
    'id': id,
    'external_id': 'ext-$id',
    'name': name,
    'kind': kind,
    'currency': currency,
    'state': 'new',
  };

  ResponseBody _json(int status, Object body) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );

  /// The IBKR answers of the tokens `ip` and `rate`; null for another.
  ResponseBody? _providerDown(Object? token) => switch (token) {
    'ip' => _problem(503, 'connection.provider_unavailable'),
    'rate' => _problem(
      503,
      'connection.provider_unavailable',
      retryAfter: '600',
    ),
    _ => null,
  };

  ResponseBody _problem(
    int status,
    String code, {
    String? entitlement,
    String detail = 'Провайдер відхилив дані',
    String? retryAfter,
  }) => ResponseBody.fromString(
    jsonEncode({
      'type': 'urn:fynona:problem:$code',
      'title': 'Problem',
      'status': status,
      'code': code,
      'detail': detail,
      'request_id': 'req-$status',
      'entitlement': ?entitlement,
    }),
    status,
    headers: {
      Headers.contentTypeHeader: ['application/problem+json'],
      'retry-after': ?(retryAfter == null ? null : [retryAfter]),
    },
  );

  ResponseBody _respond(RequestOptions o) {
    final segments = o.path.split('/');
    switch ((o.method, o.path)) {
      case ('GET', '/v1/connectors'):
        ledger.requests.add(o);
        return _json(200, {
          'items': [
            for (final (id, name, kind) in [
              ...connectors,
              if (investment) ...investmentConnectors,
            ])
              {
                'id': id,
                'version': '1.0.0',
                'name': name,
                'residencies': ['UA'],
                'credential_kind': kind,
                'capabilities': [
                  'accounts',
                  if (investmentConnectors.any((c) => c.$1 == id))
                    'positions'
                  else
                    'statements',
                ],
                'rate_limit': {'requests': 1, 'per_seconds': 60},
                'min_interval_seconds': 300,
                if (id == 'ibkr_flex') 'fresh_interval_seconds': 900,
                'business': false,
              },
          ],
        });
      case ('GET', '/v1/connections'):
        ledger.requests.add(o);
        return _json(200, {'items': connections});
      case ('POST', '/v1/connections'):
        ledger.requests.add(o);
        final body = FakeAuthServer.bodyOf(o);
        if (connections.length >= connectionsMax) {
          return _problem(
            402,
            'entitlement.exceeded',
            entitlement: 'connections.max',
          );
        }
        final credentials = body['credentials']! as Map<String, Object?>;
        if (credentials['token'] == 'bad') {
          return _problem(422, 'connection.credentials_invalid');
        }
        if (_providerDown(credentials['token']) case final down?) return down;
        final id = 'conn-new-${connections.length}';
        _add(id, body['connector']! as String, 'active');
        connections.last.remove('last_sync_at');
        return _json(201, connections.last);
    }
    if (segments.length < 4) return ledger.adapter.respond(o);
    final id = segments[3];
    final action = segments.length > 4 ? segments[4] : null;
    switch ((o.method, segments[2], action)) {
      case ('GET', 'profiles', null):
        ledger.requests.add(o);
        final p = ledger.profiles.where((p) => p['id'] == id).firstOrNull;
        if (p == null) return problem(404, 'not_found')(o);
        return ResponseBody.fromString(
          jsonEncode(p),
          200,
          headers: {
            Headers.contentTypeHeader: ['application/json'],
            'etag': ['"1"'],
          },
        );
      case ('GET', 'profiles', 'regimes'):
        ledger.requests.add(o);
        return _json(200, {'items': const []});
      case ('GET', 'connections', null):
        ledger.requests.add(o);
        final c = connections.where((c) => c['id'] == id).firstOrNull;
        return c == null ? problem(404, 'not_found')(o) : _json(200, c);
      case ('DELETE', 'connections', null):
        ledger.requests.add(o);
        connections.removeWhere((c) => c['id'] == id);
        return FakeAuthServer.empty(204);
      case ('GET', 'connections', 'accounts'):
        ledger.requests.add(o);
        return _json(200, {'items': discovered[id] ?? const []});
      case ('PUT', 'connections', 'accounts'):
        ledger.requests.add(o);
        final body = FakeAuthServer.bodyOf(o);
        for (final item in (body['accounts']! as List).cast<Map>()) {
          final a = discovered[id]!.firstWhere(
            (a) => a['id'] == item['account_id'],
          );
          if (item['action'] == 'assign') {
            a
              ..['state'] = 'assigned'
              ..['profile_id'] = item['profile_id']
              ..['account_id'] = 'money-${a['id']}';
            ledger.accounts.add({
              'id': 'money-${a['id']}',
              'profile_id': item['profile_id'],
              'kind': a['kind'],
              'currency': a['currency'],
              'source': 'connection',
              'name': a['name'],
              'archived': false,
              'connection_id': id,
              'created_at': '2026-11-28T12:00:00Z',
            });
          } else {
            a['state'] = 'ignored';
          }
        }
        return _json(200, {'items': discovered[id]});
      case ('PUT', 'connections', 'credentials'):
        ledger.requests.add(o);
        final body = FakeAuthServer.bodyOf(o);
        final token = (body['credentials']! as Map)['token'];
        if (token == 'bad') {
          return _problem(422, 'connection.credentials_invalid');
        }
        if (_providerDown(token) case final down?) return down;
        if (token == 'other') {
          return _problem(
            422,
            'connection.credentials_mismatch',
            detail: mismatchDetail,
          );
        }
        final c = connections.firstWhere((c) => c['id'] == id);
        c['status'] = 'active';
        return _json(200, c);
      case ('POST', 'connections', 'sync-runs'):
        ledger.requests.add(o);
        final run = {
          'id': 'run-${runs.length + 1}',
          'connection_id': id,
          'trigger': 'manual',
          'status': 'queued',
          'run_after': '2026-11-28T12:00:00Z',
          'counts': {'fetched': 0, 'posted': 0, 'duplicates': 0, 'holds': 0},
          'created_at': '2026-11-28T12:00:00Z',
        };
        runs[run['id']! as String] = run;
        return _json(202, run);
      case ('GET', 'sync-runs', null):
        ledger.requests.add(o);
        final run = runs[id];
        if (run == null) return problem(404, 'not_found')(o);
        final error = syncError;
        switch (run['status']) {
          case 'queued':
            run['status'] = 'running';
            if (reportProgress) {
              run['counts'] = {
                'fetched': 5,
                'posted': 4,
                'duplicates': 0,
                'holds': 0,
              };
            }
          case 'running' when error != null:
            run
              ..['status'] = 'failed'
              ..['error_code'] = error;
          case 'running':
            run
              ..['status'] = 'succeeded'
              ..['counts'] = {
                'fetched': 3,
                'posted': 2,
                'duplicates': 1,
                'holds': 0,
              };
        }
        return _json(200, run);
    }
    return ledger.adapter.respond(o);
  }
}
