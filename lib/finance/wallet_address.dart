import 'dart:convert';

import 'package:fynona_api/fynona_api.dart'
    show ConnectionCredentialsNetworkValue;

/// The network each on-chain connector reads (INT-6); the wallet form picks
/// the connector by it.
const onchainNetworks = <String, ConnectionCredentialsNetworkValue>{
  'onchain_btc': ConnectionCredentialsNetworkValue.bitcoin,
  'onchain_evm': ConnectionCredentialsNetworkValue.ethereum,
  'onchain_tron': ConnectionCredentialsNetworkValue.tron,
};

/// Whether [address] is a public address of [network], by the server's own
/// rules (server `internal/connector/onchain/address.go`): a Bitcoin
/// mainnet P2PKH or P2SH address in Base58Check or a segwit `bc1` address in
/// bech32 or bech32m; an EVM `0x` address of 40 hex digits in one case or
/// with its EIP-55 checksum; a Tron `T…` address in Base58Check. The form
/// checks it before sending; the server checks it again.
bool validWalletAddress(ConnectionCredentialsNetworkValue network, String s) =>
    switch (network) {
      ConnectionCredentialsNetworkValue.bitcoin => _validBitcoin(s),
      ConnectionCredentialsNetworkValue.ethereum => _validEvm(s),
      ConnectionCredentialsNetworkValue.tron => _validTron(s),
    };

/// The first six and the last four characters of an address, the only
/// form it takes outside its form (the server masks it the same way).
String maskAddress(String address) {
  final r = address.runes.toList();
  if (r.length <= 10) return '*' * r.length;
  return '${String.fromCharCodes(r.take(6))}…'
      '${String.fromCharCodes(r.skip(r.length - 4))}';
}

const _base58 = '123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz';

/// The payload of a Base58Check string, version byte included; null for a
/// bad character or checksum.
List<int>? _base58Check(String s) {
  var n = BigInt.zero;
  final radix = BigInt.from(58);
  for (final c in s.split('')) {
    final i = _base58.indexOf(c);
    if (i < 0) return null;
    n = n * radix + BigInt.from(i);
  }
  final raw = <int>[];
  while (n > BigInt.zero) {
    raw.insert(0, (n & BigInt.from(0xff)).toInt());
    n = n >> 8;
  }
  for (final c in s.split('')) {
    if (c != '1') break;
    raw.insert(0, 0);
  }
  if (raw.length < 5) return null;
  final payload = raw.sublist(0, raw.length - 4);
  final sum = raw.sublist(raw.length - 4);
  final check = sha256(sha256(payload));
  for (var i = 0; i < 4; i++) {
    if (check[i] != sum[i]) return null;
  }
  return payload;
}

bool _validBitcoin(String s) {
  if (s.toLowerCase().startsWith('bc1')) return _validSegwit(s);
  final payload = _base58Check(s);
  return payload != null &&
      payload.length == 21 &&
      (payload[0] == 0x00 || payload[0] == 0x05);
}

bool _validTron(String s) {
  final payload = _base58Check(s);
  return payload != null && payload.length == 21 && payload[0] == 0x41;
}

const _bech32Charset = 'qpzry9x8gf2tvdw0s3jn54khce6mua7l';
const _bech32Const = 1;
const _bech32mConst = 0x2bc830a3;

int _bech32Polymod(List<int> values) {
  const gen = [0x3b6a57b2, 0x26508e6d, 0x1ea119fa, 0x3d4233dd, 0x2a1462b3];
  var chk = 1;
  for (final v in values) {
    final top = chk >> 25;
    chk = ((chk & 0x1ffffff) << 5) ^ v;
    for (var i = 0; i < 5; i++) {
      if ((top >> i) & 1 == 1) chk ^= gen[i];
    }
  }
  return chk;
}

bool _validSegwit(String input) {
  if (input.length > 90 ||
      (input.toLowerCase() != input && input.toUpperCase() != input)) {
    return false;
  }
  final s = input.toLowerCase();
  final sep = s.lastIndexOf('1');
  if (sep != 2 || s.length - sep - 1 < 7) return false;
  final hrp = s.substring(0, sep);
  final data = <int>[];
  for (final c in s.substring(sep + 1).split('')) {
    final i = _bech32Charset.indexOf(c);
    if (i < 0) return false;
    data.add(i);
  }
  final check = _bech32Polymod([
    for (final c in hrp.codeUnits) c >> 5,
    0,
    for (final c in hrp.codeUnits) c & 31,
    ...data,
  ]);
  final words = data.sublist(0, data.length - 6);
  if (words.isEmpty) return false;
  final version = words[0];
  if (version == 0 && check != _bech32Const ||
      version > 0 && check != _bech32mConst ||
      version > 16) {
    return false;
  }
  final program = _regroup(words.sublist(1));
  if (program == null || program.length < 2 || program.length > 40) {
    return false;
  }
  return version != 0 || program.length == 20 || program.length == 32;
}

/// 5-bit groups as bytes; more than 4 bits of padding or non-zero padding
/// is refused.
List<int>? _regroup(List<int> data) {
  var acc = 0;
  var bits = 0;
  final out = <int>[];
  for (final v in data) {
    acc = ((acc << 5) | v) & 0xfff;
    bits += 5;
    while (bits >= 8) {
      bits -= 8;
      out.add((acc >> bits) & 0xff);
    }
  }
  if (bits >= 5 || acc & ((1 << bits) - 1) != 0) return null;
  return out;
}

bool _validEvm(String s) {
  if (!s.startsWith('0x') || s.length != 42) return false;
  final hex = s.substring(2);
  if (!RegExp(r'^[0-9a-fA-F]{40}$').hasMatch(hex)) return false;
  if (hex == hex.toLowerCase() || hex == hex.toUpperCase()) return true;
  return _checksumEvm(hex) == hex;
}

/// 40 hex digits with the EIP-55 checksum: a letter is upper case where the
/// Keccak-256 of the lower-case address has a nibble of 8 or more.
String _checksumEvm(String hex) {
  final lower = hex.toLowerCase();
  final sum = keccak256(ascii.encode(lower));
  final out = StringBuffer();
  for (var i = 0; i < lower.length; i++) {
    final c = lower[i];
    var nibble = sum[i ~/ 2];
    if (i.isEven) nibble >>= 4;
    final letter = c.compareTo('a') >= 0;
    out.write(letter && nibble & 0xf >= 8 ? c.toUpperCase() : c);
  }
  return out.toString();
}

const _mask32 = 0xffffffff;

int _rotr(int x, int n) => ((x >>> n) | (x << (32 - n))) & _mask32;

const _sha256K = [
  0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, //
  0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
  0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786,
  0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
  0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147,
  0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
  0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
  0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
  0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a,
  0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
  0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
];

/// SHA-256 of [data] (FIPS 180-4), 32-bit arithmetic only so it runs the
/// same on the web.
List<int> sha256(List<int> data) {
  final h = [
    0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, //
    0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19,
  ];
  final bitLength = data.length * 8;
  final message = [
    ...data,
    0x80,
    for (var i = (data.length + 9) % 64; i != 0 && i < 64; i++) 0,
    for (var i = 7; i >= 0; i--) i >= 4 ? 0 : (bitLength >>> (8 * i)) & 0xff,
  ];
  final w = List<int>.filled(64, 0);
  for (var chunk = 0; chunk < message.length; chunk += 64) {
    for (var i = 0; i < 16; i++) {
      final j = chunk + 4 * i;
      w[i] =
          (message[j] << 24 |
              message[j + 1] << 16 |
              message[j + 2] << 8 |
              message[j + 3]) &
          _mask32;
    }
    for (var i = 16; i < 64; i++) {
      final s0 = _rotr(w[i - 15], 7) ^ _rotr(w[i - 15], 18) ^ (w[i - 15] >>> 3);
      final s1 = _rotr(w[i - 2], 17) ^ _rotr(w[i - 2], 19) ^ (w[i - 2] >>> 10);
      w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & _mask32;
    }
    var [a, b, c, d, e, f, g, hh] = h;
    for (var i = 0; i < 64; i++) {
      final s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
      final ch = (e & f) ^ ((~e & _mask32) & g);
      final t1 = (hh + s1 + ch + _sha256K[i] + w[i]) & _mask32;
      final s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
      final maj = (a & b) ^ (a & c) ^ (b & c);
      final t2 = (s0 + maj) & _mask32;
      hh = g;
      g = f;
      f = e;
      e = (d + t1) & _mask32;
      d = c;
      c = b;
      b = a;
      a = (t1 + t2) & _mask32;
    }
    for (final (i, v) in [a, b, c, d, e, f, g, hh].indexed) {
      h[i] = (h[i] + v) & _mask32;
    }
  }
  return [
    for (final v in h)
      for (var shift = 24; shift >= 0; shift -= 8) (v >>> shift) & 0xff,
  ];
}

/// Round constants of Keccak-f[1600] as (high, low) 32-bit halves.
const _keccakRc = [
  (0x00000000, 0x00000001), (0x00000000, 0x00008082), //
  (0x80000000, 0x0000808a), (0x80000000, 0x80008000),
  (0x00000000, 0x0000808b), (0x00000000, 0x80000001),
  (0x80000000, 0x80008081), (0x80000000, 0x00008009),
  (0x00000000, 0x0000008a), (0x00000000, 0x00000088),
  (0x00000000, 0x80008009), (0x00000000, 0x8000000a),
  (0x00000000, 0x8000808b), (0x80000000, 0x0000008b),
  (0x80000000, 0x00008089), (0x80000000, 0x00008003),
  (0x80000000, 0x00008002), (0x80000000, 0x00000080),
  (0x00000000, 0x0000800a), (0x80000000, 0x8000000a),
  (0x80000000, 0x80008081), (0x80000000, 0x00008080),
  (0x00000000, 0x80000001), (0x80000000, 0x80008008),
];

/// Rotation offsets of the lanes, index x + 5y.
const _keccakRho = [
  0, 1, 62, 28, 27, 36, 44, 6, 55, 20, 3, 10, 43, //
  25, 39, 41, 45, 15, 21, 8, 18, 2, 61, 56, 14,
];

/// A 64-bit lane (high, low) rotated left by [n].
(int, int) _rotl64(int hi, int lo, int n) {
  if (n >= 32) {
    (hi, lo) = (lo, hi);
    n -= 32;
  }
  if (n == 0) return (hi, lo);
  return (
    ((hi << n) | (lo >>> (32 - n))) & _mask32,
    ((lo << n) | (hi >>> (32 - n))) & _mask32,
  );
}

void _keccakF(List<int> hi, List<int> lo) {
  final cHi = List<int>.filled(5, 0);
  final cLo = List<int>.filled(5, 0);
  final bHi = List<int>.filled(25, 0);
  final bLo = List<int>.filled(25, 0);
  for (final (rcHi, rcLo) in _keccakRc) {
    for (var x = 0; x < 5; x++) {
      cHi[x] = hi[x] ^ hi[x + 5] ^ hi[x + 10] ^ hi[x + 15] ^ hi[x + 20];
      cLo[x] = lo[x] ^ lo[x + 5] ^ lo[x + 10] ^ lo[x + 15] ^ lo[x + 20];
    }
    for (var x = 0; x < 5; x++) {
      final (rHi, rLo) = _rotl64(cHi[(x + 1) % 5], cLo[(x + 1) % 5], 1);
      final dHi = cHi[(x + 4) % 5] ^ rHi;
      final dLo = cLo[(x + 4) % 5] ^ rLo;
      for (var y = 0; y < 25; y += 5) {
        hi[x + y] ^= dHi;
        lo[x + y] ^= dLo;
      }
    }
    for (var x = 0; x < 5; x++) {
      for (var y = 0; y < 5; y++) {
        final i = x + 5 * y;
        final j = y + 5 * ((2 * x + 3 * y) % 5);
        final (rHi, rLo) = _rotl64(hi[i], lo[i], _keccakRho[i]);
        bHi[j] = rHi;
        bLo[j] = rLo;
      }
    }
    for (var y = 0; y < 25; y += 5) {
      for (var x = 0; x < 5; x++) {
        final i1 = (x + 1) % 5 + y;
        final i2 = (x + 2) % 5 + y;
        hi[x + y] = bHi[x + y] ^ ((~bHi[i1] & _mask32) & bHi[i2]);
        lo[x + y] = bLo[x + y] ^ ((~bLo[i1] & _mask32) & bLo[i2]);
      }
    }
    hi[0] ^= rcHi;
    lo[0] ^= rcLo;
  }
}

/// Keccak-256 of [data] (the pre-SHA-3 padding Ethereum uses), on 32-bit
/// halves of the lanes so it runs the same on the web.
List<int> keccak256(List<int> data) {
  const rate = 136;
  final hi = List<int>.filled(25, 0);
  final lo = List<int>.filled(25, 0);
  final padded = [...data, 0x01];
  while (padded.length % rate != 0) {
    padded.add(0);
  }
  padded[padded.length - 1] |= 0x80;
  for (var block = 0; block < padded.length; block += rate) {
    for (var i = 0; i < rate; i++) {
      final lane = i ~/ 8;
      final byte = i % 8;
      final v = padded[block + i];
      if (byte < 4) {
        lo[lane] ^= v << (8 * byte);
      } else {
        hi[lane] ^= v << (8 * (byte - 4));
      }
    }
    _keccakF(hi, lo);
  }
  return [
    for (var i = 0; i < 32; i++)
      ((i % 8 < 4 ? lo[i ~/ 8] : hi[i ~/ 8]) >>> (8 * (i % 4))) & 0xff,
  ];
}
