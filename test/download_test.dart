// The save abstraction of a signed download (API-34), per platform
// implementation: web lets the browser follow the link; Android, iOS and
// desktop read the file and open the system's save sheet or dialog.
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fynona/shell/download.dart';

final _url = Uri.parse(
  'https://api.test/v1/exports/e1/file?expires=1&signature=s1',
);

Download download({
  String name = 'fynona-transactions-2026-12-04-e1.pdf',
  required void Function() onRead,
}) => Download(
  name: name,
  mimeType: 'application/pdf',
  url: _url,
  bytes: () async {
    onRead();
    return Uint8List.fromList([1, 2, 3]);
  },
);

void main() {
  group('web: browser download', () {
    test(
      'follows the signed link as a download and never reads the file',
      () async {
        final clicks = <(String, String)>[];
        var reads = 0;
        final where = await browserDownload(
          download(onRead: () => reads++),
          (href, name) => clicks.add((href, name)),
        );
        expect(clicks, [
          (_url.toString(), 'fynona-transactions-2026-12-04-e1.pdf'),
        ]);
        expect(reads, 0);
        expect(where, 'fynona-transactions-2026-12-04-e1.pdf');
      },
    );

    test('a name with a folder part is refused', () async {
      expect(
        () => browserDownload(
          download(name: '../evil.pdf', onRead: () {}),
          (_, _) => fail('clicked'),
        ),
        throwsArgumentError,
      );
    });
  });

  group('Android, iOS, desktop: save sheet or dialog', () {
    test('reads the file once and saves it where the user picks', () async {
      final asked = <(String, List<int>, String)>[];
      var reads = 0;
      final where = await saveAsDownload(download(onRead: () => reads++), (
        name,
        bytes,
        mime,
      ) async {
        asked.add((name, bytes, mime));
        return Uri.file('/home/user/Documents/$name');
      });
      expect(reads, 1);
      final (name, bytes, mime) = asked.single;
      expect(name, 'fynona-transactions-2026-12-04-e1.pdf');
      expect(bytes, [1, 2, 3]);
      expect(mime, 'application/pdf');
      expect(
        where,
        '/home/user/Documents/fynona-transactions-2026-12-04-e1.pdf',
      );
    });

    test('a content URI of Android is reported as it is', () async {
      final where = await saveAsDownload(
        download(onRead: () {}),
        (_, _, _) async => Uri.parse('content://downloads/document/7'),
      );
      expect(where, 'content://downloads/document/7');
    });

    test('a cancelled sheet saves nothing and says so', () async {
      final where = await saveAsDownload(
        download(onRead: () {}),
        (_, _, _) async => null,
      );
      expect(where, isNull);
    });

    test('a name with a folder part is refused before anything is read', () {
      var reads = 0;
      expect(
        () => saveAsDownload(
          download(name: 'a/b.pdf', onRead: () => reads++),
          (_, _, _) async => fail('asked'),
        ),
        throwsArgumentError,
      );
      expect(reads, 0);
    });
  });
}
