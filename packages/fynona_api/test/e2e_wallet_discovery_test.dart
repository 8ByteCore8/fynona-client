@Tags(['e2e'])
library;

import 'package:fynona_api/fynona_api.dart';
import 'package:test/test.dart';

import 'support/e2e.dart';

/// End to end against a running sandbox server (M6 wallet token discovery,
/// card client-e2e): an Ethereum wallet on the server's fake chain is synced
/// and the listed token it holds without tracking it is discovered, then
/// confirmed, ignored and un-ignored, and dropped to zero.
///
/// The sandbox's fake chain (server internal/connector/onchain/fake.go
/// `FakeBalances`) gives every EVM address an untracked LINK balance of 2.5
/// besides the tracked tokens, and zero of every other listed token, so each
/// synced wallet discovers exactly LINK. The operator hook's `chain-balance`
/// writes a per-address override into the file the sandbox re-reads on every
/// lookup (FYNONA_SANDBOX_CHAIN_BALANCES): the drop to zero and back. The
/// Free plan allows two connections, so the third wallet belongs to a second
/// user, who also checks that another user's wallet is `404`. Never a live
/// chain: tool/e2e.sh unsets FYNONA_ONCHAIN_*_URL.
///
/// ```sh
/// FYNONA_API_URL=http://127.0.0.1:8080 FYNONA_SERVER_LOG=/path/to/server.log \
/// FYNONA_E2E_PLAN_HOOK=/path/to/hook FYNONA_SANDBOX_CHAIN_BALANCES=/path/to/file \
/// dart test test/e2e_wallet_discovery_test.dart
/// ```
void main() {
  final e2e = E2e.fromEnvironment();

  test(
    'a synced wallet discovers exactly LINK; confirmed it is a priced holding; '
    'an ignored one stays ignored until un-ignored; typed 404 and 422',
    () async {
      final transport = e2e.transport();
      await e2e.signUp(transport, e2e.email('wallet'));
      final profile = await _profile(transport);
      // EIP-55 test vectors: the fake chain answers any valid address.
      final tracked = await _Wallet.connect(
        transport,
        profile,
        '0x5aAeb6053F3E94C9b9A09f33669435E7Ef1BeAed',
      );
      await tracked.sync();
      final lists = await tracked.lists();
      for (final state in ['visible', 'discovered']) {
        final items = lists[state]!;
        expect(items.map((a) => a.symbol), ['LINK'], reason: state);
        _expectLink(items.single);
      }
      for (final state in ['ignored', 'confirmed']) {
        expect(lists[state], isEmpty, reason: state);
      }
      final link = lists['visible']!.single;
      expect(link.state, DiscoveredAssetState.discovered);
      print('wallet synced: discovered LINK ${link.quantity}');

      // Confirm: tracked from the next sync, booked and valued.
      final confirmed = await tracked.set(
        link.id,
        DiscoveredAssetUpdateState.confirmed,
      );
      expect(confirmed.state, DiscoveredAssetState.confirmed);
      expect(confirmed.commodity, isNotNull);
      await tracked.sync();
      final after = await tracked.lists();
      expect(after['visible']!.map((a) => (a.id, a.state)), [
        (link.id, DiscoveredAssetState.confirmed),
      ]);
      expect(after['confirmed']!.map((a) => a.id), [link.id]);
      expect(after['discovered'], isEmpty);
      final holdings = await transport.call(
        (api) => api.investments.listHoldings(profile: profile.id),
      );
      final held = holdings.items.where(
        (h) =>
            h.accountId == tracked.account &&
            h.commodity == confirmed.commodity,
      );
      expect(held, hasLength(1), reason: 'the confirmed LINK holding');
      expect(held.single.quantity.compareTo(WireDecimal.parse('2.5')), 0);
      expect(held.single.price, isNotNull, reason: 'LINK is priced');
      print(
        'LINK confirmed: ${held.single.quantity} at '
        '${money(held.single.price!)}',
      );

      Matcher problem(int status, String code) => throwsA(
        isA<ApiProblemException>()
            .having((e) => e.status, 'status', status)
            .having((e) => e.code, 'code', code),
      );
      // A confirmed asset stays confirmed.
      await expectLater(
        tracked.set(link.id, DiscoveredAssetUpdateState.ignored),
        problem(422, 'request.unprocessable'),
      );
      for (final state in [
        DiscoveredAssetUpdateState.confirmed,
        DiscoveredAssetUpdateState.ignored,
        DiscoveredAssetUpdateState.discovered,
      ]) {
        await expectLater(
          tracked.set(UuidV7().next(), state),
          problem(404, 'not_found'),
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
        problem(404, 'not_found'),
      );
      // Another user's wallet.
      final other = e2e.transport();
      await e2e.signUp(other, e2e.email('wallet-other'));
      await expectLater(
        other.call(
          (api) => api.connections.listDiscoveredAssets(id: tracked.account),
        ),
        problem(404, 'not_found'),
      );
      await expectLater(
        other.call(
          (api) => api.connections.updateDiscoveredAsset(
            id: tracked.account,
            assetId: link.id,
            idempotencyKey: UuidV7().next(),
            body: const DiscoveredAssetUpdate(
              state: DiscoveredAssetUpdateState.ignored,
            ),
          ),
        ),
        problem(404, 'not_found'),
      );

      // Ignore on the second wallet: hidden, and still ignored after a sync.
      final ignoring = await _Wallet.connect(
        transport,
        profile,
        '0xfB6916095ca1df60bB79Ce92cE3Ea74c37c5d359',
      );
      await ignoring.sync();
      final found = (await ignoring.assets()).single;
      expect(found.symbol, 'LINK');
      expect(found.state, DiscoveredAssetState.discovered);
      final ignored = await ignoring.set(
        found.id,
        DiscoveredAssetUpdateState.ignored,
      );
      expect(ignored.state, DiscoveredAssetState.ignored);
      expect(await ignoring.assets(), isEmpty);
      await ignoring.sync();
      final hidden = await ignoring.lists();
      expect(hidden['visible'], isEmpty);
      expect(hidden['discovered'], isEmpty);
      expect(hidden['ignored']!.map((a) => (a.id, a.state)), [
        (found.id, DiscoveredAssetState.ignored),
      ]);
      // Un-ignore.
      final back = await ignoring.set(
        found.id,
        DiscoveredAssetUpdateState.discovered,
      );
      expect(back.state, DiscoveredAssetState.discovered);
      expect((await ignoring.assets()).map((a) => (a.id, a.state)), [
        (found.id, DiscoveredAssetState.discovered),
      ]);
      expect(await ignoring.assets(ListDiscoveredAssetsState.ignored), isEmpty);
      print('LINK ignored over a sync, then un-ignored');
    },
    skip: e2e.skip,
    timeout: const Timeout(Duration(minutes: 4)),
  );

  test(
    'a discovered LINK dropped to 0 through the operator hook is no longer '
    'listed and comes back with the same id',
    () async {
      final transport = e2e.transport();
      await e2e.signUp(transport, e2e.email('wallet-zero'));
      final profile = await _profile(transport);
      const address = '0xdbF03B407c01E7cD3CBea99509d93f8DDDC8C6FB';
      final wallet = await _Wallet.connect(transport, profile, address);
      await wallet.sync();
      final link = (await wallet.assets()).single;
      expect(link.symbol, 'LINK');
      expect(link.state, DiscoveredAssetState.discovered);

      await _chainBalance(e2e, address, '0');
      await wallet.sync();
      final zero = await wallet.lists();
      for (final MapEntry(key: state, value: items) in zero.entries) {
        expect(items, isEmpty, reason: state);
      }
      print('LINK at 0: not listed');

      await _chainBalance(e2e, address, '4000000000000000000');
      await wallet.sync();
      final again = await wallet.assets();
      expect(again.map((a) => (a.id, a.symbol, a.state)), [
        (link.id, 'LINK', DiscoveredAssetState.discovered),
      ]);
      expect(again.single.quantity.toJson(), '4.000000000000000000');
      print('LINK held again: ${again.single.quantity}, same id');
    },
    skip: e2e.skip,
    timeout: const Timeout(Duration(minutes: 4)),
  );
}

/// The Chainlink token contract on Ethereum (tokens.json), lower-case.
const _linkContract = '0x514910771af9ca656af840dff83e8264ecf986ca';

/// The sandbox's LINK as a sync of an untouched address reads it: 2.5 LINK
/// (`FakeBalances`), at the token's 18 decimals, exactly.
void _expectLink(DiscoveredAsset asset) {
  expect(asset.symbol, 'LINK');
  expect(asset.network, 'ethereum');
  expect(asset.contract, _linkContract);
  expect(asset.quantity.toJson(), '2.500000000000000000');
}

/// Sets the sandbox chain's LINK balance of [address] to [raw] minimal units
/// through the operator hook.
Future<void> _chainBalance(E2e e2e, String address, String raw) async {
  final result = await e2e.operator([
    'chain-balance',
    'ethereum',
    address,
    _linkContract,
    raw,
  ]);
  expect(
    result.exitCode,
    0,
    reason:
        'operator hook chain-balance failed:\n${result.stdout}\n'
        '${result.stderr}',
  );
}

Future<FinanceProfile> _profile(ApiTransport transport) => transport.call(
  (api) => api.profiles.createProfile(
    idempotencyKey: UuidV7().next(),
    body: const FinanceProfileCreate(
      template: ProfileTemplate.investment,
      name: 'Інвестиції',
    ),
  ),
);

/// An `onchain_evm` connection of one address, its account assigned to a
/// profile: the wallet money account and its discovered assets.
final class _Wallet {
  _Wallet._(this._transport, this._connection, this.account);

  static Future<_Wallet> connect(
    ApiTransport transport,
    FinanceProfile profile,
    String address,
  ) async {
    final connection = await transport.call(
      (api) => api.connections.createConnection(
        idempotencyKey: UuidV7().next(),
        body: ConnectionCreate(
          connector: 'onchain_evm',
          credentials: ConnectionCredentials(
            address: address,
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
    return _Wallet._(transport, connection.id, assigned.items.first.accountId!);
  }

  final ApiTransport _transport;
  final String _connection;

  /// The wallet money account.
  final String account;

  /// Runs a sync of the connection and expects it to succeed. A run already
  /// running when asked (such as the first one, which may have started
  /// before the accounts were assigned) is waited for and followed by a
  /// fresh one, so the run read what the test set up before.
  Future<void> sync() async {
    if (await _run() == SyncRunStatus.running) await _run();
  }

  /// Asks for a run, waits for it to finish and expects it to succeed;
  /// returns the status the run had when asked.
  Future<SyncRunStatus> _run() async {
    var run = await _transport.call(
      (api) => api.connections.createSyncRun(
        id: _connection,
        idempotencyKey: UuidV7().next(),
      ),
    );
    final asked = run.status;
    final deadline = DateTime.now().add(const Duration(seconds: 120));
    while (run.status == SyncRunStatus.queued ||
        run.status == SyncRunStatus.running) {
      if (DateTime.now().isAfter(deadline)) {
        fail('the wallet sync run is still ${run.status.toJson()}');
      }
      await Future<void>.delayed(const Duration(milliseconds: 500));
      final id = run.id;
      run = await _transport.call((api) => api.connections.getSyncRun(id: id));
    }
    expect(run.status, SyncRunStatus.succeeded, reason: run.errorCode);
    return asked;
  }

  /// The discovered assets of [state], or the visible ones without it.
  Future<List<DiscoveredAsset>> assets([
    ListDiscoveredAssetsState? state,
  ]) async => (await _transport.call(
    (api) => api.connections.listDiscoveredAssets(id: account, state: state),
  )).items;

  /// The visible list and the list of each state, by state name.
  Future<Map<String, List<DiscoveredAsset>>> lists() async => {
    'visible': await assets(),
    for (final state in [
      ListDiscoveredAssetsState.discovered,
      ListDiscoveredAssetsState.ignored,
      ListDiscoveredAssetsState.confirmed,
    ])
      state.toJson(): await assets(state),
  };

  /// Sets the state of the asset [id].
  Future<DiscoveredAsset> set(String id, DiscoveredAssetUpdateState state) =>
      _transport.call(
        (api) => api.connections.updateDiscoveredAsset(
          id: account,
          assetId: id,
          idempotencyKey: UuidV7().next(),
          body: DiscoveredAssetUpdate(state: state),
        ),
      );
}
