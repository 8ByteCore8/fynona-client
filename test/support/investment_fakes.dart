import 'dart:convert';

import 'package:dio/dio.dart';

import 'api_fakes.dart';
import 'auth_fakes.dart';
import 'ledger_fakes.dart';

export 'ledger_fakes.dart';

const investId = 'prof-invest';
const brokerId = 'acc-broker';
const walletId = 'acc-wallet';
const acmeId = 'ins-acme';
const btcId = 'ins-btc';
const bondId = 'ins-bond';
const buyId = 'iop-buy';
const sellId = 'iop-sell';
const provisionalBuyId = 'iop-provisional-buy';

/// [FakeLedgerServer] with an investment profile «Інвестиції»: a manual
/// broker account (UAH, USD, ACME, BOND) holding 10 ACME bought at 1000.00
/// USD (priced manually at 120.00 USD) and 5 BOND without a price, and a
/// connected wallet holding 0.5 BTC (Coinbase). The capital counts the
/// holdings (holdings_total), split into money and classes as the server
/// apportioned them (deliberately not the holdings' display values), and
/// one unpriced instrument. Investment operations and prices are kept; a
/// quantity of `0` is refused with `422` on `quantity`, an ISIN
/// `US0000000000` with `409 instrument.duplicate`. The portfolio keeps its
/// targets; the calculator answers fixed trades per mode, or `402` while
/// [rebalanceAllowed] is false.
final class FakeInvestmentServer extends FakeLedgerServer {
  FakeInvestmentServer() {
    holdingsTotal = '5000.00';
    unpriced = 1;
    moneyTotal = '7345.67';
    capitalClasses = [
      {
        'class': 'crypto',
        'total': {'amount': '1200.01', 'currency': 'UAH'},
      },
      {
        'class': 'stock',
        'total': {'amount': '3799.99', 'currency': 'UAH'},
      },
    ];
    profiles.add({
      'id': investId,
      'template': 'investment',
      'name': 'Інвестиції',
      'residency': 'UA',
      'base_currency': 'UAH',
      'archived': false,
      'created_at': '2026-11-27T12:00:00Z',
    });
    accounts
      ..add(
        _custody(brokerId, 'Брокер', 'broker_cash', 'manual', [
          'UAH',
          'USD',
          'ACME',
          'BOND',
        ]),
      )
      ..add(
        _custody(walletId, 'Гаманець BTC', 'wallet', 'connection', [
          'UAH',
          'BTC',
        ]),
      );
  }

  final instruments = <Map<String, Object?>>[
    _instrument(acmeId, 'ACME', 'stock', 'Acme Corp', ticker: 'ACME'),
    _instrument(bondId, 'BOND', 'bond', 'ОВДП 2027', isin: 'UA4000227045'),
    _instrument(
      btcId,
      'BTC',
      'crypto',
      'Bitcoin',
      ticker: 'BTC',
      network: 'bitcoin',
      reference: true,
    ),
  ];

  final investmentOperations = <Map<String, Object?>>[];
  final prices = <Map<String, Object?>>[
    _price(acmeId, 'ACME', '110.00', '2026-11-27', 'manual'),
    _price(acmeId, 'ACME', '120.00', '2026-11-28', 'manual'),
    _price(btcId, 'BTC', '90000.00', '2026-11-28', 'coinbase'),
  ];

  /// Whether the lots of ACME include an oversold sale.
  bool oversold = true;

  /// Today's IBKR trade confirmations of ACME not yet in a statement: a
  /// provisional buy of 2 (its lot and holding part) and the sale.
  bool provisional = false;

  /// The saved targets of the investment profile and what they are by.
  List<Map<String, Object?>> targets = [];
  String? basis;

  /// Whether the plan has `investments.rebalance` (MON-1).
  bool rebalanceAllowed = true;

  /// A code `PUT targets` is refused with (`422`), when set.
  String? refuseTargets;

  /// What the source reported per `account/commodity`: the quantity, when
  /// and the difference to the book (INT-5, INT-6); none by default.
  final reports = <String, (String, String, String)>{};

  /// The tokens syncs found on the wallet (INT-6); none by default. A
  /// confirmed one joins the wallet's commodities and holdings; a confirmed
  /// one set to another state is `422`, an unknown id `404`.
  final discoveredAssets = <Map<String, Object?>>[];

  /// A code `PUT discovered-assets` is refused with (`422`), when set.
  String? refuseAsset;

  /// Adds a token found on [account] in [state] and returns its id.
  String discover(
    String symbol, {
    String account = walletId,
    String network = 'ethereum',
    String name = '',
    String quantity = '12.5',
    String state = 'discovered',
  }) {
    final id = 'da-${symbol.toLowerCase()}';
    discoveredAssets.add({
      'id': id,
      'account_id': account,
      'network': network,
      'contract': '0x${symbol.toLowerCase()}',
      'symbol': symbol,
      'name': name,
      'quantity': quantity,
      'state': state,
      'seen_at': '2026-11-28T12:00:00Z',
      'created_at': '2026-11-28T12:00:00Z',
      'updated_at': '2026-11-28T12:00:00Z',
    });
    return id;
  }

  /// `GET` and `PUT /v1/accounts/{id}/discovered-assets[/{asset_id}]`;
  /// null for another path.
  ResponseBody? _discoveredAssets(RequestOptions o) {
    final segments = o.path.split('/');
    if (segments.length < 5 || segments[2] != 'accounts') return null;
    if (segments[4] != 'discovered-assets') return null;
    final account = segments[3];
    if (segments.length == 5 && o.method == 'GET') {
      final state = o.queryParameters['state'];
      return _json(200, {
        'items': [
          for (final a in discoveredAssets)
            if (a['account_id'] == account &&
                (state == null ? a['state'] != 'ignored' : a['state'] == state))
              a,
        ],
      });
    }
    if (segments.length != 6 || o.method != 'PUT') return null;
    final asset = discoveredAssets
        .where((a) => a['id'] == segments[5] && a['account_id'] == account)
        .firstOrNull;
    if (asset == null) {
      return _refuse(404, 'not_found', '/asset_id', 'Не знайдено');
    }
    final state = FakeAuthServer.bodyOf(o)['state']! as String;
    if (refuseAsset case final code?) {
      return _refuse(422, code, '/state', 'Стан токена не змінено');
    }
    if (asset['state'] == 'confirmed' && state != 'confirmed') {
      return _refuse(
        422,
        'request.unprocessable',
        '/state',
        'Токен уже відстежується',
      );
    }
    asset
      ..['state'] = state
      ..['updated_at'] = '2026-11-28T12:30:00Z';
    if (state == 'confirmed') {
      asset['commodity'] = asset['symbol'];
      final wallet = accounts.firstWhere((a) => a['id'] == account);
      wallet['commodities'] = [
        ...wallet['commodities']! as List<Object?>,
        asset['symbol'],
      ];
    }
    return _json(200, asset);
  }

  static Map<String, Object?> _custody(
    String id,
    String name,
    String kind,
    String source,
    List<String> commodities,
  ) => {
    'id': id,
    'profile_id': investId,
    'kind': kind,
    'currency': 'UAH',
    'commodities': commodities,
    'source': source,
    'name': name,
    'archived': false,
    'created_at': '2026-11-27T12:00:00Z',
  };

  static Map<String, Object?> _instrument(
    String id,
    String commodity,
    String cls,
    String name, {
    String? isin,
    String? ticker,
    String? network,
    bool reference = false,
  }) => {
    'id': id,
    'commodity': commodity,
    'class': cls,
    'name': name,
    'scale': cls == 'crypto' ? 8 : 0,
    'isin': ?isin,
    'ticker': ?ticker,
    'network': ?network,
    'reference': reference,
    'created_at': '2026-11-27T12:00:00Z',
  };

  static Map<String, Object?> _price(
    String instrument,
    String commodity,
    String amount,
    String day,
    String source,
  ) => {
    'instrument_id': instrument,
    'commodity': commodity,
    'price': {'amount': amount, 'currency': 'USD'},
    'as_of': day,
    'source': source,
  };

  static Map<String, Object?> _money(String amount, String currency) => {
    'amount': amount,
    'currency': currency,
  };

  Map<String, Object?> _holding(
    String account,
    String commodity, {
    String? instrument,
    required String quantity,
    List<Map<String, Object?>> cost = const [],
    Map<String, Object?>? price,
    String? asOf,
    String? source,
    Map<String, Object?>? value,
    Map<String, Object?>? display,
    Map<String, Object?>? pnl,
    Map<String, Object?>? displayPnl,
  }) => {
    'account_id': account,
    'profile_id': investId,
    'commodity': commodity,
    'instrument_id': ?instrument,
    'quantity': quantity,
    'cost_basis': cost,
    'reported_quantity': reports['$account/$commodity']?.$1,
    'reported_at': reports['$account/$commodity']?.$2,
    'difference': reports['$account/$commodity']?.$3,
    'price': price,
    'price_as_of': asOf,
    'price_source': source,
    'value': value,
    'display_value': display,
    'unrealized_pnl': pnl,
    'display_unrealized_pnl': displayPnl,
    if (provisional && commodity == 'ACME') 'provisional_quantity': '2',
  };

  List<Map<String, Object?>> get _holdings => [
    _holding(
      brokerId,
      'UAH',
      quantity: '0.00',
      price: _money('1', 'UAH'),
      asOf: '2026-11-28',
      source: 'identity',
      value: _money('0.00', 'UAH'),
      display: _money('0.00', 'UAH'),
    ),
    _holding(
      brokerId,
      'ACME',
      instrument: acmeId,
      quantity: '10',
      cost: [_money('1000.00', 'USD')],
      price: _money('120.00', 'USD'),
      asOf: '2026-11-28',
      source: 'manual',
      value: _money('1200.00', 'USD'),
      display: _money('3800.00', 'UAH'),
      pnl: _money('200.00', 'USD'),
      displayPnl: _money('633.33', 'UAH'),
    ),
    _holding(
      brokerId,
      'BOND',
      instrument: bondId,
      quantity: '5',
      cost: [_money('5000.00', 'UAH')],
    ),
    _holding(
      walletId,
      'BTC',
      instrument: btcId,
      quantity: '0.50000000',
      price: _money('90000.00', 'USD'),
      asOf: '2026-11-28',
      source: 'coinbase',
      value: _money('45000.00', 'USD'),
      display: _money('1200.00', 'UAH'),
      pnl: _money('0.00', 'USD'),
      displayPnl: _money('0.00', 'UAH'),
    ),
    for (final a in discoveredAssets)
      if (a['state'] == 'confirmed')
        _holding(
          a['account_id']! as String,
          a['symbol']! as String,
          quantity: a['quantity']! as String,
        ),
  ];

  Map<String, Object?> get _lots => {
    'lots': [
      {
        'account_id': brokerId,
        'instrument_id': acmeId,
        'commodity': 'ACME',
        'operation_id': buyId,
        'source': 'manual',
        'acquired_at': '2026-11-20T12:00:00Z',
        'quantity': '10',
        'unit_cost': _money('100.00', 'USD'),
        'cost': _money('1000.00', 'USD'),
        'estimated_cost': false,
      },
      if (provisional)
        {
          'account_id': brokerId,
          'instrument_id': acmeId,
          'commodity': 'ACME',
          'operation_id': provisionalBuyId,
          'source': 'ibkr_flex',
          'acquired_at': '2026-11-28T15:00:00Z',
          'quantity': '2',
          'unit_cost': _money('120.00', 'USD'),
          'cost': _money('240.00', 'USD'),
          'estimated_cost': false,
          'provisional': true,
        },
    ],
    'sales': [
      {
        'account_id': brokerId,
        'instrument_id': acmeId,
        'commodity': 'ACME',
        'operation_id': sellId,
        'sold_at': '2026-11-25T12:00:00Z',
        'quantity': '3',
        'proceeds': _money('330.00', 'USD'),
        'matches': <Object?>[],
        'realized_pnl': <Object?>[],
        'oversold': oversold,
        if (oversold) 'oversold_quantity': '3',
      },
    ],
  };

  /// The wallet's BTC: one lot opened by a balance increase, its cost
  /// estimated at the snapshot's price (DOM-74).
  Map<String, Object?> get _walletLots => {
    'lots': [
      {
        'account_id': walletId,
        'instrument_id': btcId,
        'commodity': 'BTC',
        'operation_id': 'iop-wallet',
        'source': 'onchain_btc',
        'acquired_at': '2026-11-26T12:00:00Z',
        'quantity': '0.50000000',
        'unit_cost': _money('90000.00', 'USD'),
        'cost': _money('45000.00', 'USD'),
        'estimated_cost': true,
      },
    ],
    'sales': <Object?>[],
  };

  ResponseBody _json(int status, Object body) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
      'ETag': ['"1"'],
    },
  );

  ResponseBody _refuse(int status, String code, String field, String detail) =>
      ResponseBody.fromString(
        jsonEncode({
          'type': 'urn:fynona:problem:$code',
          'title': 'Problem',
          'status': status,
          'code': code,
          'request_id': 'req-$status',
          'errors': [
            {'field': field, 'code': 'rule', 'detail': detail},
          ],
        }),
        status,
        headers: {
          Headers.contentTypeHeader: ['application/problem+json'],
        },
      );

  /// The value and current weight of a class or an instrument held.
  static const _held = {
    'stock': ('3800.00', '76.00'),
    'crypto': ('1200.00', '24.00'),
    acmeId: ('3800.00', '76.00'),
    btcId: ('1200.00', '24.00'),
  };

  static const _commodities = {acmeId: 'ACME', btcId: 'BTC', bondId: 'BOND'};

  Map<String, Object?> get _portfolio {
    final byInstrument = basis == 'instrument';
    final targeted = {
      for (final t in targets) (t['instrument_id'] ?? t['class'])! as String,
    };
    Map<String, Object?> item(String id, String target) => {
      if (byInstrument) ...{
        'instrument_id': id,
        'commodity': _commodities[id],
      } else
        'class': id,
      'targeted': target != '0',
      'target_weight': target,
      'value': _money(_held[id]?.$1 ?? '0.00', 'UAH'),
      'weight': _held[id]?.$2 ?? '0.00',
    };
    return {
      'profile_id': investId,
      'basis': basis,
      'targets': [
        for (final t in targets)
          {
            ...t,
            if (t['instrument_id'] case final String id)
              'commodity': _commodities[id],
          },
      ],
      'currency': 'UAH',
      'date': '2026-11-28',
      'total': _money('5000.00', 'UAH'),
      'cash': _money('2345.67', 'UAH'),
      'allocation': [
        for (final t in targets)
          item(
            (t['instrument_id'] ?? t['class'])! as String,
            t['weight']! as String,
          ),
        for (final id in byInstrument ? [acmeId, btcId] : ['crypto', 'stock'])
          if (!targeted.contains(id)) item(id, '0'),
      ],
      'unpriced': [
        {
          'instrument_id': bondId,
          'commodity': 'BOND',
          'quantity': '5',
          'reason': 'no_price',
        },
      ],
    };
  }

  Map<String, Object?> _trade(
    String side,
    String instrument,
    String cls,
    String quantity,
    String price,
    String amount,
  ) => {
    'instrument_id': instrument,
    'commodity': _commodities[instrument],
    'class': cls,
    'side': side,
    'quantity': quantity,
    'price': _money(price, 'UAH'),
    'amount': _money(amount, 'UAH'),
  };

  Map<String, Object?> _calculation(Map<String, Object?> body) {
    final mode = body['mode']! as String;
    final trades = switch (mode) {
      'deposit' => [
        _trade('buy', acmeId, 'stock', '2', '380.000000000000000000', '760.00'),
        _trade(
          'buy',
          btcId,
          'crypto',
          '0.00010000',
          '2400000.000000000000000000',
          '240.00',
        ),
      ],
      'withdraw' => [
        _trade(
          'sell',
          acmeId,
          'stock',
          '3',
          '380.000000000000000000',
          '1140.00',
        ),
      ],
      _ => [
        _trade(
          'sell',
          acmeId,
          'stock',
          '3',
          '380.000000000000000000',
          '1140.00',
        ),
        _trade(
          'buy',
          btcId,
          'crypto',
          '0.00047000',
          '2400000.000000000000000000',
          '1128.00',
        ),
      ],
    };
    return {
      'profile_id': investId,
      'mode': mode,
      'currency': 'UAH',
      'date': '2026-11-28',
      'amount': _money(body['amount'] as String? ?? '0.00', 'UAH'),
      'min_trade_amount': _money('0.00', 'UAH'),
      'total': _money('5000.00', 'UAH'),
      'total_after': _money('5000.00', 'UAH'),
      'cash_left': _money('12.00', 'UAH'),
      'targets': [
        for (final t in targets)
          {
            ...t,
            'reachable': true,
            'value': _money('0.00', 'UAH'),
            'current_weight': '0.00',
            'value_after': _money('0.00', 'UAH'),
            'weight_after': '0.00',
          },
      ],
      'trades': trades,
      'unpriced': <Object?>[],
      'taxes_ignored': true,
    };
  }

  @override
  ResponseBody? respondMore(RequestOptions o) {
    if (_discoveredAssets(o) case final reply?) return reply;
    final q = o.queryParameters;
    switch ((o.method, o.path)) {
      case ('GET', '/v1/instruments'):
        return _json(200, {'items': instruments});
      case ('POST', '/v1/instruments'):
        final body = FakeAuthServer.bodyOf(o);
        if (body['isin'] == 'US0000000000') {
          return _refuse(409, 'instrument.duplicate', 'isin', 'Такий ISIN є');
        }
        final created = _instrument(
          'ins-new-${instruments.length}',
          'I${instruments.length}X',
          body['class']! as String,
          body['name']! as String,
          isin: body['isin'] as String?,
          ticker: body['ticker'] as String?,
        );
        instruments.add(created);
        return _json(201, created);
      case ('GET', '/v1/holdings'):
        return _json(200, {
          'currency': q['currency'] ?? 'UAH',
          'date': '2026-11-28',
          'items': [
            for (final h in _holdings)
              if (q['profile'] == null || q['profile'] == investId) h,
          ],
        });
      case ('GET', '/v1/portfolios/$investId/targets'):
        return _json(200, _portfolio);
      case ('PUT', '/v1/portfolios/$investId/targets'):
        final body = FakeAuthServer.bodyOf(o);
        if (refuseTargets case final code?) {
          return _refuse(422, code, '/targets', 'Цілі не прийнято');
        }
        targets = [
          for (final t in body['targets']! as List<Object?>)
            Map<String, Object?>.of(t! as Map<String, Object?>),
        ];
        basis = targets.isEmpty
            ? null
            : targets.first.containsKey('instrument_id')
            ? 'instrument'
            : 'class';
        return _json(200, _portfolio);
      case ('POST', '/v1/portfolios/$investId/rebalance-calculations'):
        if (!rebalanceAllowed) {
          return ResponseBody.fromString(
            jsonEncode({
              'type': 'urn:fynona:problem:entitlement.exceeded',
              'title': 'Entitlement exceeded',
              'status': 402,
              'code': 'entitlement.exceeded',
              'request_id': 'req-402',
              'entitlement': 'investments.rebalance',
            }),
            402,
            headers: {
              Headers.contentTypeHeader: ['application/problem+json'],
            },
          );
        }
        return _json(200, _calculation(FakeAuthServer.bodyOf(o)));
      case ('GET', '/v1/lots'):
        return _json(200, switch (q['instrument']) {
          acmeId => _lots,
          btcId => _walletLots,
          _ => {'lots': <Object?>[], 'sales': <Object?>[]},
        });
      case ('GET', '/v1/prices'):
        return _json(200, {
          'items': [
            for (final p in prices)
              if (p['instrument_id'] == q['instrument']) p,
          ],
        });
      case ('POST', '/v1/prices'):
        final body = FakeAuthServer.bodyOf(o);
        final instrument = instruments.firstWhere(
          (i) => i['id'] == body['instrument_id'],
        );
        final stored = {
          ..._price(
            instrument['id']! as String,
            instrument['commodity']! as String,
            '0',
            body['as_of']! as String,
            'manual',
          ),
          'price': body['price'],
        };
        prices.add(stored);
        return _json(201, stored);
      case ('GET', '/v1/investment-operations'):
        return _json(200, {
          'items': [
            for (final (id, type, flag) in [
              (buyId, 'buy', false),
              (sellId, 'sell', provisional),
              if (provisional) (provisionalBuyId, 'buy', true),
            ])
              if (q['instrument'] == acmeId)
                {
                  'id': id,
                  'profile_id': investId,
                  'account_id': brokerId,
                  'instrument_id': acmeId,
                  'commodity': 'ACME',
                  'type': type,
                  'occurred_at': '2026-11-28T15:00:00Z',
                  'fee': '0',
                  'description': '',
                  'note': '',
                  'source': flag ? 'ibkr_flex' : 'manual',
                  if (flag) 'provisional': true,
                },
            ...investmentOperations,
          ],
        });
      case ('POST', '/v1/investment-operations'):
        final body = FakeAuthServer.bodyOf(o);
        if (body['quantity'] == '0') {
          return _refuse(
            422,
            'request.unprocessable',
            '/quantity',
            'Кількість має бути більшою за нуль',
          );
        }
        final account = accounts.firstWhere(
          (a) => a['id'] == body['account_id'],
        );
        final instrument = instruments.firstWhere(
          (i) => i['id'] == body['instrument_id'],
        );
        if (!(account['commodities']! as List).contains(
          instrument['commodity'],
        )) {
          return _refuse(
            422,
            'request.unprocessable',
            '/instrument_id',
            'Інструмента немає в рахунку',
          );
        }
        final booked = {
          'id': 'iop-new-${investmentOperations.length}',
          'profile_id': investId,
          'account_id': account['id'],
          'instrument_id': instrument['id'],
          'commodity': instrument['commodity'],
          'type': body['type'],
          'occurred_at': body['occurred_at'],
          'quantity': ?body['quantity'],
          'amount': ?body['amount'],
          'fee': body['fee'] ?? '0',
          'description': '',
          'note': '',
          'source': 'manual',
        };
        investmentOperations.add(booked);
        return _json(201, booked);
    }
    final segments = o.path.split('/');
    if (segments.length == 4 && segments[2] == 'accounts') {
      final account = accounts.where((a) => a['id'] == segments[3]).firstOrNull;
      if (account != null && account['profile_id'] == investId) {
        if (o.method == 'PATCH') {
          final body = FakeAuthServer.bodyOf(o);
          if (body['commodities'] case final List<Object?> set) {
            account['commodities'] = set;
          }
        }
        return _json(200, accountJson(account));
      }
    }
    return super.respondMore(o);
  }
}
