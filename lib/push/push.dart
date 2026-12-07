import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;

import '../auth/auth.dart';

// The push channel interface lives in fynona_core, shared with the Firebase
// package (packages/fynona_push_fcm).
export 'package:fynona_api/fynona_api.dart'
    show NoopPushRegistrar, PushMessage, PushPermission, PushRegistrar;

/// The push channel of this build; null means none, as
/// [NoopPushRegistrar]. `main` overrides it with the Firebase channel when
/// the build turns push on (push/channel.dart).
final pushRegistrarProvider = Provider<PushRegistrar?>(
  (ref) => const NoopPushRegistrar(),
);

/// The push permission of this installation as it is now.
final pushPermissionProvider = FutureProvider.autoDispose<PushPermission>(
  (ref) async =>
      await ref.watch(pushRegistrarProvider)?.permission() ??
      PushPermission.unavailable,
);

/// The id of this app installation (`install_id`, a UUIDv7): made once and
/// kept, so the server sees one device however often the app registers.
abstract interface class InstallIdStore {
  /// The stored id; a new one is made and stored on the first call.
  Future<String> read();
}

/// The install id in the platform's secret store, next to the refresh token
/// (SEC-5).
final class SecureInstallIdStore implements InstallIdStore {
  SecureInstallIdStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'fynona.install_id';

  final FlutterSecureStorage _storage;
  Future<String>? _id;

  @override
  Future<String> read() => _id ??= _readOrCreate().catchError((Object error) {
    _id = null;
    throw error;
  });

  Future<String> _readOrCreate() async {
    final stored = await _storage.read(key: _key);
    if (stored != null && stored.isNotEmpty) return stored;
    final id = UuidV7().next();
    await _storage.write(key: _key, value: id);
    return id;
  }
}

/// An install id for this run only: web keeps nothing between runs.
final class MemoryInstallIdStore implements InstallIdStore {
  MemoryInstallIdStore([String? id]) : _id = id;

  String? _id;

  @override
  Future<String> read() async => _id ??= UuidV7().next();
}

/// Where the install id lives; in memory on web, as the refresh token.
final installIdStoreProvider = Provider<InstallIdStore>(
  (ref) => ref.watch(tokenModeProvider) == TokenMode.cookie
      ? MemoryInstallIdStore()
      : SecureInstallIdStore(),
);
