import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fynona/api/api.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;

/// Answers every request with [respond] and counts the requests.
final class ScriptedAdapter implements HttpClientAdapter {
  ScriptedAdapter(this.respond);

  ResponseBody Function(RequestOptions options) respond;
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

/// `GET /v1/meta` of a server with contract [server], [minimum] and
/// [features] (Apple and Google sign-in off by default, as the server has).
ResponseBody Function(RequestOptions) meta({
  String server = contractVersion,
  String minimum = '1.0.0',
  Map<String, bool> features = const {
    'sign_in_apple': false,
    'sign_in_google': false,
  },
}) =>
    (_) => ResponseBody.fromString(
      jsonEncode({
        'server_version': '0.1.0',
        'api_version': 'v1',
        'contract_version': server,
        'min_contract_version': minimum,
        'environment': 'sandbox',
        'features': features,
        'update_url': 'https://fynona.app/download',
      }),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );

/// A problem response with [status] and [code].
ResponseBody Function(RequestOptions) problem(int status, String code) =>
    (_) => ResponseBody.fromString(
      jsonEncode({
        'type': 'urn:fynona:problem:$code',
        'title': 'Problem',
        'status': status,
        'code': code,
        'request_id': 'req-$status',
      }),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/problem+json'],
      },
    );

/// [account] as contract 1.18 serves it: a fake account without
/// `commodities` holds only its `currency`, and without `balances` it is at
/// [balances] (`{amount, currency}` items as the balances route returns
/// them), else at zero in its currency. A balance without `difference`
/// (contract 1.25) has none.
Map<String, Object?> accountJson(
  Map<String, Object?> account, [
  List<Map<String, Object?>>? balances,
]) => {
  ...account,
  'commodities': account['commodities'] ?? [account['currency']],
  'balances': [
    for (final b
        in (account['balances'] as List?)?.cast<Map<String, Object?>>() ??
            [
              for (final b
                  in balances ??
                      [
                        {'amount': '0.00', 'currency': account['currency']},
                      ])
                {'commodity': b['currency'], 'amount': b['amount']},
            ])
      {'difference': null, ...b},
  ],
};

/// The app's transport over [adapter], without real waiting between retries
/// unless [realSleep]. [declared] stands in for the contract version the
/// build was made against.
ApiTransport fakeApiTransport(
  HttpClientAdapter adapter, {
  String declared = contractVersion,
  bool realSleep = false,
}) => ApiTransport(
  baseUrl: 'https://api.test',
  clientVersion: clientVersion,
  platform: 'linux',
  declaredContractVersion: declared,
  adapter: adapter,
  sleep: realSleep ? null : (_) async {},
);
