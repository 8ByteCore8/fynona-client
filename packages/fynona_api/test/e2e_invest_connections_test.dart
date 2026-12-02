@Tags(['e2e'])
library;

import 'dart:io' as io;

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

/// End to end against a running sandbox server (card
/// client-invest-connections, pre-publish verification): an investment
/// profile connects IBKR Flex and a Bitcoin wallet on the server's fake
/// providers, assigns their accounts, syncs both, and every holding the
/// sources reported reconciles with the book at a difference of 0. The
/// wallet's lots carry an estimated cost and its address comes back only
/// masked. The IBKR fixture deposits cash 400 days back, beyond the Free
/// plan's `history.months`, so the user gets the Business plan from the
/// executable named by FYNONA_E2E_PLAN_HOOK (with the user's email) first.
///
/// ```sh
/// FYNONA_API_URL=http://127.0.0.1:8080 FYNONA_SERVER_LOG=/path/to/server.log \
/// FYNONA_E2E_PLAN_HOOK=/path/to/grant-plan \
/// dart test test/e2e_invest_connections_test.dart
/// ```
void main() {
  final env = io.Platform.environment;
  final baseUrl = env['FYNONA_API_URL'] ?? '';
  final logPath = env['FYNONA_SERVER_LOG'] ?? '';
  final planHook = env['FYNONA_E2E_PLAN_HOOK'] ?? '';
  final skip = baseUrl.isEmpty
      ? 'FYNONA_API_URL is not set; start the sandbox server and set it to run this test'
      : logPath.isEmpty
      ? 'FYNONA_SERVER_LOG is not set; point it at the sandbox server log'
      : false;

  Future<String> verificationToken(String email) async {
    final link = RegExp(r'verify-email\?token=([A-Za-z0-9_.~%-]+)');
    for (var attempt = 0; attempt < 50; attempt++) {
      for (final line in io.File(logPath).readAsLinesSync().reversed) {
        final match = link.firstMatch(line);
        if (match != null && line.contains(email)) {
          return Uri.decodeComponent(match[1]!);
        }
      }
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
    throw StateError('no verification link for the new account in the log');
  }

  test(
    'IBKR Flex and a wallet → sync → book and source differ by 0',
    () async {
      if (planHook.isEmpty) {
        fail(
          'FYNONA_E2E_PLAN_HOOK is not set: the IBKR history needs a plan '
          'granted by the operator hook (an executable taking the user email)',
        );
      }
      final transport = ApiTransport(
        baseUrl: baseUrl,
        clientVersion: '0.1.0',
        platform: 'linux',
      );
      addTearDown(transport.close);
      final session = AuthSession(
        transport,
        mode: TokenMode.body,
        store: MemoryRefreshTokenStore(),
        device: 'e2e',
      );
      final stamp = DateTime.now().microsecondsSinceEpoch;
      final email = 'e2e-m5-conn-$stamp@example.com';
      const password = 'e2e-password-1';
      await transport.call(
        (api) => api.auth.registerAccount(
          body: RegisterRequest(
            email: Email(email),
            password: const NewPassword(password),
          ),
        ),
      );
      final token = await verificationToken(email);
      await transport.call(
        (api) => api.auth.verifyEmail(body: LinkTokenRequest(token: token)),
      );
      expect(
        await session.login(email: email, password: password),
        isA<SignedIn>(),
      );
      final plan = await io.Process.run(planHook, [email]);
      expect(
        plan.exitCode,
        0,
        reason: 'plan hook failed:\n${plan.stdout}\n${plan.stderr}',
      );

      final catalog = await transport.call(
        (api) => api.connections.listConnectors(),
      );
      final investment = {
        for (final c in catalog.items)
          if (c.capabilities.contains('positions')) c.id,
      };
      expect(
        investment,
        containsAll([
          'ibkr_flex',
          'onchain_btc',
          'onchain_evm',
          'onchain_tron',
        ]),
      );

      final profile = await transport.call(
        (api) => api.profiles.createProfile(
          idempotencyKey: UuidV7().next(),
          body: const FinanceProfileCreate(
            template: ProfileTemplate.investment,
            name: 'Інвестиції',
          ),
        ),
      );

      /// Connects, assigns every discovered account to the profile and
      /// syncs until the run finishes; returns the money accounts.
      Future<Set<String>> connectAndSync(
        String connector,
        ConnectionCredentials credentials,
        ConnectionAccountKind kind,
      ) async {
        final connection = await transport.call(
          (api) => api.connections.createConnection(
            idempotencyKey: UuidV7().next(),
            body: ConnectionCreate(
              connector: connector,
              credentials: credentials,
            ),
          ),
        );
        expect(connection.status, ConnectionStatus.active);
        final discovered = await transport.call(
          (api) => api.connections.listConnectionAccounts(id: connection.id),
        );
        expect(discovered.items, isNotEmpty);
        expect(discovered.items.every((a) => a.kind == kind), isTrue);
        final assigned = await transport.call(
          (api) => api.connections.assignConnectionAccounts(
            id: connection.id,
            idempotencyKey: UuidV7().next(),
            body: ConnectionAccountsAssign(
              accounts: [
                for (final a in discovered.items)
                  ConnectionAccountsAssignAccountsItem(
                    accountId: a.id,
                    action: ConnectionAccountsAssignAccountsItemAction.assign,
                    profileId: profile.id,
                  ),
              ],
            ),
          ),
        );
        var run = await transport.call(
          (api) => api.connections.createSyncRun(
            id: connection.id,
            idempotencyKey: UuidV7().next(),
          ),
        );
        final deadline = DateTime.now().add(const Duration(seconds: 120));
        while (run.status == SyncRunStatus.queued ||
            run.status == SyncRunStatus.running) {
          if (DateTime.now().isAfter(deadline)) {
            fail('the $connector sync run is still ${run.status.toJson()}');
          }
          await Future<void>.delayed(const Duration(milliseconds: 500));
          final id = run.id;
          run = await transport.call(
            (api) => api.connections.getSyncRun(id: id),
          );
        }
        expect(run.status, SyncRunStatus.succeeded, reason: run.errorCode);
        print(
          '$connector sync ${run.id}: fetched=${run.counts.fetched} '
          'posted=${run.counts.posted} duplicates=${run.counts.duplicates}',
        );
        return {
          for (final a in assigned.items)
            if (a.state == ConnectionAccountState.assigned) a.accountId!,
        };
      }

      final brokers = await connectAndSync(
        'ibkr_flex',
        ConnectionCredentials(
          token: 'ibkr-fake-e2e-$stamp',
          requestId: '123456',
        ),
        ConnectionAccountKind.brokerCash,
      );
      // BIP-173 test vector: the sandbox's fake chain reports its fixed
      // balances for any valid address.
      const address = 'bc1qw508d6qejxtdg4y5r3zarvary0c5xw7kv8f3t4';
      final wallets = await connectAndSync(
        'onchain_btc',
        const ConnectionCredentials(
          address: address,
          network: ConnectionCredentialsNetwork.bitcoin,
        ),
        ConnectionAccountKind.wallet,
      );
      final walletAccounts = await transport.call(
        (api) => api.accounts.listAccounts(profileId: profile.id),
      );
      for (final a in walletAccounts.items) {
        expect(a.name, isNot(contains(address)));
      }

      final holdings = await transport.call(
        (api) => api.investments.listHoldings(profile: profile.id),
      );
      for (final (name, ids) in [('ibkr', brokers), ('wallet', wallets)]) {
        final reported = [
          for (final h in holdings.items)
            if (ids.contains(h.accountId) && h.reportedQuantity != null) h,
        ];
        expect(reported, isNotEmpty, reason: '$name reported nothing');
        for (final h in reported) {
          print(
            '$name ${h.commodity}: book=${h.quantity} '
            'reported=${h.reportedQuantity} at=${h.reportedAt} '
            'difference=${h.difference}',
          );
          expect(
            h.difference!.unscaledValue,
            BigInt.zero,
            reason: '$name ${h.commodity}',
          );
          expect(h.reportedAt, isNotNull, reason: '$name ${h.commodity}');
        }
      }

      final btc = holdings.items.firstWhere(
        (h) => wallets.contains(h.accountId) && h.commodity == 'BTC',
      );
      final lots = await transport.call(
        (api) => api.investments.listLots(
          account: btc.accountId,
          instrument: btc.instrumentId!,
        ),
      );
      expect(lots.lots, isNotEmpty);
      expect(lots.lots.every((l) => l.estimatedCost), isTrue);
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
