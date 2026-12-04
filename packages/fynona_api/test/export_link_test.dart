import 'dart:math';

import 'package:test/test.dart';

import 'support/e2e.dart';

/// The tampered signature of the exports e2e (otherSignature) must decode to
/// other bytes for the server too, which decodes unpadded base64url laxly:
/// the bits after the last whole byte are dropped.
void main() {
  const alphabet =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_';

  /// The bytes a lax decoder (Go's base64.RawURLEncoding) reads.
  List<int> laxDecode(String s) {
    final bytes = <int>[];
    var buffer = 0;
    var bits = 0;
    for (final char in s.split('')) {
      buffer = (buffer << 6) | alphabet.indexOf(char);
      bits += 6;
      if (bits >= 8) {
        bits -= 8;
        bytes.add((buffer >> bits) & 0xff);
      }
    }
    return bytes;
  }

  test('the lax decoder drops the low bits of the last character', () {
    final prefix = 'x' * 42;
    expect(laxDecode('${prefix}A'), hasLength(32));
    expect(laxDecode('${prefix}A'), laxDecode('${prefix}B'));
  });

  test('otherSignature changes the decoded bytes for every first and last '
      'character', () {
    final random = Random(6);
    for (final first in alphabet.split('')) {
      for (final last in alphabet.split('')) {
        final middle = List.generate(
          41,
          (_) => alphabet[random.nextInt(alphabet.length)],
        ).join();
        final signature = '$first$middle$last';
        final other = otherSignature(signature);
        expect(other, hasLength(signature.length));
        expect(other, matches(RegExp(r'^[A-Za-z0-9_-]+$')));
        expect(laxDecode(other), isNot(laxDecode(signature)));
      }
    }
  });
}
