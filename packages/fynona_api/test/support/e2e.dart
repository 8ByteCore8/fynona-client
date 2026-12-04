import 'dart:io' as io;

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

/// What the M6 end-to-end suites share: the sandbox server named by
/// FYNONA_API_URL, its mail sink (the server log at FYNONA_SERVER_LOG) and
/// the operator hook named by FYNONA_E2E_PLAN_HOOK. Admin routes live in the
/// hook, never here.
final class E2e {
  E2e._(this.baseUrl, this.logPath, this.hook);

  factory E2e.fromEnvironment() {
    final env = io.Platform.environment;
    return E2e._(
      env['FYNONA_API_URL'] ?? '',
      env['FYNONA_SERVER_LOG'] ?? '',
      env['FYNONA_E2E_PLAN_HOOK'] ?? '',
    );
  }

  final String baseUrl;
  final String logPath;
  final String hook;

  /// The `skip` of a suite: a reason without the server or its log.
  Object get skip => baseUrl.isEmpty
      ? 'FYNONA_API_URL is not set; start the sandbox server and set it to run this test'
      : logPath.isEmpty
      ? 'FYNONA_SERVER_LOG is not set; point it at the sandbox server log'
      : false;

  /// A transport to the sandbox server, closed after the test.
  ApiTransport transport() {
    final transport = ApiTransport(
      baseUrl: baseUrl,
      clientVersion: '0.1.0',
      platform: 'linux',
    );
    addTearDown(transport.close);
    return transport;
  }

  /// A fresh address for a new account of the suite [name].
  String email(String name) =>
      'e2e-$name-${DateTime.now().microsecondsSinceEpoch}@example.com';

  /// The last line of the mail sink addressed to [email] that [pattern]
  /// matches, waiting up to ten seconds; null when none arrives.
  Future<RegExpMatch?> mail(String email, RegExp pattern) async {
    for (var attempt = 0; attempt < 50; attempt++) {
      for (final line in io.File(logPath).readAsLinesSync().reversed) {
        final match = pattern.firstMatch(line);
        if (match != null && line.contains(email)) return match;
      }
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    return null;
  }

  /// Registers [email], follows the verification link from the mail sink
  /// and signs in.
  Future<void> signUp(
    ApiTransport transport,
    String email, {
    String password = 'e2e-password-1',
  }) async {
    await transport.call(
      (api) => api.auth.registerAccount(
        body: RegisterRequest(
          email: Email(email),
          password: NewPassword(password),
        ),
      ),
    );
    final link = await mail(
      email,
      RegExp(r'verify-email\?token=([A-Za-z0-9_.~%-]+)'),
    );
    if (link == null) {
      throw StateError('no verification link for the new account in the log');
    }
    await transport.call(
      (api) => api.auth.verifyEmail(
        body: LinkTokenRequest(token: Uri.decodeComponent(link[1]!)),
      ),
    );
    final session = AuthSession(
      transport,
      mode: TokenMode.body,
      store: MemoryRefreshTokenStore(),
      device: 'e2e',
    );
    expect(
      await session.login(email: email, password: password),
      isA<SignedIn>(),
    );
  }

  /// Runs the operator hook with [args]; fails the test without it.
  Future<io.ProcessResult> operator(List<String> args) {
    if (hook.isEmpty) {
      fail(
        'FYNONA_E2E_PLAN_HOOK is not set: this suite needs the operator hook '
        '(tool/e2e_plan_hook.py)',
      );
    }
    return io.Process.run(hook, args);
  }

  /// Runs the operator hook with [args] and expects exit 0.
  Future<io.ProcessResult> operatorOk(List<String> args) async {
    final result = await operator(args);
    expect(
      result.exitCode,
      0,
      reason: 'operator hook ${args.first} failed:\n${result.stderr}',
    );
    return result;
  }
}

/// A date as the API writes it, `YYYY-MM-DD`.
String isoDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// An amount and its currency as the API writes them, e.g. `1000.00 UAH`.
String money(Money m) => '${m.amount} ${m.currency}';

/// Another signature for an export link: [signature] (unpadded base64url,
/// as the server writes it) with one bit of its first character flipped.
/// All six bits of the first character belong to the first decoded byte, so
/// the decoded bytes always differ; the last character would not do, as it
/// carries bits a lax decoder drops.
String otherSignature(String signature) {
  const alphabet =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_';
  final first = alphabet.indexOf(signature[0]);
  return '${alphabet[first ^ 1]}${signature.substring(1)}';
}
