@Tags(['e2e'])
library;

import 'dart:convert';
import 'dart:io' as io;

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

import 'support/e2e.dart';

/// End to end against a running sandbox server (M6 transaction exports,
/// API-33, API-34, card client-e2e): the Free plan exports JSON only and
/// is `402` for the other formats (MON-4); with the plan granted by the
/// operator hook each of the five formats is built and downloaded by its
/// signed link without a bearer token, and a tampered link is refused with
/// `403 export.link_invalid`.
///
/// A link expires 10 minutes after it was read and only the server can sign
/// one, so `410 export.link_expired` is left to the server's tests; a link
/// whose expiry was moved is a tampered one.
///
/// ```sh
/// FYNONA_API_URL=http://127.0.0.1:8080 FYNONA_SERVER_LOG=/path/to/server.log \
/// FYNONA_E2E_PLAN_HOOK=/path/to/hook dart test test/e2e_exports_test.dart
/// ```
void main() {
  final e2e = E2e.fromEnvironment();

  /// GET of [link] (relative to the API base) without a bearer token: the
  /// status and the body. A failure names only the path: the query holds the
  /// link's signature.
  Future<(int, List<int>)> fetch(String link) async {
    final client = io.HttpClient();
    try {
      final request = await client.getUrl(Uri.parse('${e2e.baseUrl}$link'));
      final response = await request.close();
      final body = await response.expand((chunk) => chunk).toList();
      return (response.statusCode, body);
    } on Object catch (error) {
      fail('GET ${Uri.parse(link).path} failed: ${error.runtimeType}');
    } finally {
      client.close(force: true);
    }
  }

  test(
    'Free exports JSON only; each format downloads by its signed link; a '
    'tampered link is refused',
    () async {
      final transport = e2e.transport();
      final email = e2e.email('exports');
      await e2e.signUp(transport, email);
      final profile = await transport.call(
        (api) => api.profiles.createProfile(
          idempotencyKey: UuidV7().next(),
          body: const FinanceProfileCreate(
            template: ProfileTemplate.personal,
            name: 'Особистий',
          ),
        ),
      );
      final account = await transport.call(
        (api) => api.accounts.createAccount(
          idempotencyKey: UuidV7().next(),
          body: AccountCreate(
            profileId: profile.id,
            kind: AccountKind.bank,
            currency: 'UAH',
            name: 'Картка',
          ),
        ),
      );
      for (final (kind, amount, text) in [
        (TransactionCreateKind.income, '1500.00', 'Зарплата'),
        (TransactionCreateKind.expense, '120.50', 'Кава та «круасан»'),
      ]) {
        await transport.call(
          (api) => api.transactions.createTransaction(
            idempotencyKey: UuidV7().next(),
            body: TransactionCreate(
              accountId: account.id,
              kind: kind,
              amount: WireDecimal.parse(amount),
              occurredAt: DateTime.now().toUtc().subtract(
                const Duration(hours: 1),
              ),
              description: text,
            ),
          ),
        );
      }

      /// Starts an export of the profile and waits until it is built.
      Future<TransactionExport> export(ExportFormat format) async {
        var job = await transport.call(
          (api) => api.exports.createTransactionExport(
            idempotencyKey: UuidV7().next(),
            acceptLanguage: 'uk',
            body: TransactionExportRequest(
              format: format,
              profileId: profile.id,
            ),
          ),
        );
        final deadline = DateTime.now().add(const Duration(seconds: 60));
        while (job.status == TransactionExportStatus.queued ||
            job.status == TransactionExportStatus.running) {
          if (DateTime.now().isAfter(deadline)) {
            fail('the ${format.toJson()} export is still ${job.status}');
          }
          await Future<void>.delayed(const Duration(milliseconds: 300));
          final id = job.id;
          job = await transport.call(
            (api) => api.exports.getTransactionExport(id: id),
          );
        }
        expect(
          job.status,
          TransactionExportStatus.succeeded,
          reason: '${format.toJson()}: ${job.errorCode?.toJson()}',
        );
        expect(job.rows, 2);
        // Compare without the query: it holds the signature.
        final link = Uri.parse(job.downloadUrl!);
        expect(link.path, '/v1/exports/${job.id}/file');
        expect(link.hasQuery, isTrue, reason: 'the link is signed');
        return job;
      }

      // Free: JSON only.
      final json = await export(ExportFormat.json);
      final (jsonStatus, jsonBody) = await fetch(json.downloadUrl!);
      expect(jsonStatus, 200);
      final rows = jsonDecode(utf8.decode(jsonBody)) as List<Object?>;
      expect(rows, hasLength(2));
      final texts = {
        for (final r in rows.cast<Map<String, Object?>>()) r['description'],
      };
      expect(texts, {'Зарплата', 'Кава та «круасан»'});
      for (final format in [
        ExportFormat.xlsx,
        ExportFormat.ods,
        ExportFormat.pdf,
        ExportFormat.ofx,
      ]) {
        await expectLater(
          transport.call(
            (api) => api.exports.createTransactionExport(
              idempotencyKey: UuidV7().next(),
              body: TransactionExportRequest(
                format: format,
                profileId: profile.id,
              ),
            ),
          ),
          throwsA(
            isA<EntitlementExceededException>()
                .having((e) => e.status, 'status', 402)
                .having((e) => e.entitlement, 'entitlement', 'exports'),
          ),
          reason: format.toJson(),
        );
      }
      print('free plan: json exported, the other formats 402');

      // With the plan every format is built and downloads.
      await e2e.operatorOk([email]);
      bool opensWith(List<int> body, String magic) =>
          body.length >= magic.length &&
          latin1.decode(body.sublist(0, magic.length)) == magic;
      final magic = {
        ExportFormat.xlsx: 'PK',
        ExportFormat.ods: 'PK',
        ExportFormat.json: '[',
        ExportFormat.pdf: '%PDF',
        ExportFormat.ofx: 'OFXHEADER',
      };
      TransactionExport? last;
      for (final MapEntry(key: format, value: head) in magic.entries) {
        final job = await export(format);
        final (status, body) = await fetch(job.downloadUrl!);
        expect(status, 200, reason: format.toJson());
        expect(
          opensWith(body, head),
          isTrue,
          reason: '${format.toJson()} starts with $head',
        );
        print('${format.toJson()}: ${body.length} bytes, ${job.filename}');
        last = job;
      }

      // A tampered link: another signature, or a moved expiry.
      final link = Uri.parse(last!.downloadUrl!);
      final signature = link.queryParameters['signature']!;
      final expires = int.parse(link.queryParameters['expires']!);
      final flipped = signature.endsWith('A')
          ? '${signature.substring(0, signature.length - 1)}B'
          : '${signature.substring(0, signature.length - 1)}A';
      for (final (tampering, tampered) in [
        (
          'another signature',
          link.replace(
            queryParameters: {'expires': '$expires', 'signature': flipped},
          ),
        ),
        (
          'a moved expiry',
          link.replace(
            queryParameters: {
              'expires': '${expires + 3600}',
              'signature': signature,
            },
          ),
        ),
      ]) {
        final (status, body) = await fetch(tampered.toString());
        expect(status, 403, reason: tampering);
        final problem = jsonDecode(utf8.decode(body)) as Map<String, Object?>;
        expect(problem['code'], 'export.link_invalid');
      }
      // The untouched link still works.
      expect((await fetch(last.downloadUrl!)).$1, 200);
    },
    skip: e2e.skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
