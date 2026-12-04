// Вивантаження (API-33, API-34, MON-3, MON-4): the list with its states, the
// new-export form pre-filled from Операції, progress by `export.ready` and by
// polling when the event is lost, the download through a signed link that is
// refreshed when it expired, and the formats a plan does not allow.
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fynona/finance/exports.dart';
import 'package:fynona/finance/operations.dart';
import 'package:fynona/screens/account/subscription_screen.dart';
import 'package:fynona/screens/exports_screen.dart';
import 'package:fynona/screens/more_screen.dart';
import 'package:fynona/screens/operations_screen.dart';
import 'package:fynona/shell/download.dart';
import 'package:fynona/shell/live_updates.dart';
import 'package:fynona/shell/router.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;
import 'package:material_ui/material_ui.dart';

import 'semantics_test.dart' show unlabelledInteractiveNodes;
import 'support/api_fakes.dart';
import 'support/auth_fakes.dart';
import 'support/connections_fakes.dart';
import 'support/event_fakes.dart';
import 'support/harness.dart';

const _exportId = '0193a1b2-0000-7000-8000-00000000e001';
final _fileBytes = utf8.encode('[{"transaction_id":"x"}]');

/// The ledger plus `/v1/exports`, `/v1/entitlements` and `/v1/plans`.
final class FakeExportsServer extends FakeLedgerServer {
  FakeExportsServer({this.formats = const ['json']});

  /// The formats of the plan's `exports` entitlement; null fails the read.
  List<String>? formats;

  final exports = <Map<String, Object?>>[];

  /// Answers of the file route before the file: (status, code).
  final fileRefusals = <(int, String)>[];

  /// Formats the server answers with `402`, whatever the client shows.
  Set<String> refused = {};

  int _links = 0;

  /// A fresh signed link, valid [valid] from now.
  void sign(
    Map<String, Object?> export, {
    Duration valid = const Duration(minutes: 10),
  }) {
    final id = export['id']! as String;
    _links++;
    export['download_url'] =
        '/v1/exports/$id/file?expires=$_links&signature=s$_links';
    export['download_expires_at'] = DateTime.now()
        .toUtc()
        .add(valid)
        .toIso8601String();
  }

  /// Finishes export [id] as [status].
  void finish(String id, {String status = 'succeeded', String? error}) {
    final e = exports.firstWhere((e) => e['id'] == id);
    e['status'] = status;
    e['finished_at'] = '2026-12-04T10:01:00Z';
    if (status == 'succeeded') {
      e['rows'] = 3;
      e['expires_at'] = '2026-12-05T10:01:00Z';
      e['filename'] = 'fynona-transactions-2026-12-04-0193a1b2.${e['format']}';
      sign(e);
    } else {
      e['error_code'] = error ?? 'export.failed';
    }
  }

  static Map<String, Object?> export(
    String id, {
    String format = 'json',
    String status = 'queued',
  }) => {
    'id': id,
    'format': format,
    'language': 'uk',
    'status': status,
    'created_at': '2026-12-04T10:00:00Z',
  };

  ResponseBody _json(int status, Object body, {bool problem = false}) =>
      ResponseBody.fromString(
        jsonEncode(body),
        status,
        headers: {
          Headers.contentTypeHeader: [
            problem ? 'application/problem+json' : 'application/json',
          ],
        },
      );

  ResponseBody _refuse(int status, String code, {String? entitlement}) =>
      _json(status, {
        'type': 'urn:fynona:problem:$code',
        'title': 'Problem',
        'status': status,
        'code': code,
        'request_id': 'req-$status',
        'entitlement': ?entitlement,
      }, problem: true);

  Map<String, Object?> get _plan => {
    'plan': 'free',
    'entitlements': {'profiles.max': 1, 'exports': formats},
  };

  @override
  ResponseBody? respondMore(RequestOptions o) {
    final segments = o.path.split('/');
    switch ((o.method, o.path)) {
      case ('GET', '/v1/entitlements'):
        if (formats == null) return _refuse(500, 'internal');
        return _json(200, _plan);
      case ('GET', '/v1/plans'):
        return _json(200, {
          'items': [
            {
              'code': 'free',
              'name': 'Free',
              'entitlements': _plan['entitlements'],
            },
            {
              'code': 'pro',
              'name': 'Pro',
              'entitlements': {
                'profiles.max': 5,
                'exports': ['xlsx', 'ods', 'json', 'pdf', 'ofx'],
              },
            },
          ],
        });
      case ('GET', '/v1/exports'):
        return _json(200, {'items': exports.reversed.toList()});
      case ('POST', '/v1/exports'):
        final body = FakeAuthServer.bodyOf(o);
        final format = body['format']! as String;
        if (refused.contains(format) ||
            (formats != null && !formats!.contains(format))) {
          return _refuse(402, 'entitlement.exceeded', entitlement: 'exports');
        }
        final created = export(_exportId, format: format);
        exports.add(created);
        return _json(202, created);
    }
    if (segments.length >= 4 && segments[2] == 'exports') {
      final id = segments[3];
      final e = exports.where((e) => e['id'] == id).firstOrNull;
      if (e == null) return _refuse(404, 'not_found');
      if (o.method == 'GET' && segments.length == 4) {
        // Every read of a kept file carries a fresh link (API-34).
        if (e['download_url'] != null) sign(e);
        return _json(200, e);
      }
      if (o.method == 'GET' && segments.length == 5 && segments[4] == 'file') {
        if (fileRefusals.isNotEmpty) {
          final (status, code) = fileRefusals.removeAt(0);
          return _refuse(status, code);
        }
        return ResponseBody.fromBytes(
          _fileBytes,
          200,
          headers: {
            Headers.contentTypeHeader: ['application/octet-stream'],
          },
        );
      }
    }
    return super.respondMore(o);
  }
}

late FakeExportsServer server;
late FakeLiveEvents events;
late List<(Download, Uint8List?)> saved;

Future<void> pumpAt(
  WidgetTester tester,
  String at, {
  Duration poll = const Duration(hours: 1),
  Size size = const Size(390, 844),
}) async {
  await pumpApp(
    tester,
    size: size,
    initialLocation: at,
    transport: fakeApiTransport(server.adapter),
    events: events,
    settle: false,
    overrides: [
      exportsPollIntervalProvider.overrideWithValue(poll),
      downloadSaverProvider.overrideWithValue((download) async {
        final bytes = await download.bytes();
        saved.add((download, bytes));
        return '/home/user/Downloads/${download.name}';
      }),
    ],
  );
  await settle(tester);
}

/// Lets a second of frames pass: a pending export's spinner never settles.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> tapKey(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key).first);
  await settle(tester);
  await tester.tap(find.byKey(key).first);
  await settle(tester);
}

int exportReads() => server.to('GET', '/v1/exports').length;

void main() {
  setUp(() {
    server = FakeExportsServer();
    events = FakeLiveEvents();
    saved = [];
  });

  group('route and list (API-33)', () {
    testWidgets('«Вивантаження» in Ще opens the list; empty says so', (
      tester,
    ) async {
      await pumpAt(tester, morePath);
      await tapKey(tester, moreEntryKey(exportsPath));
      expect(find.byType(ExportsScreen), findsOneWidget);
      expect(find.byKey(exportsEmptyKey), findsOneWidget);
      expect(find.text('Вивантажень ще немає.'), findsOneWidget);
    });

    testWidgets('each export shows its state and a failure its reason', (
      tester,
    ) async {
      server.exports
        ..add(FakeExportsServer.export('e-queued'))
        ..add(FakeExportsServer.export('e-running', status: 'running'))
        ..add(FakeExportsServer.export('e-big', format: 'xlsx'))
        ..add(FakeExportsServer.export('e-broken', format: 'pdf'))
        ..add(FakeExportsServer.export(_exportId));
      server
        ..finish('e-big', status: 'failed', error: 'export.too_large')
        ..finish('e-broken', status: 'failed')
        ..finish(_exportId);
      await pumpAt(tester, exportsPath);
      String subtitle(String id) =>
          (tester.widget<ListTile>(find.byKey(exportRowKey(id))).subtitle!
                  as Text)
              .data!;
      expect(subtitle('e-queued'), 'У черзі');
      expect(subtitle('e-running'), 'Готуємо файл…');
      expect(
        subtitle('e-big'),
        'Забагато операцій: понад 50 000. Звузьте період або фільтри.',
      );
      expect(
        subtitle('e-broken'),
        'Не вдалося підготувати файл. Спробуйте ще раз.',
      );
      expect(subtitle(_exportId), 'Готово, рядків: 3');
      expect(find.byKey(exportDownloadKey(_exportId)), findsOneWidget);
      expect(find.byKey(exportDownloadKey('e-big')), findsNothing);
      expect(find.byKey(exportDownloadKey('e-queued')), findsNothing);
      expect(unlabelledInteractiveNodes(tester), isEmpty);
    });
  });

  group('new export (API-33)', () {
    testWidgets('Операції «Вивантажити» pre-fills the current filters', (
      tester,
    ) async {
      await pumpAt(tester, operationsPath);
      final container = ProviderScope.containerOf(
        tester.element(find.byKey(operationExportKey)),
      );
      container
          .read(operationFilterProvider.notifier)
          .set(
            OperationFilter(
              accountId: cashId,
              kind: OperationKind.expense,
              from: '2026-11-01',
              to: '2026-11-30',
            ),
          );
      await settle(tester);
      // The header row, as it is: scrolling would fold it under the title.
      await tester.tap(find.byKey(operationExportKey));
      await settle(tester);
      expect(find.byType(NewExportScreen), findsOneWidget);
      expect(find.text('Готівка'), findsOneWidget);
      await tapKey(tester, exportSubmitKey);

      final post = server.to('POST', '/v1/exports').single;
      expect(FakeAuthServer.bodyOf(post), {
        'format': 'json',
        'account_id': cashId,
        'from': '2026-11-01',
        'to': '2026-11-30',
        'kind': 'expense',
      });
      expect(post.headers['Accept-Language'], 'uk');
      expect(post.headers['Idempotency-Key'], isNotNull);
      // Back on the list, the new export is waiting.
      expect(find.byType(ExportsScreen), findsOneWidget);
      expect(find.byKey(exportRowKey(_exportId)), findsOneWidget);
      expect(find.text('У черзі'), findsOneWidget);
    });

    testWidgets('`export.ready` shows the result at once', (tester) async {
      server.exports.add(FakeExportsServer.export(_exportId));
      await pumpAt(tester, exportsPath);
      expect(find.text('У черзі'), findsOneWidget);
      final before = exportReads();
      server.finish(_exportId);
      events.send('export', _exportId, type: 'export.ready');
      await flushSocket(tester);
      await tester.pump(liveCoalesceWindow);
      await settle(tester);
      expect(exportReads(), before + 1);
      expect(find.text('Готово, рядків: 3'), findsOneWidget);
    });

    testWidgets('a lost event: polling finds the result, then stops', (
      tester,
    ) async {
      server.exports.add(FakeExportsServer.export(_exportId));
      events.available = false;
      await pumpAt(tester, exportsPath, poll: const Duration(seconds: 5));
      final before = exportReads();
      await tester.pump(const Duration(seconds: 5));
      await settle(tester);
      expect(exportReads(), before + 1);
      expect(find.text('У черзі'), findsOneWidget);

      server.finish(_exportId, status: 'failed', error: 'export.too_large');
      await tester.pump(const Duration(seconds: 5));
      await settle(tester);
      expect(exportReads(), before + 2);
      expect(
        find.text(
          'Забагато операцій: понад 50 000. Звузьте період або фільтри.',
        ),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 20));
      await settle(tester);
      expect(exportReads(), before + 2);
    });
  });

  group('download (API-34)', () {
    testWidgets('a fresh link is saved as the server named the file', (
      tester,
    ) async {
      server.exports.add(FakeExportsServer.export(_exportId));
      server.finish(_exportId);
      await pumpAt(tester, exportsPath);
      await tapKey(tester, exportDownloadKey(_exportId));
      final (download, bytes) = saved.single;
      expect(download.name, 'fynona-transactions-2026-12-04-0193a1b2.json');
      expect(download.mimeType, 'application/json');
      expect(
        download.url.toString(),
        'https://api.test/v1/exports/$_exportId/file?expires=1&signature=s1',
      );
      expect(bytes, _fileBytes);
      expect(server.to('GET', '/v1/exports/$_exportId'), isEmpty);
      expect(
        find.text(
          'Збережено: /home/user/Downloads/'
          'fynona-transactions-2026-12-04-0193a1b2.json',
        ),
        findsOneWidget,
      );
    });

    testWidgets('an expired link is read again before the download', (
      tester,
    ) async {
      server.exports.add(FakeExportsServer.export(_exportId));
      server.finish(_exportId);
      server.sign(server.exports.single, valid: const Duration(minutes: -1));
      await pumpAt(tester, exportsPath);
      await tapKey(tester, exportDownloadKey(_exportId));
      expect(server.to('GET', '/v1/exports/$_exportId'), hasLength(1));
      final (download, bytes) = saved.single;
      expect(download.url.queryParameters['signature'], 's3');
      expect(bytes, _fileBytes);
      final file = server.to('GET', '/v1/exports/$_exportId/file').single;
      expect(file.queryParameters['signature'], 's3');
    });

    testWidgets('a link the server refuses is read again once', (tester) async {
      server.exports.add(FakeExportsServer.export(_exportId));
      server.finish(_exportId);
      server.fileRefusals.add((410, 'export.link_expired'));
      await pumpAt(tester, exportsPath);
      await tapKey(tester, exportDownloadKey(_exportId));
      expect(server.to('GET', '/v1/exports/$_exportId'), hasLength(1));
      expect(server.to('GET', '/v1/exports/$_exportId/file'), hasLength(2));
      expect(saved.single.$2, _fileBytes);
    });

    testWidgets('a purged file says so', (tester) async {
      server.exports.add(FakeExportsServer.export(_exportId));
      server.finish(_exportId);
      server.fileRefusals
        ..add((410, 'export.expired'))
        ..add((410, 'export.expired'));
      await pumpAt(tester, exportsPath);
      await tapKey(tester, exportDownloadKey(_exportId));
      expect(saved, isEmpty);
      expect(
        find.text('Файл більше не зберігається. Почніть нове вивантаження.'),
        findsOneWidget,
      );
    });
  });

  group('plan (MON-3, MON-4)', () {
    testWidgets('Free: only JSON is offered; a locked format shows the plan '
        'offer and starts nothing', (tester) async {
      await pumpAt(tester, newExportPath);
      for (final f in ['xlsx', 'ods', 'pdf', 'ofx']) {
        expect(
          find.descendant(
            of: find.byKey(exportFormatKey(f)),
            matching: find.byIcon(Icons.lock_outline_rounded),
          ),
          findsOneWidget,
          reason: f,
        );
      }
      final json = tester.widget<ChoiceChip>(
        find.byKey(exportFormatKey('json')),
      );
      expect(json.selected, isTrue);
      await tapKey(tester, exportFormatKey('pdf'));
      expect(find.byKey(planOfferKey), findsOneWidget);
      expect(find.text('Pro'), findsOneWidget);
      expect(server.to('POST', '/v1/exports'), isEmpty);
    });

    testWidgets('a 402 from the server shows the same offer', (tester) async {
      // The plan could not be read: the client locks nothing and the server
      // decides (MON-3).
      server.formats = null;
      server.refused = {'xlsx'};
      await pumpAt(tester, newExportPath);
      expect(find.byIcon(Icons.lock_outline_rounded), findsNothing);
      await tapKey(tester, exportFormatKey('xlsx'));
      await tapKey(tester, exportSubmitKey);
      expect(server.to('POST', '/v1/exports'), hasLength(1));
      expect(find.byKey(planOfferKey), findsOneWidget);
      expect(find.byType(NewExportScreen), findsOneWidget);
    });
  });
}
