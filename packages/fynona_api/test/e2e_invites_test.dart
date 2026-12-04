@Tags(['e2e'])
library;

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

import 'support/e2e.dart';

/// End to end against a running sandbox server (M6 invitations, card
/// client-e2e): the operator switches registration to `invite_only` through
/// the hook. An address without an invitation gets the same `202` as any
/// registration (no account is created and nothing tells the caller which
/// addresses exist, SEC-53); its mail says registration is by invitation and
/// signing in is refused. The operator invites an address; its invitation
/// mail arrives in the sandbox mail sink and that address registers, verifies
/// and signs in. The teardown sets `open` again, also when the test fails:
/// the other suites register users on the same server.
///
/// ```sh
/// FYNONA_API_URL=http://127.0.0.1:8080 FYNONA_SERVER_LOG=/path/to/server.log \
/// FYNONA_E2E_PLAN_HOOK=/path/to/hook dart test test/e2e_invites_test.dart
/// ```
void main() {
  final e2e = E2e.fromEnvironment();

  test(
    'invite_only: uninvited registration refused, invited one succeeds',
    () async {
      final transport = e2e.transport();
      addTearDown(() => e2e.operatorOk(['registration-mode', 'open']));
      final mode = await e2e.operatorOk(['registration-mode', 'invite_only']);
      expect('${mode.stdout}', contains('registration mode is invite_only'));

      // Without an invitation: the answer of any registration, no account.
      const password = 'e2e-password-1';
      final stranger = e2e.email('uninvited');
      await transport.call(
        (api) => api.auth.registerAccount(
          body: RegisterRequest(
            email: Email(stranger),
            password: const NewPassword(password),
          ),
        ),
      );
      expect(
        await e2e.mail(stranger, RegExp('registration is by invitation')),
        isNotNull,
        reason: 'no invite-only notice for the uninvited address in the log',
      );
      expect(
        await e2e.mail(stranger, RegExp(r'verify-email\?token=')),
        isNull,
        reason: 'an uninvited address got a verification link',
      );
      final session = AuthSession(
        transport,
        mode: TokenMode.body,
        store: MemoryRefreshTokenStore(),
        device: 'e2e',
      );
      await expectLater(
        session.login(email: stranger, password: password),
        throwsA(
          isA<ApiProblemException>().having((e) => e.status, 'status', 401),
        ),
      );
      print('uninvited: 202, notice mail, no account');

      // The operator invites an address; it registers.
      final guest = e2e.email('invited');
      final invited = await e2e.operatorOk(['invite', guest]);
      final lines = '${invited.stdout}'.trim().split('\n');
      expect(lines.first, contains('is invited'));
      expect(
        lines.last.trim(),
        matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-')),
      );
      expect(
        await e2e.mail(guest, RegExp(r'/register\b')),
        isNotNull,
        reason: 'no invitation mail with the registration link in the log',
      );
      await e2e.signUp(transport, guest, password: password);
      final me = await transport.call((api) => api.account.getMe());
      expect(me.email.value, guest);
      print('invited: registered and signed in');
    },
    skip: e2e.skip,
    timeout: const Timeout(Duration(minutes: 2)),
  );
}
