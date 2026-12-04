import 'dart:typed_data';

import 'file_name.dart';

/// A file the server hands out by a signed link (API-34): [url] is the
/// absolute link, [bytes] reads the file through it.
final class Download {
  const Download({
    required this.name,
    required this.mimeType,
    required this.url,
    required this.bytes,
  });

  /// A plain file name ([isSafeFileName]).
  final String name;
  final String mimeType;
  final Uri url;
  final Future<Uint8List> Function() bytes;
}

/// Opens the system's "save as" for [name]: the save sheet on Android and
/// iOS, the save dialog on desktop; the saved file's location, or null when
/// the user cancels.
typedef SaveAs = Future<Uri?> Function(
  String name,
  Uint8List bytes,
  String mimeType,
);

/// Web: the browser downloads [download]'s link itself (the link needs no
/// session), so the file is never read into the app; returns the name.
/// [click] follows a link as a download.
Future<String> browserDownload(
  Download download,
  void Function(String href, String name) click,
) async {
  _checkName(download.name);
  click(download.url.toString(), download.name);
  return download.name;
}

/// Android, iOS and desktop: reads [download] and lets the user pick where
/// it goes with [saveAs]; the path (or the platform's URI) of the saved
/// file, null when the user cancels.
Future<String?> saveAsDownload(Download download, SaveAs saveAs) async {
  _checkName(download.name);
  final bytes = await download.bytes();
  final saved = await saveAs(download.name, bytes, download.mimeType);
  if (saved == null) return null;
  return saved.isScheme('file') ? saved.toFilePath() : saved.toString();
}

void _checkName(String name) {
  if (!isSafeFileName(name)) {
    throw ArgumentError.value(name, 'name', 'not a plain file name');
  }
}
