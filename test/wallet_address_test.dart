// Local wallet address check (INT-6): the same rules as the server's
// internal/connector/onchain/address.go, on public test vectors only.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:fynona/finance/wallet_address.dart';
import 'package:fynona_api/fynona_api.dart'
    show ConnectionCredentialsNetworkValue;

String hex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

const btc = ConnectionCredentialsNetworkValue.bitcoin;
const evm = ConnectionCredentialsNetworkValue.ethereum;
const tron = ConnectionCredentialsNetworkValue.tron;

void main() {
  test('SHA-256 and Keccak-256 match their published vectors', () {
    expect(
      hex(sha256(ascii.encode('abc'))),
      'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
    );
    expect(
      hex(sha256(const [])),
      'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
    );
    expect(
      hex(sha256(ascii.encode('a' * 1000))),
      '41edece42d63e8d9bf515a9ba6932e1c20cbc9f5a5d134645adb5db1b9737ea3',
    );
    expect(
      hex(keccak256(const [])),
      'c5d2460186f7233c927e7db2dcc703c0e500b653ca82273b7bfad8045d85a470',
    );
  });

  test('Bitcoin: Base58Check P2PKH and P2SH, bech32 and bech32m', () {
    for (final ok in [
      '1A1zP1eP5QGefi2DMPTfTL5SLmv7DivfNa',
      '3J98t1WpEZ73CNmQviecrnyiWrnqRhWNLy',
      'bc1qw508d6qejxtdg4y5r3zarvary0c5xw7kv8f3t4',
      'BC1QW508D6QEJXTDG4Y5R3ZARVARY0C5XW7KV8F3T4',
      'bc1p0xlxvlhemja6c4dqv22uapctqupfhlxm9h8z3k2e72q4k9hcz7vqzk5jj0',
    ]) {
      expect(validWalletAddress(btc, ok), isTrue, reason: ok);
    }
    for (final bad in [
      '1A1zP1eP5QGefi2DMPTfTL5SLmv7DivfNb',
      'bc1qw508d6qejxtdg4y5r3zarvary0c5xw7kv8f3t5',
      'Bc1qw508d6qejxtdg4y5r3zarvary0c5xw7kv8f3t4',
      'tb1qw508d6qejxtdg4y5r3zarvary0c5xw7kxpjzsx',
      '0x5aAeb6053F3E94C9b9A09f33669435E7Ef1BeAed',
      '',
    ]) {
      expect(validWalletAddress(btc, bad), isFalse, reason: bad);
    }
  });

  test('EVM: one case, or the EIP-55 checksum', () {
    for (final ok in [
      '0x5aAeb6053F3E94C9b9A09f33669435E7Ef1BeAed',
      '0xfB6916095ca1df60bB79Ce92cE3Ea74c37c5d359',
      '0xdbF03B407c01E7cD3CBea99509d93f8DDDC8C6FB',
      '0xD1220A0cf47c7B9Be7A2E6BA89F429762e7b9aDb',
      '0x5aaeb6053f3e94c9b9a09f33669435e7ef1beaed',
      '0x5AAEB6053F3E94C9B9A09F33669435E7EF1BEAED',
    ]) {
      expect(validWalletAddress(evm, ok), isTrue, reason: ok);
    }
    for (final bad in [
      '0x5aAeb6053F3E94C9b9A09f33669435E7Ef1BeAeD',
      '0x5aaeb6053f3e94c9b9a09f33669435e7ef1bea',
      '5aaeb6053f3e94c9b9a09f33669435e7ef1beaed00',
      '0x5aaeb6053f3e94c9b9a09f33669435e7ef1beaeg',
    ]) {
      expect(validWalletAddress(evm, bad), isFalse, reason: bad);
    }
  });

  test('Tron: Base58Check with version 0x41', () {
    expect(
      validWalletAddress(tron, 'TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t'),
      isTrue,
    );
    expect(
      validWalletAddress(tron, 'TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6u'),
      isFalse,
    );
    expect(
      validWalletAddress(tron, '1A1zP1eP5QGefi2DMPTfTL5SLmv7DivfNa'),
      isFalse,
    );
  });

  test('masks like the server: first six and last four', () {
    expect(
      maskAddress('0x5aAeb6053F3E94C9b9A09f33669435E7Ef1BeAed'),
      '0x5aAe…eAed',
    );
    expect(maskAddress('short'), '*****');
  });
}
