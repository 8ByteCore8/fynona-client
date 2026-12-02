@Tags(['e2e'])
library;

import 'dart:io' as io;

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

/// End to end against a running sandbox server (card client-ibkr-confirms,
/// pre-publish verification): an investment profile connects the server's
/// fake IBKR Flex with both query ids (an id starting with 9 is a Trade
/// Confirmation Flex Query there), syncs, and today's confirmed executions
/// show as provisional trades, lots and holding parts, while every holding
/// and balance the Activity statement reported reconciles with the book as
/// of that statement at a difference of 0. A re-auth without the
/// confirmations id keeps it. The IBKR fixture deposits cash 400 days back,
/// beyond the Free plan's `history.months`, so the user gets the Business
/// plan from the executable named by FYNONA_E2E_PLAN_HOOK first.
///
/// ```sh
/// FYNONA_API_URL=http://127.0.0.1:8080 FYNONA_SERVER_LOG=/path/to/server.log \
/// FYNONA_E2E_PLAN_HOOK=/path/to/grant-plan \
/// dart test test/e2e_ibkr_confirms_test.dart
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
    'IBKR with trade confirmations → provisional trades, difference 0',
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
      final email = 'e2e-m5-confirms-$stamp@example.com';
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
      final ibkr = catalog.items.firstWhere((c) => c.id == 'ibkr_flex');
      expect(ibkr.freshIntervalSeconds, isNotNull);

      final profile = await transport.call(
        (api) => api.profiles.createProfile(
          idempotencyKey: UuidV7().next(),
          body: const FinanceProfileCreate(
            template: ProfileTemplate.investment,
            name: 'Інвестиції',
          ),
        ),
      );
      final flexToken = 'ibkr-fake-e2e-confirms-$stamp';
      final connection = await transport.call(
        (api) => api.connections.createConnection(
          idempotencyKey: UuidV7().next(),
          body: ConnectionCreate(
            connector: 'ibkr_flex',
            credentials: ConnectionCredentials(
              token: flexToken,
              requestId: '123456',
              confirmQueryId: '9123456',
            ),
          ),
        ),
      );
      expect(connection.status, ConnectionStatus.active);
      final discovered = await transport.call(
        (api) => api.connections.listConnectionAccounts(id: connection.id),
      );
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
      final brokers = {
        for (final a in assigned.items)
          if (a.state == ConnectionAccountState.assigned) a.accountId!,
      };
      expect(brokers, isNotEmpty);

      Future<SyncRun> sync() async {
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
            fail('the sync run is still ${run.status.toJson()}');
          }
          await Future<void>.delayed(const Duration(milliseconds: 500));
          final id = run.id;
          run = await transport.call(
            (api) => api.connections.getSyncRun(id: id),
          );
        }
        expect(run.status, SyncRunStatus.succeeded, reason: run.errorCode);
        final c = run.counts;
        print(
          'sync ${run.id}: fetched=${c.fetched} posted=${c.posted} '
          'duplicates=${c.duplicates} confirmed=${c.confirmed} '
          'replaced=${c.replaced} reversed=${c.reversed}',
        );
        return run;
      }

      /// Today's provisional trades are visible and nothing differs from
      /// the statement as of its date.
      // Every non-zero difference, reported once the steps have run.
      final differences = <String>[];
      Future<void> provisionalAndReconciled() async {
        final holdings = await transport.call(
          (api) => api.investments.listHoldings(profile: profile.id),
        );
        final provisional = [
          for (final h in holdings.items)
            if (brokers.contains(h.accountId) && h.provisionalQuantity != null)
              h,
        ];
        expect(provisional, isNotEmpty, reason: 'no provisional holding');
        for (final h in holdings.items) {
          if (!brokers.contains(h.accountId) || h.reportedQuantity == null) {
            continue;
          }
          print(
            'ibkr ${h.commodity}: book=${h.quantity} '
            'provisional=${h.provisionalQuantity} '
            'reported=${h.reportedQuantity} difference=${h.difference}',
          );
          if (h.difference!.unscaledValue != BigInt.zero) {
            differences.add('holding ${h.commodity} ${h.difference}');
          }
        }
        // Cash holdings carry a provisional part too; lots exist only for
        // instruments.
        final h = provisional.firstWhere((h) => h.instrumentId != null);
        final lots = await transport.call(
          (api) => api.investments.listLots(
            account: h.accountId,
            instrument: h.instrumentId!,
          ),
        );
        expect(lots.lots.any((l) => l.provisional ?? false), isTrue);
        final operations = await transport.call(
          (api) =>
              api.investments.listInvestmentOperations(account: h.accountId),
        );
        final pending = [
          for (final o in operations.items)
            if (o.provisional ?? false) o,
        ];
        expect(pending, isNotEmpty);
        for (final o in pending) {
          print(
            'provisional ${o.type.toJson()} ${o.commodity} ${o.occurredAt}',
          );
        }

        for (final id in brokers) {
          final account = await transport.call(
            (api) => api.accounts.getAccount(id: id),
          );
          for (final b in account.balances) {
            final reported = b.reported;
            if (reported == null) continue;
            final scale = [
              b.amount.scale,
              reported.scale,
              b.provisional?.scale ?? 0,
            ].reduce((a, b) => a > b ? a : b);
            BigInt at(WireDecimal? d) => d == null
                ? BigInt.zero
                : d.unscaledValue * BigInt.from(10).pow(scale - d.scale);
            print(
              'balance ${b.commodity}: amount=${b.amount} '
              'provisional=${b.provisional} reported=$reported',
            );
            if (at(b.amount) - at(b.provisional) - at(reported) !=
                BigInt.zero) {
              differences.add('balance ${b.commodity}');
            }
          }
        }
      }

      await sync();
      await provisionalAndReconciled();

      // A re-auth without the confirmations id keeps it: the trades stay
      // provisional and the next run reads the confirmations again.
      await transport.call(
        (api) => api.connections.updateConnectionCredentials(
          id: connection.id,
          idempotencyKey: UuidV7().next(),
          body: ConnectionCredentialsUpdate(
            credentials: ConnectionCredentials(
              token: flexToken,
              requestId: '123456',
            ),
          ),
        ),
      );
      await sync();
      await provisionalAndReconciled();
      expect(differences, isEmpty);
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
