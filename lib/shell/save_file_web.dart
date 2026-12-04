import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

import 'download.dart';

/// Hands [bytes] to the browser as a download named [name]; returns [name].
Future<String> saveFile(String name, Uint8List bytes, String mimeType) async {
  final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: mimeType));
  final url = web.URL.createObjectURL(blob);
  try {
    _click(url, name);
  } finally {
    web.URL.revokeObjectURL(url);
  }
  return name;
}

/// Lets the browser download [download]'s signed link; returns its name.
Future<String?> saveDownload(Download download) =>
    browserDownload(download, _click);

void _click(String href, String name) =>
    (web.HTMLAnchorElement()
          ..href = href
          ..download = name)
        .click();
