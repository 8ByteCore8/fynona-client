@Tags(['e2e'])
library;

import 'dart:async';
import 'dart:io' as io;

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

/// End to end against a running sandbox server, which registers the `fake`
/// connector (card client-events criterion 7): the live event stream opens
/// with a one-time ticket, a sync of a fake connection sends its events,
/// and the operations list read after `sync_run.succeeded` has the synced
/// operations. New credentials for the connection keep its id (INT-14).
///
/// ```sh
/// FYNONA_API_URL=http://127.0.0.1:8080 FYNONA_SERVER_LOG=/path/to/server.log \
///   dart test test/e2e_events_test.dart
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
    'sync a fake connection → events arrive → operations list updates',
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
          'e2e-events-${DateTime.now().microsecondsSinceEpoch}@example.com';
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

      // The stream: a ticket by REST, offered as a subprotocol (API-41).
      final stream = transport.eventStream();
      addTearDown(stream.close);
      final events = <LiveEvent>[];
      final arrived = StreamController<LiveEvent>.broadcast();
      stream.events.listen((e) {
        events.add(e);
        arrived.add(e);
      });
      final opened = stream.connectedChanges.firstWhere((c) => c);
      stream.resume();
      await opened.timeout(const Duration(seconds: 15));
      expect(stream.connected, isTrue);

      /// The first event that passes [test], also one that already came.
      Future<LiveEvent> next(bool Function(LiveEvent) test) {
        final coming = arrived.stream
            .firstWhere(test)
            .timeout(const Duration(seconds: 90));
        final seen = events.where(test).firstOrNull;
        if (seen == null) return coming;
        coming.ignore();
        return Future.value(seen);
      }

      final profileEvent = next((e) => e.type == 'profile.created');
      final profile = await transport.call(
        (api) => api.profiles.createProfile(
          idempotencyKey: UuidV7().next(),
          body: const FinanceProfileCreate(
            template: ProfileTemplate.personal,
            name: 'Особистий e2e',
          ),
        ),
      );
      final created = await profileEvent;
      expect(created.kind, 'profile');
      expect(created.resourceId, profile.id);
      expect(created.id, isNotNull);

      final connectionEvent = next(
        (e) => e.kind == 'connection' && e.type == 'connection.created',
      );
      final connection = await transport.call(
        (api) => api.connections.createConnection(
          idempotencyKey: UuidV7().next(),
          body: const ConnectionCreate(
            connector: 'fake',
            credentials: ConnectionCredentials(token: 'fake-e2e-events'),
          ),
        ),
      );
      expect((await connectionEvent).resourceId, connection.id);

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
      final moneyIds = {
        for (final a in assigned.items)
          if (a.state == ConnectionAccountState.assigned) a.accountId!,
      };
      expect(moneyIds, isNotEmpty);
      final before = await transport.call(
        (api) => api.transactions.listTransactions(profileId: profile.id),
      );
      expect(
        before.items.where((t) => moneyIds.contains(t.accountId)),
        isEmpty,
      );

      // «Синхронізувати»: the run's end comes as an event, not by polling.
      final run = await transport.call(
        (api) => api.connections.createSyncRun(
          id: connection.id,
          idempotencyKey: UuidV7().next(),
        ),
      );
      final finished = await next(
        (e) =>
            e.kind == 'sync_run' &&
            e.resourceId == run.id &&
            (e.type == 'sync_run.succeeded' || e.type == 'sync_run.failed'),
      );
      expect(finished.type, 'sync_run.succeeded');
      expect(
        events.where(
          (e) => e.kind == 'transaction' && e.type.endsWith('.created'),
        ),
        isNotEmpty,
      );
      print(
        'events: ${events.length}, types: '
        '${{for (final e in events) e.type}.join(', ')}; last id ${stream.lastId}',
      );

      // The list read on that event has the synced operations (CLI-1).
      final after = await transport.call(
        (api) => api.transactions.listTransactions(
          profileId: profile.id,
          limit: 100,
        ),
      );
      final synced = after.items.where((t) => moneyIds.contains(t.accountId));
      expect(synced, isNotEmpty);
      expect(synced.every((t) => t.source == 'fake'), isTrue);
      print('operations after the event: ${synced.length}');

      // A dropped connection resumes after the last event id.
      final lastId = stream.lastId;
      stream.pause();
      expect(stream.connected, isFalse);
      final reopened = stream.connectedChanges.firstWhere((c) => c);
      stream.resume();
      await reopened.timeout(const Duration(seconds: 15));
      expect(stream.lastId, lastId);

      // New credentials keep the connection id (INT-14).
      final renewed = await transport.call(
        (api) => api.connections.updateConnectionCredentials(
          id: connection.id,
          idempotencyKey: UuidV7().next(),
          body: const ConnectionCredentialsUpdate(
            credentials: ConnectionCredentials(token: 'fake-e2e-events'),
          ),
        ),
      );
      expect(renewed.id, connection.id);
      expect(renewed.status, ConnectionStatus.active);
      final listed = await transport.call(
        (api) => api.connections.listConnections(),
      );
      expect([for (final c in listed.items) c.id], [connection.id]);
      await arrived.close();
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
