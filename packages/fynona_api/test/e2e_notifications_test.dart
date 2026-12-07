@Tags(['e2e'])
library;

import 'dart:convert';

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

import 'support/e2e.dart';

/// End to end against a running sandbox server (M7 inbox and delivery,
/// card client-inbox): a connection driven to `needs_reauth` by the fake
/// connector's `-revoked` token gives one inbox row and one `sent` push to
/// the `fake-` device; an FOP profile past 80 % of its limit gives one
/// `fop_limit` row, and a later operation none more; a
/// `fake-unregistered-` device loses its token after a delivery; one row
/// and then all are marked read; a switched-off kind gives nothing.
///
/// The sandbox sends push with its fake sender; the operator hook's
/// `push-deliveries` reads what it delivered (it needs FYNONA_DATABASE_URL).
///
/// ```sh
/// FYNONA_API_URL=http://127.0.0.1:8080 FYNONA_SERVER_LOG=/path/to/server.log \
/// FYNONA_E2E_PLAN_HOOK=/path/to/hook FYNONA_DATABASE_URL=postgres://... \
/// dart test test/e2e_notifications_test.dart
/// ```
void main() {
  final e2e = E2e.fromEnvironment();

  /// What the fake push sender delivered to [email], oldest first.
  Future<List<Map<String, Object?>>> deliveries(String email) async {
    final result = await e2e.operatorOk(['push-deliveries', email]);
    return [
      for (final line in const LineSplitter().convert('${result.stdout}'))
        if (line.startsWith('{')) jsonDecode(line) as Map<String, Object?>,
    ];
  }

  /// Polls [read] until [done] holds, up to 90 seconds.
  Future<T> until<T>(
    Future<T> Function() read,
    bool Function(T value) done,
    String what,
  ) async {
    final deadline = DateTime.now().add(const Duration(seconds: 90));
    while (true) {
      final value = await read();
      if (done(value)) return value;
      if (DateTime.now().isAfter(deadline)) fail('timed out waiting for $what');
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
  }

  Future<List<Notification>> inbox(ApiTransport t, {bool? unread}) async =>
      (await t.listNotifications(
        limit: 100,
        unread: unread,
        language: 'en',
      )).items;

  DeviceRegistration device(String token) => DeviceRegistration(
    platform: DevicePlatform.android,
    pushToken: token,
    appVersion: '0.1.0',
    name: 'e2e phone',
  );

  /// Connects the fake bank, renews its credentials with a fresh
  /// `-revoked` token (accepted, refused afterwards) and waits until a sync
  /// leaves it `needs_reauth`.
  Future<String> revokeConnection(ApiTransport t) async {
    final connection = await t.call(
      (api) => api.connections.createConnection(
        idempotencyKey: UuidV7().next(),
        body: ConnectionCreate(
          connector: 'fake',
          credentials: ConnectionCredentials(token: 'fake-${UuidV7().next()}'),
        ),
      ),
    );
    final renewed = await t.call(
      (api) => api.connections.updateConnectionCredentials(
        id: connection.id,
        idempotencyKey: UuidV7().next(),
        body: ConnectionCredentialsUpdate(
          credentials: ConnectionCredentials(
            token: 'fake-${UuidV7().next()}-revoked',
          ),
        ),
      ),
    );
    expect(renewed.status, ConnectionStatus.active);
    try {
      await t.call(
        (api) => api.connections.createSyncRun(
          id: connection.id,
          idempotencyKey: UuidV7().next(),
        ),
      );
    } on ApiProblemException catch (e) {
      // The renewal already queued a sync, which may be running.
      print('sync request: ${e.status} ${e.code}');
    }
    await until(
      () => t.call((api) => api.connections.getConnection(id: connection.id)),
      (c) => c.status == ConnectionStatus.needsReauth,
      'needs_reauth',
    );
    return connection.id;
  }

  test(
    'needs_reauth and FOP 80 % reach the inbox and the fake device; '
    'unregistered token dropped; read and read-all',
    () async {
      final transport = e2e.transport();
      final email = e2e.email('inbox');
      await e2e.signUp(transport, email);
      final phone = UuidV7().next();
      await transport.registerDevice(phone, device('fake-${UuidV7().next()}'));

      // A connection that needs reauthorisation: one row, one push sent.
      final connectionId = await revokeConnection(transport);
      final attention = await until(
        () => inbox(transport),
        (items) =>
            items.any((n) => n.kind == NotificationKind.connectionAttention),
        'the connection_attention row',
      );
      final row = attention.singleWhere(
        (n) => n.kind == NotificationKind.connectionAttention,
      );
      expect(row.data['connection_id'], connectionId);
      expect(row.readAt, isNull);
      expect(row.title, isNotEmpty);
      final sent = await until(
        () => deliveries(email),
        (rows) => rows.any((r) => r['kind'] == 'connection_attention'),
        'the connection_attention delivery',
      );
      final attentionSent = sent
          .where((r) => r['kind'] == 'connection_attention')
          .toList();
      expect(attentionSent, hasLength(1));
      expect(attentionSent.single['status'], 'sent');
      expect(attentionSent.single['device_install_id'], phone);
      print(
        'connection $connectionId: 1 row, delivery ${attentionSent.single}',
      );

      // One row read; it leaves the unread list.
      await transport.markNotificationRead(row.id);
      expect(
        (await inbox(transport, unread: true)).map((n) => n.id),
        isNot(contains(row.id)),
      );
      expect((await inbox(transport)).single.readAt, isNotNull);

      // A second device whose token the channel no longer knows.
      final gone = UuidV7().next();
      await transport.registerDevice(
        gone,
        device('fake-unregistered-${UuidV7().next()}'),
      );

      // An FOP profile past 80 % of its limit.
      final fop = await transport.call(
        (api) => api.profiles.createProfile(
          idempotencyKey: UuidV7().next(),
          body: const FinanceProfileCreate(
            template: ProfileTemplate.fop,
            name: 'ФОП e2e inbox',
          ),
        ),
      );
      final year = DateTime.now().toUtc().year;
      await transport.call(
        (api) => api.profiles.addRegime(
          id: fop.id,
          idempotencyKey: UuidV7().next(),
          body: RegimeCreate(
            regime: RegimeCode.fopG1,
            vatPayer: false,
            effectiveFrom: '$year-01-01',
          ),
        ),
      );
      Future<FopTurnover> turnover() => transport.call(
        (api) => api.analytics.getFopTurnover(profileId: fop.id),
      );
      var start = await turnover();
      if (start.status.toJson() == 'not_applicable') {
        await addVersion(e2e, '$year-01-01', '1000000');
        start = await turnover();
      }
      expect(start.status.toJson(), 'ok');
      final limit = cents('${start.limit!.annualLimit.amount}');
      final account = await transport.call(
        (api) => api.accounts.createAccount(
          idempotencyKey: UuidV7().next(),
          body: AccountCreate(
            profileId: fop.id,
            kind: AccountKind.bank,
            currency: 'UAH',
            name: 'Рахунок ФОП',
          ),
        ),
      );
      final sales = (await transport.call(
        (api) => api.categories.listCategories(profileId: fop.id),
      )).items.firstWhere((c) => c.kind == CategoryKind.income && c.revenue);
      Future<void> sell(BigInt minor) => transport.call(
        (api) => api.transactions.createTransaction(
          idempotencyKey: UuidV7().next(),
          body: TransactionCreate(
            accountId: account.id,
            kind: TransactionCreateKind.income,
            amount: WireDecimal.parse(wire(minor)),
            occurredAt: DateTime.now().toUtc().subtract(
              const Duration(minutes: 5),
            ),
            description: 'Оплата за послуги',
            categoryId: sales.id,
          ),
        ),
      );
      await sell(limit * BigInt.from(85) ~/ BigInt.from(100));
      bool fopRow(Notification n) =>
          n.kind == NotificationKind.fopLimit && n.data['profile_id'] == fop.id;
      await until(
        () => inbox(transport),
        (items) => items.any(fopRow),
        'the fop_limit row',
      );
      final fopDeliveries = await until(
        () => deliveries(email),
        (rows) => rows.where((r) => r['kind'] == 'fop_limit').length >= 2,
        'the fop_limit deliveries',
      );
      final byDevice = {
        for (final r in fopDeliveries)
          if (r['kind'] == 'fop_limit') r['device_install_id']: r['status'],
      };
      expect(byDevice, {phone: 'sent', gone: 'unregistered'});
      final devices = {
        for (final d in await transport.listDevices()) d.installId: d,
      };
      expect(devices[gone]!.pushEnabled, isFalse);
      expect(devices[phone]!.pushEnabled, isTrue);
      print('fop ${fop.id}: deliveries $byDevice');

      // Evaluated again by one more sale: no second row. The job runs
      // after the booking, so the turnover moving is waited for first.
      await sell(BigInt.one);
      await until(
        turnover,
        (t) =>
            cents('${t.revenue.amount}') >
            limit * BigInt.from(85) ~/ BigInt.from(100),
        'the second sale',
      );
      await Future<void>.delayed(const Duration(seconds: 5));
      expect((await inbox(transport)).where(fopRow), hasLength(1));

      // Read-all leaves nothing unread.
      expect(await inbox(transport, unread: true), isNotEmpty);
      await transport.markAllNotificationsRead();
      expect(await inbox(transport, unread: true), isEmpty);
      expect((await inbox(transport)).every((n) => n.readAt != null), isTrue);
    },
    skip: e2e.skip,
    timeout: const Timeout(Duration(minutes: 5)),
  );

  test(
    'a switched-off kind creates nothing',
    () async {
      final transport = e2e.transport();
      final email = e2e.email('inbox-off');
      await e2e.signUp(transport, email);
      await transport.registerDevice(
        UuidV7().next(),
        device('fake-${UuidV7().next()}'),
      );
      final preferences = await transport.getNotificationPreferences();
      await transport.updateNotificationPreferences(
        const NotificationPreferencesUpdate(connectionAttention: false),
        etag: preferences.etag,
      );
      // The row would be written in the same transaction as the status.
      await revokeConnection(transport);
      expect(await inbox(transport), isEmpty);
      expect(await deliveries(email), isEmpty);
      print('connection_attention off: no row, no delivery');
    },
    skip: e2e.skip,
    timeout: const Timeout(Duration(minutes: 3)),
  );
}

/// Minor units of a two-decimal amount.
BigInt cents(String wire) {
  final parts = wire.split('.');
  final fraction = (parts.length > 1 ? parts[1] : '').padRight(2, '0');
  return BigInt.parse(parts[0]) * BigInt.from(100) +
      BigInt.parse(fraction.substring(0, 2));
}

String wire(BigInt minor) =>
    '${minor ~/ BigInt.from(100)}.'
    '${(minor % BigInt.from(100)).toString().padLeft(2, '0')}';

/// Adds a first-group FOP limit version through the operator hook; the
/// same version from an earlier run of this database is refused as an
/// overlap and stands.
Future<void> addVersion(E2e e2e, String from, String amount) async {
  final result = await e2e.operator(['fop-limit-add', '1', from, amount]);
  if (result.exitCode == 1 &&
      '${result.stderr}'.contains('422 fop_limit.overlap')) {
    return;
  }
  expect(result.exitCode, 0, reason: '${result.stderr}');
}
