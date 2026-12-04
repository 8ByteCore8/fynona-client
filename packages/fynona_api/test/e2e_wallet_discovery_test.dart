@Tags(['e2e'])
library;

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

import 'support/e2e.dart';

/// End to end against a running sandbox server (M6 wallet token discovery,
/// card client-e2e): an Ethereum wallet on the server's fake chain is
/// synced and its discovered tokens are listed per state; an unknown asset
/// and an account that is not a connected wallet are `404`.
///
/// The sandbox's fake chain (server internal/connector/onchain/fake.go)
/// holds only the tracked tokens for any address and zero of every other
/// listed token, and zero-balance discoveries are hidden: the sandbox has no
/// way to make the server discover a token. Confirm, ignore and un-ignore of
/// a discovered token, and the ignored state across syncs, stay with the
/// server's tests (TestWalletDiscovery); this suite covers the routes on the
/// empty lists and the typed `404`, and that a second sync keeps them so.
/// Never a live chain: tool/e2e.sh unsets FYNONA_ONCHAIN_*_URL.
///
/// ```sh
/// FYNONA_API_URL=http://127.0.0.1:8080 FYNONA_SERVER_LOG=/path/to/server.log \
/// dart test test/e2e_wallet_discovery_test.dart
/// ```
void main() {
  final e2e = E2e.fromEnvironment();

  test(
    'discovered assets of a synced wallet: every state list is empty; '
    '404 for an unknown asset',
    () async {
      final transport = e2e.transport();
      await e2e.signUp(transport, e2e.email('wallet'));
      final profile = await transport.call(
        (api) => api.profiles.createProfile(
          idempotencyKey: UuidV7().next(),
          body: const FinanceProfileCreate(
            template: ProfileTemplate.investment,
            name: 'Інвестиції',
          ),
        ),
      );
      final connection = await transport.call(
        (api) => api.connections.createConnection(
          idempotencyKey: UuidV7().next(),
          body: const ConnectionCreate(
            connector: 'onchain_evm',
            credentials: ConnectionCredentials(
              // EIP-55 test vector: the fake chain answers any valid address.
              address: '0x5aAeb6053F3E94C9b9A09f33669435E7Ef1BeAed',
              network: ConnectionCredentialsNetwork.ethereum,
            ),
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
                  profileId: profile.id,
                ),
            ],
          ),
        ),
      );
      final wallet = assigned.items.first.accountId!;

      Future<void> sync() async {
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
            fail('the wallet sync run is still ${run.status.toJson()}');
          }
          await Future<void>.delayed(const Duration(milliseconds: 500));
          final id = run.id;
          run = await transport.call(
            (api) => api.connections.getSyncRun(id: id),
          );
        }
        expect(run.status, SyncRunStatus.succeeded, reason: run.errorCode);
      }

      Future<Map<String, List<DiscoveredAsset>>> lists() async => {
        for (final state in [
          null,
          ListDiscoveredAssetsState.discovered,
          ListDiscoveredAssetsState.ignored,
          ListDiscoveredAssetsState.confirmed,
        ])
          state?.toJson() ?? 'visible': (await transport.call(
            (api) =>
                api.connections.listDiscoveredAssets(id: wallet, state: state),
          )).items,
      };

      await sync();
      final first = await lists();
      for (final MapEntry(key: state, value: items) in first.entries) {
        expect(items, isEmpty, reason: state);
      }
      print('wallet synced: no token discovered on the fake chain');

      // The tracked tokens are holdings, not discoveries.
      final holdings = await transport.call(
        (api) => api.investments.listHoldings(profile: profile.id),
      );
      expect(holdings.items.where((h) => h.accountId == wallet), isNotEmpty);

      Matcher notFound() => throwsA(
        isA<ApiProblemException>()
            .having((e) => e.status, 'status', 404)
            .having((e) => e.code, 'code', 'not_found'),
      );
      for (final state in [
        DiscoveredAssetUpdateState.confirmed,
        DiscoveredAssetUpdateState.ignored,
        DiscoveredAssetUpdateState.discovered,
      ]) {
        await expectLater(
          transport.call(
            (api) => api.connections.updateDiscoveredAsset(
              id: wallet,
              assetId: UuidV7().next(),
              idempotencyKey: UuidV7().next(),
              body: DiscoveredAssetUpdate(state: state),
            ),
          ),
          notFound(),
          reason: state.toJson(),
        );
      }

      // Another account of the user is not a connected wallet.
      final manual = await transport.call(
        (api) => api.accounts.createAccount(
          idempotencyKey: UuidV7().next(),
          body: AccountCreate(
            profileId: profile.id,
            kind: AccountKind.bank,
            currency: 'UAH',
            name: 'Рахунок',
          ),
        ),
      );
      await expectLater(
        transport.call(
          (api) => api.connections.listDiscoveredAssets(id: manual.id),
        ),
        notFound(),
      );

      // A second sync keeps the lists as they were.
      await sync();
      final second = await lists();
      for (final MapEntry(key: state, value: items) in second.entries) {
        expect(items, isEmpty, reason: state);
      }
    },
    skip: e2e.skip,
    timeout: const Timeout(Duration(minutes: 4)),
  );
}
