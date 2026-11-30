import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;

import '../api/api.dart';
import '../auth/auth.dart';

/// Where the profile chosen in the switcher lives between runs (CLI-11).
abstract interface class ProfileChoiceStore {
  /// The stored profile id; null for «all profiles» or nothing stored.
  Future<String?> read();

  /// Stores [id]; null forgets the choice («all profiles»).
  Future<void> write(String? id);
}

/// The choice kept in memory only: tests and a store that cannot be used.
final class MemoryProfileChoiceStore implements ProfileChoiceStore {
  MemoryProfileChoiceStore([this._id]);

  String? _id;

  @override
  Future<String?> read() async => _id;

  @override
  Future<void> write(String? id) async => _id = id;
}

/// The choice in the platform's secure storage, next to the refresh token;
/// it is an id, not a secret, but this store exists on every platform.
final class SecureProfileChoiceStore implements ProfileChoiceStore {
  SecureProfileChoiceStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'fynona.selected_profile';

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String? id) => id == null
      ? _storage.delete(key: _key)
      : _storage.write(key: _key, value: id);
}

final profileChoiceStoreProvider = Provider<ProfileChoiceStore>(
  (ref) => SecureProfileChoiceStore(),
);

/// The selected profile id; null is «all profiles». Shared by Огляд,
/// Операції and Аналітика and remembered across restarts (CLI-11). A store
/// that fails only loses the memory, never the choice of this run.
class SelectedProfileNotifier extends Notifier<String?> {
  /// Whether the user chose during this run, so a late read of the store
  /// does not overwrite that choice.
  bool _chosen = false;

  @override
  String? build() {
    final store = ref.watch(profileChoiceStoreProvider);
    unawaited(
      store.read().then((id) {
        if (!_chosen && ref.mounted) state = id;
      }, onError: (Object _) {}),
    );
    return null;
  }

  void select(String? id) {
    _chosen = true;
    state = id;
    unawaited(
      ref.read(profileChoiceStoreProvider).write(id).catchError((Object _) {}),
    );
  }
}

final selectedProfileProvider =
    NotifierProvider<SelectedProfileNotifier, String?>(
      SelectedProfileNotifier.new,
    );

/// The signed-in user's profiles, archived ones included, oldest first
/// (DOM-1); empty while signed out.
final financeProfilesProvider = FutureProvider<List<FinanceProfile>>((
  ref,
) async {
  if (ref.watch(authStateProvider) != AuthState.signedIn) return const [];
  final transport = ref.watch(apiTransportProvider);
  final list = await transport.call((api) => api.profiles.listProfiles());
  return list.items;
});

/// One profile with its version for `If-Match` (API-23).
final financeProfileProvider = FutureProvider.autoDispose
    .family<Versioned<FinanceProfile>, String>(
      (ref, id) => ref.watch(apiTransportProvider).getFinanceProfile(id),
    );

/// The regime history of a `fop` or `tov` profile, oldest first (DOM-3).
final regimesProvider = FutureProvider.autoDispose.family<List<Regime>, String>(
  (ref, profileId) async {
    final transport = ref.watch(apiTransportProvider);
    final list = await transport.call(
      (api) => api.profiles.listRegimes(id: profileId),
    );
    return list.items;
  },
);

/// The money accounts of a profile, oldest first (DOM-20).
final accountsProvider = FutureProvider.autoDispose
    .family<List<Account>, String>((ref, profileId) async {
      final transport = ref.watch(apiTransportProvider);
      final list = await transport.call(
        (api) => api.accounts.listAccounts(profileId: profileId),
      );
      return list.items;
    });

/// The balance of an account per commodity, as the server computed and
/// formatted it (DOM-12, CLI-1).
final balancesProvider = FutureProvider.autoDispose.family<List<Money>, String>(
  (ref, accountId) async {
    final transport = ref.watch(apiTransportProvider);
    final list = await transport.call(
      (api) => api.accounts.getAccountBalances(id: accountId),
    );
    return list.items;
  },
);

/// The currencies a manual account's set can hold: those the server knows
/// (AccountCreate.commodities).
const manualCurrencies = ['UAH', 'USD', 'EUR'];

/// A commodity [set] with its [primary] currency first, the rest in
/// [manualCurrencies] order, then any other code the set holds.
List<String> orderedCommodities(String primary, Iterable<String> set) => [
  primary,
  for (final c in manualCurrencies)
    if (c != primary && set.contains(c)) c,
  for (final c in set)
    if (c != primary && !manualCurrencies.contains(c)) c,
];

/// The regimes a profile of [template] can have (DOM-3); none for the
/// templates without a tax regime.
List<RegimeCode> regimesOf(ProfileTemplate template) => switch (template) {
  ProfileTemplate.fop => const [
    RegimeCode.fopG1,
    RegimeCode.fopG2,
    RegimeCode.fopG3,
    RegimeCode.fopG4,
    RegimeCode.fopGeneral,
  ],
  ProfileTemplate.tov => const [RegimeCode.tovG3, RegimeCode.tovGeneral],
  _ => const [],
};

/// The account kinds a profile of [template] can hold: storage kinds only
/// in `investment` profiles (DOM-4).
List<AccountKind> accountKindsOf(ProfileTemplate template) => [
  AccountKind.bank,
  AccountKind.card,
  AccountKind.cash,
  if (template == ProfileTemplate.investment) ...[
    AccountKind.brokerCash,
    AccountKind.wallet,
  ],
];
