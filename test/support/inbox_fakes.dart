import 'dart:convert';

import 'package:dio/dio.dart';

import 'api_fakes.dart';
import 'ledger_fakes.dart';

/// One inbox entry as `GET /v1/notifications` serves it; [n] orders them
/// (a bigger one is newer).
Map<String, Object?> inboxJson(
  int n, {
  String kind = 'connection_attention',
  Map<String, String> data = const {},
  bool read = false,
}) => {
  'id': 'note-$n',
  'kind': kind,
  'data': data,
  'title': 'Заголовок $n',
  'body': 'Текст $n',
  'created_at': DateTime.utc(2026, 12, 1, 9, n).toIso8601String(),
  'read_at': read ? DateTime.utc(2026, 12, 2).toIso8601String() : null,
};

/// The M7 inbox routes over a [FakeLedgerServer]: `GET /v1/notifications`
/// (cursor pages of [pageSize], `unread`), `POST /{id}/read` and
/// `/read-all`; the rest goes to [ledger]. The titles answer in the asked
/// `Accept-Language` by a prefix (`ru:`, `en:`; none for uk).
final class FakeInboxServer {
  FakeInboxServer({List<Map<String, Object?>>? items, FakeLedgerServer? ledger})
    : items = items ?? [],
      ledger = ledger ?? FakeLedgerServer();

  /// Newest first, as the server keeps them.
  final List<Map<String, Object?>> items;
  final FakeLedgerServer ledger;
  int pageSize = 20;

  /// While set, every inbox read fails with this status.
  int? failWith;

  /// Inbox requests in order.
  final requests = <RequestOptions>[];
  late final adapter = ScriptedAdapter(_respond);

  /// Inbox requests to [path] with [method].
  List<RequestOptions> to(String method, String path) => [
    for (final r in requests)
      if (r.method == method && r.path == path) r,
  ];

  /// A new notification arrives (newest first).
  void add(Map<String, Object?> item) => items.insert(0, item);

  ResponseBody _json(int status, Object body) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: ['application/json'],
    },
  );

  ResponseBody _respond(RequestOptions o) {
    if (!o.path.startsWith('/v1/notifications')) {
      return ledger.adapter.respond(o);
    }
    requests.add(o);
    final q = o.queryParameters;
    switch ((o.method, o.path)) {
      case ('GET', '/v1/notifications'):
        if (failWith case final status?) {
          return problem(status, 'internal')(o);
        }
        final language = o.headers['Accept-Language'] as String?;
        final prefix = language == null || language == 'uk' ? '' : '$language:';
        final unread = '${q['unread']}' == 'true';
        final all = [
          for (final i in items)
            if (!unread || i['read_at'] == null)
              {...i, 'title': '$prefix${i['title']}'},
        ];
        final limit = int.parse('${q['limit'] ?? pageSize}');
        final start = int.parse('${q['cursor'] ?? 0}');
        final end = (start + limit).clamp(0, all.length);
        return _json(200, {
          'items': all.sublist(start.clamp(0, all.length), end),
          if (end < all.length) 'next_cursor': '$end',
        });
      case ('POST', '/v1/notifications/read-all'):
        for (final i in items) {
          i['read_at'] ??= '2026-12-07T12:00:00Z';
        }
        return ResponseBody.fromString('', 204);
      case ('POST', final p) when p.endsWith('/read'):
        final id = p.split('/')[3];
        final item = items.where((i) => i['id'] == id).firstOrNull;
        if (item == null) return problem(404, 'not_found')(o);
        item['read_at'] ??= '2026-12-07T12:00:00Z';
        return ResponseBody.fromString('', 204);
    }
    return problem(404, 'not_found')(o);
  }
}
