@Tags(['e2e'])
library;

import 'dart:io' as io;

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

/// End to end against a running sandbox server, which serves the fake
/// monobank QR and Checkbox providers (card client-business criterion 6): a
/// ФОП profile connects `monobank_qr` and `checkbox`, its acquiring payments
/// arrive with their fees, the acquirer's bank inflow is linked to them
/// (many → one, DOM-51), the card receipt with the RRN of a payment is
/// attached to it (DOM-53), the card receipt nothing matched waits in
/// Звірка, and the cash register is the profile's «Каса» (DOM-54).
///
/// Business connectors need `connectors.business` (MON-1); granting a plan is
/// an operator action outside the public API, so the test calls the
/// executable named by FYNONA_E2E_PLAN_HOOK with the test user's email.
///
/// ```sh
/// FYNONA_API_URL=http://127.0.0.1:8080 FYNONA_SERVER_LOG=/path/to/server.log \
/// FYNONA_E2E_PLAN_HOOK=/path/to/grant-plan dart test test/e2e_business_test.dart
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

  /// A decimal string in minor units of a two-decimal currency.
  BigInt cents(String wire) {
    final negative = wire.startsWith('-');
    final parts = (negative ? wire.substring(1) : wire).split('.');
    final fraction = (parts.length > 1 ? parts[1] : '').padRight(2, '0');
    final value =
        BigInt.parse(parts[0]) * BigInt.from(100) +
        BigInt.parse(fraction.substring(0, 2));
    return negative ? -value : value;
  }

  String wire(BigInt minor) {
    final negative = minor.isNegative;
    final abs = minor.abs();
    final units = abs ~/ BigInt.from(100);
    final rest = (abs % BigInt.from(100)).toString().padLeft(2, '0');
    return '${negative ? '-' : ''}$units.$rest';
  }

  test(
    'acquiring payments + fee + settlement linked, card receipt attached',
    () async {
      if (planHook.isEmpty) {
        fail(
          'FYNONA_E2E_PLAN_HOOK is not set: business connectors need a plan '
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
      final email =
          'e2e-biz-${DateTime.now().microsecondsSinceEpoch}@example.com';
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
      final fop = await transport.call(
        (api) => api.profiles.createProfile(
          idempotencyKey: UuidV7().next(),
          body: const FinanceProfileCreate(
            template: ProfileTemplate.fop,
            name: 'ФОП e2e',
          ),
        ),
      );

      final catalog = await transport.call(
        (api) => api.connections.listConnectors(),
      );
      final kinds = {for (final c in catalog.items) c.id: c.credentialKind};
      expect(kinds['monobank_qr'], ConnectorManifestCredentialKind.token);
      expect(kinds['checkbox'], ConnectorManifestCredentialKind.licensePin);

      /// Connects [connector], assigns every discovered account to the ФОП
      /// profile and syncs until a run succeeds.
      Future<List<ConnectionAccount>> connect(
        String connector,
        ConnectionCredentials credentials,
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
        final discovered = await transport.call(
          (api) => api.connections.listConnectionAccounts(id: connection.id),
        );
        expect(discovered.items, isNotEmpty);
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
                    profileId: fop.id,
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
        final deadline = DateTime.now().add(const Duration(seconds: 90));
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
          '$connector sync: fetched=${run.counts.fetched} '
          'posted=${run.counts.posted} duplicates=${run.counts.duplicates}',
        );
        return assigned.items;
      }

      // monobank QR: the merchant posts to «Расчёты с эквайрингом» (DOM-50).
      final merchant = await connect(
        'monobank_qr',
        const ConnectionCredentials(token: 'mqr-fake-e2e'),
      );
      expect(merchant.single.kind, ConnectionAccountKind.acquiring);
      // Checkbox by licence key and PIN: the register becomes «Каса».
      final register = await connect(
        'checkbox',
        const ConnectionCredentials(
          licenseKey: 'cbx-fake-e2e',
          pinCode: '1234',
        ),
      );
      expect(register.single.kind, ConnectionAccountKind.cash);

      Future<List<Transaction>> operations() async => (await transport.call(
        (api) =>
            api.transactions.listTransactions(profileId: fop.id, limit: 200),
      )).items;

      final payments = [
        for (final t in await operations())
          if (t.acquiring != null) t,
      ];
      expect(payments, isNotEmpty);
      var net = BigInt.zero;
      for (final p in payments) {
        final a = p.acquiring!;
        // net = gross − fee, as the server wrote them (no float).
        expect(cents('${a.net}'), cents('${a.gross}') - cents('${a.fee}'));
        expect(a.settlementOperationId, isNull);
        net += cents('${a.net}');
        print(
          'payment ${p.id}: gross=${a.gross} fee=${a.fee} net=${a.net} '
          'rrn=${a.rrn}',
        );
      }
      expect(
        payments.any((p) => p.acquiring!.fee.toString() != '0.00'),
        isTrue,
      );

      // The acquirer's payout on the ФОП bank account: its text names the
      // acquirer, so it is matched with the payments (DOM-51, DOM-52).
      final bank = await transport.call(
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
      final inflow = await transport.call(
        (api) => api.transactions.createTransaction(
          idempotencyKey: UuidV7().next(),
          body: TransactionCreate(
            accountId: bank.id,
            kind: TransactionCreateKind.income,
            amount: WireDecimal.parse(wire(net)),
            occurredAt: DateTime.now().toUtc(),
            description: 'Відшкодування за еквайринг',
            counterparty: 'АТ «Універсал Банк»',
          ),
        ),
      );
      final settlement = await transport.call(
        (api) => api.links.listLinks(operationId: inflow.id, limit: 50),
      );
      final link = settlement.items.singleWhere(
        (l) => l.type == LinkType.acquiring,
      );
      expect(link.status, LinkStatus.auto);
      expect(
        {for (final leg in link.legs) leg.operationId},
        {inflow.id, for (final p in payments) p.id},
      );
      print(
        'settlement ${link.id}: ${link.status.toJson()}, '
        '${link.legs.length - 1} payments → inflow ${wire(net)} UAH',
      );
      for (final p in payments) {
        final now = await transport.call(
          (api) => api.transactions.getTransaction(id: p.id),
        );
        expect(now.acquiring!.settlementLinkId, link.id);
        expect(now.acquiring!.settlementOperationId, inflow.id);
      }

      // The card receipt with a payment's RRN is attached to it (DOM-53).
      final withReceipt = [
        for (final t in await operations())
          if (t.acquiring != null && t.receipt != null) t,
      ];
      expect(withReceipt, isNotEmpty);
      final receipt = withReceipt.first.receipt!;
      expect(receipt.fiscalCode, isNotEmpty);
      final card = receipt.payments.singleWhere(
        (p) => p.method == ReceiptPaymentMethod.card,
      );
      expect(card.operationId, withReceipt.first.id);
      expect(card.rrn, withReceipt.first.acquiring!.rrn);
      print(
        'receipt ${receipt.fiscalCode} total=${receipt.total.amount} '
        '${receipt.total.currency} on payment rrn=${card.rrn}',
      );

      // A card receipt nothing matched waits in Звірка.
      final unmatched = await transport.call(
        (api) => api.links.listUnmatchedReceipts(profileId: fop.id),
      );
      expect(unmatched.items, isNotEmpty);
      expect(
        unmatched.items.every(
          (r) => r.payments.any(
            (p) =>
                p.method == ReceiptPaymentMethod.card && p.operationId == null,
          ),
        ),
        isTrue,
      );
      print('unmatched card receipts: ${unmatched.items.length}');

      // «Каса» is a cash account of the profile with its balance.
      final accounts = await transport.call(
        (api) => api.accounts.listAccounts(profileId: fop.id),
      );
      final kasa = accounts.items.singleWhere(
        (a) => a.id == register.single.accountId,
      );
      expect(kasa.kind, AccountKind.cash);
      final balance = await transport.call(
        (api) => api.accounts.getAccountBalances(id: kasa.id),
      );
      print(
        '«${kasa.name}» balance: '
        '${[for (final m in balance.items) '${m.amount} ${m.currency}']}',
      );
      expect(balance.items, isNotEmpty);
    },
    skip: skip,
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
