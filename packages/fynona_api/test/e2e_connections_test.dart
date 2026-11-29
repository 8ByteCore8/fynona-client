@Tags(['e2e'])
library;

import 'dart:io' as io;

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

/// End to end against a running sandbox server, which registers the `fake`
/// connector (card client-connections criterion 7): connect `fake` → assign
/// its accounts → sync → the operations are visible, then delete the
/// connection keeping its accounts as an archive (DOM-23).
///
/// ```sh
/// FYNONA_API_URL=http://127.0.0.1:8080 FYNONA_SERVER_LOG=/path/to/server.log \
///   dart test test/e2e_connections_test.dart
/// ```
void main() {
  final env = io.Platform.environment;
  final baseUrl = env['FYNONA_API_URL'] ?? '';
  final logPath = env['FYNONA_SERVER_LOG'] ?? '';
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
    'connect fake → assign → sync → operations visible → delete',
    () async {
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
      final email =
          'e2e-conn-${DateTime.now().microsecondsSinceEpoch}@example.com';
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
      final profile = await transport.call(
        (api) => api.profiles.createProfile(
          idempotencyKey: UuidV7().next(),
          body: const FinanceProfileCreate(
            template: ProfileTemplate.personal,
            name: 'Особистий e2e',
          ),
        ),
      );

      // The catalog has the sandbox's fake bank with a token (INT-22).
      final catalog = await transport.call(
        (api) => api.connections.listConnectors(),
      );
      final fake = catalog.items.firstWhere((c) => c.id == 'fake');
      expect(fake.credentialKind, ConnectorManifestCredentialKind.token);

      // Refused credentials, then the real connect (DOM-21, SEC-30).
      await expectLater(
        transport.call(
          (api) => api.connections.createConnection(
            idempotencyKey: UuidV7().next(),
            body: const ConnectionCreate(
              connector: 'fake',
              credentials: ConnectionCreateCredentials(token: 'not-fake'),
            ),
          ),
        ),
        throwsA(
          isA<ApiProblemException>().having(
            (e) => e.code,
            'code',
            'connection.credentials_invalid',
          ),
        ),
      );
      final connection = await transport.call(
        (api) => api.connections.createConnection(
          idempotencyKey: UuidV7().next(),
          body: const ConnectionCreate(
            connector: 'fake',
            credentials: ConnectionCreateCredentials(token: 'fake-e2e-client'),
          ),
        ),
      );
      expect(connection.connector, 'fake');
      expect(connection.status, ConnectionStatus.active);
      final listed = await transport.call(
        (api) => api.connections.listConnections(),
      );
      expect([for (final c in listed.items) c.id], [connection.id]);

      // Every discovered account is assigned to the profile.
      final discovered = await transport.call(
        (api) => api.connections.listConnectionAccounts(id: connection.id),
      );
      expect(discovered.items, isNotEmpty);
      expect(
        discovered.items.every((a) => a.state == ConnectionAccountState.new2),
        isTrue,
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
      final moneyIds = {
        for (final a in assigned.items)
          if (a.state == ConnectionAccountState.assigned) a.accountId!,
      };
      expect(moneyIds, hasLength(discovered.items.length));
      final accounts = await transport.call(
        (api) => api.accounts.listAccounts(profileId: profile.id),
      );
      final connected = accounts.items.where((a) => moneyIds.contains(a.id));
      expect(connected, hasLength(moneyIds.length));
      for (final a in connected) {
        expect(a.source, AccountSource.connection);
        expect(a.connectionId, connection.id);
      }

      // «Синхронізувати» and the run read until it finishes (API-33).
      var run = await transport.call(
        (api) => api.connections.createSyncRun(
          id: connection.id,
          idempotencyKey: UuidV7().next(),
        ),
      );
      expect(run.connectionId, connection.id);
      final deadline = DateTime.now().add(const Duration(seconds: 90));
      while (run.status == SyncRunStatus.queued ||
          run.status == SyncRunStatus.running) {
        if (DateTime.now().isAfter(deadline)) {
          fail('the sync run is still ${run.status.toJson()}');
        }
        await Future<void>.delayed(const Duration(milliseconds: 500));
        final id = run.id;
        run = await transport.call((api) => api.connections.getSyncRun(id: id));
      }
      expect(run.status, SyncRunStatus.succeeded, reason: run.errorCode);
      print(
        'sync run ${run.id}: trigger=${run.trigger.toJson()} '
        'fetched=${run.counts.fetched} posted=${run.counts.posted} '
        'duplicates=${run.counts.duplicates} holds=${run.counts.holds}',
      );

      // The operations are visible on the connected accounts.
      final operations = await transport.call(
        (api) => api.transactions.listTransactions(
          profileId: profile.id,
          limit: 100,
        ),
      );
      final synced = operations.items.where(
        (t) => moneyIds.contains(t.accountId),
      );
      expect(synced, isNotEmpty);
      expect(synced.every((t) => t.source == 'fake'), isTrue);
      print('operations visible: ${synced.length}');

      // Delete, keeping the accounts as an archive (DOM-23).
      await transport.call(
        (api) => api.connections.deleteConnection(
          id: connection.id,
          deleteData: false,
          idempotencyKey: UuidV7().next(),
        ),
      );
      final after = await transport.call(
        (api) => api.connections.listConnections(),
      );
      expect(after.items, isEmpty);
      final kept = await transport.call(
        (api) => api.accounts.listAccounts(profileId: profile.id),
      );
      final archived = kept.items.where((a) => moneyIds.contains(a.id));
      expect(archived, hasLength(moneyIds.length));
      expect(archived.every((a) => a.archived), isTrue);
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
