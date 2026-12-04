import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;

import '../account/account.dart' show newIdempotencyKey;
import '../api/api.dart';
import '../auth/auth.dart';
import '../shell/save_file.dart';
import 'overview.dart';

/// The formats in display order (API-33).
const exportFormats = [
  ExportFormat.xlsx,
  ExportFormat.ods,
  ExportFormat.json,
  ExportFormat.pdf,
  ExportFormat.ofx,
];

/// Exports read per page; the list shows the newest ones.
const exportsPageSize = 50;

/// A link this close to its end is read again before it is used.
const _linkMargin = Duration(seconds: 30);

/// How often the list is read again while an export is being built: the
/// fallback when its `export.ready` event is lost (API-42).
final exportsPollIntervalProvider = Provider<Duration>(
  (ref) => const Duration(seconds: 10),
);

/// Saves a downloaded export where the user picks; null when cancelled.
final downloadSaverProvider = Provider<Future<String?> Function(Download)>(
  (ref) => saveDownload,
);

/// Whether [export] is still being built.
bool exportPending(TransactionExport export) => switch (export.status) {
  TransactionExportStatusKnown(
    value: TransactionExportStatusValue.queued ||
        TransactionExportStatusValue.running,
  ) =>
    true,
  _ => false,
};

/// The user's transaction exports, newest first (API-33). While one is
/// being built the list is read again every [exportsPollIntervalProvider];
/// `export.ready` reloads it at once (live_updates.dart).
final transactionExportsProvider =
    FutureProvider.autoDispose<List<TransactionExport>>((ref) async {
      if (ref.watch(authStateProvider) != AuthState.signedIn) return const [];
      final transport = ref.watch(apiTransportProvider);
      final list = await transport.call(
        (api) => api.exports.listTransactionExports(limit: exportsPageSize),
      );
      if (list.items.any(exportPending)) {
        final poll = Timer(
          ref.read(exportsPollIntervalProvider),
          ref.invalidateSelf,
        );
        ref.onDispose(poll.cancel);
      }
      return list.items;
    }, retry: noRetry);

/// Starts an export of [request] with headers in [language] (`uk`, `ru`,
/// `en`); a format the plan does not allow is `402` (MON-4).
Future<TransactionExport> startTransactionExport(
  WidgetRef ref,
  TransactionExportRequest request, {
  required String language,
}) async {
  final export = await ref
      .read(apiTransportProvider)
      .call(
        (api) => api.exports.createTransactionExport(
          idempotencyKey: newIdempotencyKey(),
          acceptLanguage: language,
          body: request,
        ),
      );
  ref.invalidate(transactionExportsProvider);
  return export;
}

/// The formats entitlement `exports` allows (MON-3: the server decides,
/// the client only shows it); null while unknown, and then the server's
/// `402` is the answer.
Set<String>? allowedExportFormats(Entitlements? entitlements) =>
    switch (entitlements?.entitlements.value['exports']) {
      final List<Object?> items => {for (final i in items) '$i'},
      _ => null,
    };

/// The MIME type of [format]'s file.
String exportMimeType(ExportFormat format) => switch (format.toJson()) {
  'xlsx' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  'ods' => 'application/vnd.oasis.opendocument.spreadsheet',
  'json' => 'application/json',
  'pdf' => 'application/pdf',
  'ofx' => 'application/x-ofx',
  _ => 'application/octet-stream',
};

/// The file name of [export]: the server's when it is a plain name.
String exportFileName(TransactionExport export) {
  final name = export.filename;
  if (name != null && isSafeFileName(name)) return name;
  final id = isSafeFileName(export.id) ? export.id : 'file';
  return 'fynona-transactions-$id.${export.format.toJson()}';
}

/// The absolute form of the signed link [link] (relative to [baseUrl]).
Uri exportLinkUri(String baseUrl, String link) {
  final base = baseUrl.endsWith('/')
      ? baseUrl.substring(0, baseUrl.length - 1)
      : baseUrl;
  return Uri.parse('$base$link');
}

/// Saves the file of the succeeded [export] (API-34): a link that has
/// expired, or is about to, is read again from `GET /v1/exports/{id}`
/// first, and once more when the server refuses it. Returns where the file
/// went, null when the user cancelled.
Future<String?> downloadTransactionExport(
  WidgetRef ref,
  TransactionExport export,
) async {
  final transport = ref.read(apiTransportProvider);
  Future<TransactionExport> reread() =>
      transport.call((api) => api.exports.getTransactionExport(id: export.id));
  var current = export;
  final until = current.downloadExpiresAt;
  if (current.downloadUrl == null ||
      until == null ||
      until.isBefore(DateTime.now().add(_linkMargin))) {
    current = await reread();
    ref.invalidate(transactionExportsProvider);
  }
  final link = _link(current);
  Future<Uint8List> fetch(String link) async {
    final parts = _SignedLink.parse(link);
    final bytes = await transport.call(
      (api) => api.exports.downloadTransactionExport(
        id: parts.id,
        expires: parts.expires,
        signature: parts.signature,
      ),
    );
    return Uint8List.fromList(bytes);
  }

  return ref.read(downloadSaverProvider)(
    Download(
      name: exportFileName(current),
      mimeType: exportMimeType(current.format),
      url: exportLinkUri(transport.dio.options.baseUrl, link),
      bytes: () async {
        try {
          return await fetch(link);
        } on ApiException catch (e) {
          if (!linkRefused(e)) rethrow;
          return fetch(_link(await reread()));
        }
      },
    ),
  );
}

/// Whether the file route refused the link or the file: `403
/// export.link_invalid`, `410 export.link_expired` or `export.expired`.
/// The route answers a binary body, so the transport reports only the
/// status.
bool linkRefused(ApiException e) => switch (e) {
  ApiHttpException(status: 403 || 410) => true,
  ApiProblemException(
    code: 'export.link_invalid' || 'export.link_expired' || 'export.expired',
  ) =>
    true,
  _ => false,
};

/// The signed link of [export]; a file already purged is `export.expired`.
String _link(TransactionExport export) {
  final link = export.downloadUrl;
  if (link == null || !link.startsWith('/v1/exports/')) {
    throw const ExportGoneException();
  }
  return link;
}

/// The file of an export is no longer kept (24 h after it was built).
final class ExportGoneException implements Exception {
  const ExportGoneException();
}

final class _SignedLink {
  const _SignedLink(this.id, this.expires, this.signature);

  /// Reads `/v1/exports/{id}/file?expires=…&signature=…`.
  factory _SignedLink.parse(String link) {
    final uri = Uri.parse(link);
    final segments = uri.pathSegments;
    final expires = int.tryParse(uri.queryParameters['expires'] ?? '');
    final signature = uri.queryParameters['signature'];
    if (segments.length != 4 ||
        segments[3] != 'file' ||
        expires == null ||
        signature == null) {
      throw FormatException('not a signed export link', link);
    }
    return _SignedLink(segments[2], expires, signature);
  }

  final String id;
  final int expires;
  final String signature;
}
