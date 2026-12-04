import 'dart:convert';

import 'package:dio/dio.dart';

import 'api_fakes.dart';
import 'auth_fakes.dart';
import 'operations_fakes.dart';

export 'operations_fakes.dart';

const fopAccountId = 'acc-fop';
const fopOutId = 'op-fop-out';
const incomeId = 'op-income';
const suggestedLinkId = 'link-suggested';
const confirmedLinkId = 'link-confirmed';
const importId = 'import-1';
const kasaId = 'acc-kasa';
const acquiringServiceId = 'svc-acquiring';
const acqPaymentId = 'op-acq-1';
const acqSecondId = 'op-acq-2';
const acqUnsettledId = 'op-acq-3';
const settlementId = 'op-settle';
const suggestedSettlementId = 'op-settle-2';
const settlementLinkId = 'link-acq';
const acqSuggestionId = 'link-acq-suggested';

/// [FakeOperationsServer] with the rest of the ledger: the capital of
/// `/v1/analytics/capital` (or `503 rates.unavailable` with
/// [ratesUnavailable]), account balances, links, the reconciliation list
/// and the statement import.
///
/// [transfers] adds a manual FOP account with a `-5000.00` outflow, a
/// personal `+5000.00` income (both older than the generated operations),
/// a suggestion between `op-1` and `op-mono` and a confirmed link between
/// `op-2` and `op-3`. [unreconciled] postings wait in the reconciliation
/// list, the oldest first. The import preview of a CSV has a proposed
/// mapping and four rows: 2 new, 3 duplicate, 4 invalid, 5 new (income);
/// [importExpired] answers its post with `410 import.expired`.
base class FakeLedgerServer extends FakeOperationsServer {
  FakeLedgerServer({
    super.count,
    bool transfers = false,
    int unreconciled = 0,
    bool business = false,
    this.ratesUnavailable = false,
  }) {
    if (transfers) {
      accounts.add({
        'id': fopAccountId,
        'profile_id': fopId,
        'kind': 'bank',
        'currency': 'UAH',
        'source': 'manual',
        'name': 'Рахунок ФОП',
        'archived': false,
        'created_at': '2026-11-27T12:00:00Z',
      });
      operations
        ..add(
          _op(fopOutId, fopAccountId, fopId, '-5000.00', 'expense', 'Вивід'),
        )
        ..add(
          _op(incomeId, cashId, personalId, '5000.00', 'income', 'Від ФОП'),
        );
      links
        ..add(
          _link(suggestedLinkId, 'suggested', [
            (operationId(1), cashId, '-1.00'),
            (monoOperationId, monoId, '1.00'),
          ]),
        )
        ..add(
          _link(confirmedLinkId, 'confirmed', [
            (operationId(2), cashId, '-2.00'),
            (operationId(3), monoId, '2.00'),
          ]),
        );
    }
    if (business) _addBusiness();
    for (var n = 1; n <= unreconciled; n++) {
      postings.add({
        'posting_id': 'posting-$n',
        'operation_id': operationId(n),
        'profile_id': personalId,
        'account_id': 'svc-in-transit',
        'scope': n.isEven ? 'acquiring' : 'in_transit',
        'amount': {'amount': '-$n.00', 'currency': n == 1 ? 'USD' : 'UAH'},
        'occurred_at': '2026-11-01T10:00:00Z',
        'local_date': '2026-11-01',
        'age_days': 40 - n ~/ 3,
      });
    }
  }

  bool ratesUnavailable;
  bool importExpired = false;

  /// The holdings part of the capital total and the unpriced instruments
  /// (contract 1.20).
  String holdingsTotal = '0.00';
  int unpriced = 0;

  /// The money part and the per-class parts of the capital total (contract
  /// 1.23); the money part is the whole total while [moneyTotal] is null.
  String? moneyTotal;
  List<Map<String, Object?>> capitalClasses = const [];

  final links = <Map<String, Object?>>[];
  final postings = <Map<String, Object?>>[];

  /// Receipts with an unmatched card payment (`/v1/reconciliation/receipts`).
  final unmatchedReceipts = <Map<String, Object?>>[];

  /// The default dashboard of a scope (contract 1.28): the server's
  /// defaults, plus the FOP turnover for the FOP profile.
  List<Map<String, Object?>> dashboardDefault(String scope) => [
    for (final type in [
      'capital',
      'cash_flow',
      'categories',
      'latest_transactions',
      if (scope == fopId) 'fop_turnover',
    ])
      {'type': type},
  ];

  /// Saved dashboard layouts by scope and their versions (`ETag` `"n"`);
  /// a scope without one shows [dashboardDefault] at version 1.
  final dashboards = <String, List<Map<String, Object?>>>{};
  final dashboardVersions = <String, int>{};

  /// The bodies and `If-Match` of every dashboard save.
  final dashboardSaves = <(String scope, String? ifMatch, Object? body)>[];

  /// The widget catalog of `GET /v1/dashboard/widgets`.
  List<Map<String, Object?>> dashboardCatalog = [
    for (final type in [
      'capital',
      'capital_trend',
      'cash_flow',
      'categories',
      'latest_transactions',
      'unreconciled',
      'connections_status',
    ])
      {
        'type': type,
        'scopes': ['all', 'personal', 'fop', 'tov', 'investment'],
        'defaults': const <String>[],
      },
    {
      'type': 'fop_turnover',
      'scopes': ['fop'],
      'defaults': ['fop'],
    },
    {
      'type': 'portfolio_structure',
      'scopes': ['all', 'investment'],
      'defaults': ['investment'],
    },
  ];

  Map<String, Object?> _dashboard(String scope) => {
    'scope': scope,
    'widgets': dashboards[scope] ?? dashboardDefault(scope),
    'default': !dashboards.containsKey(scope),
  };

  ResponseBody _dashboardResponse(String scope) => ResponseBody.fromString(
    jsonEncode(_dashboard(scope)),
    200,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
      'etag': ['"${dashboardVersions[scope] ?? 1}"'],
    },
  );

  /// Another device saves [widgets] for [scope], so the shown version is
  /// stale.
  void changeDashboardElsewhere(
    String scope,
    List<Map<String, Object?>> widgets,
  ) {
    dashboards[scope] = widgets;
    dashboardVersions[scope] = (dashboardVersions[scope] ?? 1) + 1;
  }

  static Map<String, Object?> _acquiring(
    String id,
    String gross,
    String fee,
    String net, {
    String rrn = '',
    String? settlementLinkId,
    String? settlementOperationId,
  }) => {
    ..._op(id, acquiringServiceId, fopId, gross, 'income', 'QR'),
    'source': 'monobank_qr',
    'acquiring': {
      'gross': gross,
      'fee': fee,
      'net': net,
      'rrn': rrn,
      'approval_code': rrn.isEmpty ? '' : 'A$rrn',
      'short_qr_id': 'QR01',
      'settlement_link_id': ?settlementLinkId,
      'settlement_operation_id': ?settlementOperationId,
    },
  };

  static Map<String, Object?> _receipt(
    String id,
    String total,
    List<Map<String, Object?>> payments, {
    String? operationId,
  }) => {
    'id': id,
    'profile_id': fopId,
    'connection_id': 'conn-checkbox',
    'type': 'sell',
    'fiscal_code': 'FN-$id',
    'occurred_at': '2026-10-01T10:00:00Z',
    'total': {'amount': total, 'currency': 'UAH'},
    'operation_id': ?operationId,
    'payments': payments,
  };

  /// The business details of DOM-50…DOM-55 in the ФОП profile: «Каса» with
  /// its balance; two monobank QR payments a bank inflow pays out under an
  /// automatic `acquiring` link, the first with a Checkbox receipt paid half
  /// in cash and half by card; a third payment only suggested for a second
  /// inflow; and one receipt whose card payment nothing matched.
  void _addBusiness() {
    accounts
      ..add({
        'id': fopAccountId,
        'profile_id': fopId,
        'kind': 'bank',
        'currency': 'UAH',
        'source': 'connection',
        'name': 'Рахунок ФОП',
        'archived': false,
        'created_at': '2026-11-27T12:00:00Z',
      })
      ..add({
        'id': kasaId,
        'profile_id': fopId,
        'kind': 'cash',
        'currency': 'UAH',
        'source': 'connection',
        'name': 'Каса',
        'archived': false,
        'created_at': '2026-11-27T12:00:00Z',
      });
    operations.addAll([
      {
        ..._acquiring(
          acqPaymentId,
          '1000.00',
          '13.00',
          '987.00',
          rrn: '123456789012',
          settlementLinkId: settlementLinkId,
          settlementOperationId: settlementId,
        ),
        'receipt': _receipt('rcpt-1', '1000.00', [
          {'method': 'cash', 'amount': '400.00'},
          {
            'method': 'card',
            'amount': '600.00',
            'rrn': '123456789012',
            'card_mask': '4444****1111',
            'operation_id': acqPaymentId,
          },
        ], operationId: 'op-kasa-1'),
      },
      _acquiring(
        acqSecondId,
        '500.00',
        '6.50',
        '493.50',
        settlementLinkId: settlementLinkId,
        settlementOperationId: settlementId,
      ),
      _acquiring(acqUnsettledId, '200.00', '2.60', '197.40'),
      {
        ..._op(settlementId, fopAccountId, fopId, '1480.50', 'transfer', ''),
        'counterparty': 'Universal Bank',
      },
      _op(suggestedSettlementId, fopAccountId, fopId, '197.40', 'transfer', ''),
    ]);
    links
      ..add(
        _link(settlementLinkId, 'auto', type: 'acquiring', [
          (acqPaymentId, acquiringServiceId, '987.00'),
          (acqSecondId, acquiringServiceId, '493.50'),
          (settlementId, fopAccountId, '1480.50'),
        ]),
      )
      ..add(
        _link(acqSuggestionId, 'suggested', type: 'acquiring', [
          (acqUnsettledId, acquiringServiceId, '197.40'),
          (suggestedSettlementId, fopAccountId, '197.40'),
        ]),
      );
    unmatchedReceipts.add(
      _receipt('rcpt-2', '350.00', [
        {
          'method': 'card',
          'amount': '350.00',
          'rrn': '999',
          'card_mask': '5555****2222',
        },
      ]),
    );
  }

  /// Uploads as the server got them: the form fields by name.
  final uploads = <Map<String, String>>[];

  /// Bodies of `POST /v1/imports/{id}/post`.
  final posts = <Map<String, Object?>>[];

  final _replays = <String, Map<String, Object?>>{};
  var _imports = 0;

  static Map<String, Object?> _op(
    String id,
    String accountId,
    String profileId,
    String amount,
    String kind,
    String description,
  ) => {
    'id': id,
    'profile_id': profileId,
    'account_id': accountId,
    'kind': kind,
    'status': 'posted',
    'occurred_at': '2026-10-01T10:00:00Z',
    'local_date': '2026-10-01',
    'amount': {'amount': amount, 'currency': 'UAH'},
    'category_source': 'default',
    'description': description,
    'counterparty': '',
    'note': '',
    'source': 'manual',
  };

  static Map<String, Object?> _link(
    String id,
    String status,
    List<(String, String, String)> legs, {
    String type = 'transfer',
    String? kind,
  }) => {
    'id': id,
    'type': type,
    'kind': ?kind,
    'status': status,
    'origin': 'auto',
    'created_at': '2026-11-28T12:00:00Z',
    'updated_at': '2026-11-28T12:00:00Z',
    'legs': [
      for (final (op, account, amount) in legs)
        {
          'operation_id': op,
          'profile_id': personalId,
          'account_id': account,
          'amount': {'amount': amount, 'currency': 'UAH'},
        },
    ],
  };

  ResponseBody _ok(int status, Object body) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );

  ResponseBody _problem(int status, String code, {String? detail}) =>
      ResponseBody.fromString(
        jsonEncode({
          'type': 'urn:fynona:problem:$code',
          'title': 'Problem',
          'status': status,
          'code': code,
          'detail': ?detail,
          'request_id': 'req-$status',
        }),
        status,
        headers: {
          Headers.contentTypeHeader: ['application/problem+json'],
          if (status == 503) 'retry-after': ['1'],
        },
      );

  ResponseBody _paged(RequestOptions o, List<Map<String, Object?>> all) {
    final limit = o.queryParameters['limit'] as int? ?? 50;
    final start = int.parse((o.queryParameters['cursor'] as String?) ?? '0');
    final end = start + limit < all.length ? start + limit : all.length;
    return _ok(200, {
      'items': all.sublist(start, end),
      if (end < all.length) 'next_cursor': '$end',
    });
  }

  String _capitalTotal(String scope) => scope == 'all' ? '12345.67' : '2345.67';

  Map<String, Object?> _capital(String scope) => {
    'scope': scope,
    'total': {'amount': _capitalTotal(scope), 'currency': 'UAH'},
    'date': '2026-11-28',
    'items': [
      {'amount': '10270.67', 'currency': 'UAH'},
      {'amount': '50.00', 'currency': 'USD'},
    ],
    'holdings_total': {'amount': holdingsTotal, 'currency': 'UAH'},
    'unpriced': unpriced,
    'money_total': {
      'amount': moneyTotal ?? _capitalTotal(scope),
      'currency': 'UAH',
    },
    'classes': capitalClasses,
    'rates': [
      {
        'base': 'USD',
        'quote': 'UAH',
        'date': '2026-11-28',
        'rate': '41.5',
        'source': 'fake_fixed',
      },
    ],
  };

  /// Analytics answers (contract 1.27): [analyticsEmpty] makes every period
  /// empty, [analyticsPartial] names a missing USD rate (and a missing
  /// price in the capital trend). The FOP turnover is [fopStatus] at
  /// [fopPercent] % of the group 3 limit; `not_applicable` has
  /// [fopReason]. Figures are in the asked currency, UAH by default.
  bool analyticsEmpty = false;
  bool analyticsPartial = false;
  String fopStatus = 'warning';
  String fopPercent = '85.00';
  String fopReason = 'no_regime';

  /// The totals of `/v1/transactions/totals`: [totalsCount] operations,
  /// in UAH and, with [totalsMultiCurrency], also in USD.
  int totalsCount = 3;
  bool totalsMultiCurrency = false;

  static Map<String, Object?> _m(String amount, String currency) => {
    'amount': amount,
    'currency': currency,
  };

  String _currency(Map<String, Object?> q) => q['currency'] as String? ?? 'UAH';

  List<Map<String, Object?>> get _missingRates => [
    if (analyticsPartial) {'currency': 'USD', 'date': '2026-11-03'},
  ];

  Map<String, Object?> _cashFlow(Map<String, Object?> q) {
    final cur = _currency(q);
    final scope = q['scope'] as String? ?? 'all';
    Map<String, Object?> bucket(
      String from,
      String to,
      String inflow,
      String outflow,
      String net,
    ) => {
      'from': from,
      'to': to,
      'inflow': _m(analyticsEmpty ? '0.00' : inflow, cur),
      'outflow': _m(analyticsEmpty ? '0.00' : outflow, cur),
      'net': _m(analyticsEmpty ? '0.00' : net, cur),
      if (scope != 'all') ...{
        'inter_profile_in': _m(analyticsEmpty ? '0.00' : '500.00', cur),
        'inter_profile_out': _m('0.00', cur),
      },
    };
    return {
      'scope': scope,
      'currency': cur,
      'from': q['from'] ?? '2026-11-01',
      'to': q['to'] ?? '2026-11-28',
      'interval': q['interval'] ?? 'month',
      'buckets': [
        bucket('2026-11-01', '2026-11-08', '12000.00', '8000.00', '4000.00'),
        bucket('2026-11-09', '2026-11-15', '3000.00', '9000.00', '-6000.00'),
        bucket('2026-11-16', '2026-11-22', '0.00', '0.00', '0.00'),
      ],
      'total': bucket(
        q['from'] as String? ?? '2026-11-01',
        q['to'] as String? ?? '2026-11-28',
        '15000.00',
        '17000.00',
        '-2000.00',
      ),
      'partial': analyticsPartial,
      'missing_rates': _missingRates,
    };
  }

  Map<String, Object?> _categoryTotals(Map<String, Object?> q) {
    final cur = _currency(q);
    Map<String, Object?> figures(String inflow, String outflow) => {
      'inflow': _m(inflow, cur),
      'outflow': _m(outflow, cur),
      'net': _m(inflow == '0.00' ? '-$outflow' : inflow, cur),
    };
    Map<String, Object?> row(
      String id,
      String name,
      String? parent,
      String? kind,
      (String, String) own,
      (String, String) total,
    ) => {
      'category_id': id,
      'profile_id': personalId,
      'parent_id': ?parent,
      'kind': ?kind,
      'name': name,
      'own': figures(own.$1, own.$2),
      'total': figures(total.$1, total.$2),
    };
    return {
      'scope': q['scope'] ?? 'all',
      'currency': cur,
      'from': q['from'] ?? '2026-11-01',
      'to': q['to'] ?? '2026-11-28',
      'inflow': _m(analyticsEmpty ? '0.00' : '1000.00', cur),
      'outflow': _m(analyticsEmpty ? '0.00' : '300.00', cur),
      'net': _m(analyticsEmpty ? '0.00' : '700.00', cur),
      'items': analyticsEmpty
          ? const <Object?>[]
          : [
              row(
                foodId,
                'Продукти',
                null,
                'expense',
                ('0.00', '200.00'),
                ('0.00', '300.00'),
              ),
              row(
                cafeId,
                'Кафе',
                foodId,
                'expense',
                ('0.00', '100.00'),
                ('0.00', '100.00'),
              ),
              row(
                salaryId,
                'Зарплата',
                null,
                'income',
                ('1000.00', '0.00'),
                ('1000.00', '0.00'),
              ),
            ],
      'partial': analyticsPartial,
      'missing_rates': _missingRates,
    };
  }

  Map<String, Object?> _capitalHistory(Map<String, Object?> q) {
    final cur = _currency(q);
    Map<String, Object?> point(String date, String total) => {
      'date': date,
      'total': _m(total, cur),
      'money_total': _m(total, cur),
      'holdings_total': _m('0.00', cur),
      'classes': const <Object?>[],
      'unpriced': 0,
    };
    return {
      'scope': q['scope'] ?? 'all',
      'currency': cur,
      'from': q['from'] ?? '2026-11-01',
      'to': q['to'] ?? '2026-11-28',
      'interval': q['interval'] ?? 'month',
      'points': analyticsEmpty
          ? const <Object?>[]
          : [
              point('2026-11-08', '10000.00'),
              point('2026-11-15', '12500.00'),
              point('2026-11-22', '12345.67'),
            ],
      'partial': analyticsPartial,
      'missing_rates': _missingRates,
      'missing_prices': [
        if (analyticsPartial) {'commodity': 'AAPL', 'date': '2026-11-15'},
      ],
    };
  }

  Map<String, Object?> _fopTurnover(String profileId, Map<String, Object?> q) {
    final asOf = q['as_of'] as String? ?? '2026-11-28';
    final applicable = fopStatus != 'not_applicable';
    return {
      'profile_id': profileId,
      'year': int.parse(asOf.substring(0, 4)),
      'as_of': asOf,
      'status': fopStatus,
      if (!applicable) 'reason': fopReason,
      'revenue': _m(applicable ? '8577391.65' : '0.00', 'UAH'),
      'months': const <Object?>[],
      'regimes': const <Object?>[],
      if (applicable) ...{
        'regime': 'fop_g3',
        'limit': {
          'id': 'limit-g3-2026',
          'regime': 'fop_g3',
          'effective_from': '2026-01-01',
          'annual_limit': _m('10091049.00', 'UAH'),
          'basis': 'min wage on 1 January × 1167',
          'source': 'Tax Code 291.4',
        },
        'percent': fopPercent,
      },
      'partial': analyticsPartial,
      'missing_rates': _missingRates,
    };
  }

  Map<String, Object?> _totals(Map<String, Object?> q) {
    final cur = _currency(q);
    return {
      'count': totalsCount,
      'items': totalsCount == 0
          ? const <Object?>[]
          : [
              {
                'currency': 'UAH',
                'count': totalsCount,
                'inflow': '1000.00',
                'outflow': '250.50',
                'net': '749.50',
              },
              if (totalsMultiCurrency)
                {
                  'currency': 'USD',
                  'count': 1,
                  'inflow': '0.00',
                  'outflow': '10.00',
                  'net': '-10.00',
                },
            ],
      'display': {
        'inflow': _m('1000.00', cur),
        'outflow': _m('665.50', cur),
        'net': _m('334.50', cur),
      },
      'partial': analyticsPartial,
      'missing_rates': _missingRates,
    };
  }

  Map<String, Object?> _import(String accountId, String format) => {
    'id': importId,
    'profile_id': personalId,
    'account_id': accountId,
    'format': format,
    'status': 'preview',
    'columns': ['Дата', 'Сума', 'Опис', 'Контрагент'],
    if (format == 'csv')
      'mapping': {
        'encoding': 'utf-8',
        'delimiter': ';',
        'decimal_separator': ',',
        'date_format': 'dd.MM.yyyy',
        'date_column': 'Дата',
        'amount_column': 'Сума',
        'description_column': 'Опис',
      },
    'created_at': '2026-11-28T12:00:00Z',
    'expires_at': '2026-11-28T13:00:00Z',
    'counts': {'new': 2, 'duplicate': 1, 'invalid': 1, 'posted': 0},
  };

  List<Map<String, Object?>> get _rows => [
    {
      'line': 2,
      'status': 'new',
      'occurred_at': '2026-11-20T10:00:00Z',
      'amount': {'amount': '-120.50', 'currency': 'UAH'},
      'description': 'АТБ',
      'counterparty': '',
      'category_id': uncategorisedId,
      'category_source': 'default',
    },
    {
      'line': 3,
      'status': 'duplicate',
      'reason': 'already_imported',
      'occurred_at': '2026-11-21T10:00:00Z',
      'amount': {'amount': '-1.00', 'currency': 'UAH'},
      'description': 'Операція 1',
      'counterparty': '',
    },
    {
      'line': 4,
      'status': 'invalid',
      'reason': 'amount_invalid',
      'detail': 'abc',
      'description': 'Зламаний рядок',
      'counterparty': '',
    },
    {
      'line': 5,
      'status': 'new',
      'occurred_at': '2026-11-22T10:00:00Z',
      'amount': {'amount': '1000.00', 'currency': 'UAH'},
      'description': 'Повернення',
      'counterparty': '',
      'category_id': uncategorisedId,
      'category_source': 'default',
    },
  ];

  ResponseBody? _replay(RequestOptions o) {
    final key = o.headers['Idempotency-Key'] as String?;
    final stored = _replays[key];
    return stored == null
        ? null
        : _ok(stored['status']! as int, stored['body']!);
  }

  ResponseBody _store(RequestOptions o, int status, Map<String, Object?> body) {
    final key = o.headers['Idempotency-Key'] as String?;
    if (key != null) _replays[key] = {'status': status, 'body': body};
    return _ok(status, body);
  }

  @override
  ResponseBody? respondMore(RequestOptions o) {
    final q = o.queryParameters;
    final segments = o.path.split('/');
    switch ((o.method, o.path)) {
      case ('GET', '/v1/analytics/capital'):
        if (ratesUnavailable) {
          return _problem(503, 'rates.unavailable', detail: 'НБУ недоступний');
        }
        return _ok(200, _capital(q['scope'] as String? ?? 'all'));
      case ('GET', '/v1/analytics/cash-flow'):
        return _ok(200, _cashFlow(q));
      case ('GET', '/v1/analytics/categories'):
        return _ok(200, _categoryTotals(q));
      case ('GET', '/v1/analytics/capital/history'):
        return _ok(200, _capitalHistory(q));
      case ('GET', '/v1/analytics/fop-turnover'):
        return _ok(200, _fopTurnover(q['profile_id']! as String, q));
      case ('GET', '/v1/transactions/totals'):
        return _ok(200, _totals(q));
      case ('GET', '/v1/dashboard'):
        return _dashboardResponse(q['scope']! as String);
      case ('PUT', '/v1/dashboard'):
        final scope = q['scope']! as String;
        final ifMatch = o.headers['If-Match'] as String?;
        dashboardSaves.add((scope, ifMatch, o.data));
        if (ifMatch == null) return _problem(428, 'precondition.required');
        if (ifMatch != '"${dashboardVersions[scope] ?? 1}"') {
          return _problem(412, 'precondition.failed');
        }
        final body = FakeAuthServer.bodyOf(o);
        changeDashboardElsewhere(scope, [
          for (final w in body['widgets']! as List)
            Map<String, Object?>.from(w as Map),
        ]);
        return _dashboardResponse(scope);
      case ('GET', '/v1/dashboard/widgets'):
        return _ok(200, {'items': dashboardCatalog});
      case ('GET', '/v1/links'):
        return _paged(o, [
          for (final l in links)
            if ((q['status'] == null || l['status'] == q['status']) &&
                (q['operation_id'] == null ||
                    (l['legs']! as List).any(
                      (leg) =>
                          (leg as Map)['operation_id'] == q['operation_id'],
                    )))
              l,
        ]);
      case ('POST', '/v1/links'):
        if (_replay(o) case final r?) return r;
        final body = FakeAuthServer.bodyOf(o);
        final ids = (body['operation_ids']! as List).cast<String>();
        final legs = [
          for (final id in ids)
            if (operations.where((t) => t['id'] == id).firstOrNull
                case final t?)
              (
                id,
                t['account_id']! as String,
                '${(t['amount']! as Map)['amount']}',
              ),
        ];
        final created = _link(
          'new-link-${links.length}',
          'confirmed',
          legs,
          type: body['kind'] == null ? 'transfer' : 'inter_profile',
          kind: body['kind'] as String?,
        );
        links.insert(0, created);
        return _store(o, 201, created);
      case ('GET', '/v1/reconciliation/receipts'):
        return _paged(o, unmatchedReceipts);
      case ('GET', '/v1/reconciliation'):
        return _paged(o, [
          for (final p in postings)
            if (q['scope'] == null || p['scope'] == q['scope']) p,
        ]);
      case ('POST', '/v1/imports'):
        if (_replay(o) case final r?) return r;
        final form = o.data as FormData;
        final fields = {
          for (final f in form.fields) f.key: f.value,
          for (final f in form.files)
            if (f.value.filename == null) f.key: '<value>',
          for (final f in form.files)
            if (f.value.filename != null) 'file': f.value.filename!,
        };
        uploads.add(fields);
        final account = accounts
            .where((a) => a['id'] == fields['account_id'])
            .firstOrNull;
        if (account == null) return problem(404, 'not_found')(o);
        if (account['source'] != 'manual') {
          return _problem(
            422,
            'request.unprocessable',
            detail: 'Імпорт лише для ручних рахунків',
          );
        }
        final format = fields['file']!.endsWith('.xlsx')
            ? 'privat24_xlsx'
            : 'csv';
        _imports++;
        return _store(o, 201, _import(account['id']! as String, format));
    }
    if (segments.length < 4) return null;
    final id = segments[3];
    final action = segments.length > 4 ? segments[4] : null;
    switch ((o.method, segments[2], action)) {
      case ('GET', 'accounts', 'balances'):
        return _ok(200, {
          'items': [
            {
              'amount': switch (id) {
                monoId => '50.00',
                kasaId => '1250.50',
                _ => '-7260.00',
              },
              'currency': id == monoId ? 'USD' : 'UAH',
            },
          ],
        });
      case ('POST', 'links', 'confirm' || 'reject'):
      case ('DELETE', 'links', null):
        final link = links.where((l) => l['id'] == id).firstOrNull;
        if (link == null) return problem(404, 'not_found')(o);
        link['status'] = switch (action) {
          'confirm' => 'confirmed',
          'reject' => 'rejected',
          _ => 'broken',
        };
        return o.method == 'DELETE'
            ? FakeAuthServer.empty(204)
            : _ok(200, link);
      case ('GET', 'imports', null):
        if (_imports == 0) return problem(404, 'not_found')(o);
        final account = uploads.last['account_id']!;
        final format = uploads.last['file']!.endsWith('.xlsx')
            ? 'privat24_xlsx'
            : 'csv';
        return _ok(200, {..._import(account, format), 'rows': _rows});
      case ('POST', 'imports', 'post'):
        if (importExpired) return _problem(410, 'import.expired');
        if (_replay(o) case final r?) return r;
        final body = FakeAuthServer.bodyOf(o);
        posts.add(body);
        final rows = body['rows'] as List? ?? const [2, 5];
        return _store(o, 200, {
          ..._import(uploads.last['account_id']!, 'csv'),
          'status': 'posted',
          'counts': {
            'new': 2,
            'duplicate': 1,
            'invalid': 1,
            'posted': rows.length,
          },
        });
    }
    return null;
  }
}
