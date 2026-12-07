import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;

import '../auth/auth.dart';

/// Whether this installation may show pushes.
enum PushPermission {
  /// The user allowed notifications.
  granted,

  /// Not allowed (yet); asking again may help.
  denied,

  /// This build has no push channel (desktop, web without keys, tests).
  unavailable,
}

/// The platform's push channel (M7): permission, the current token and its
/// refreshes. Pushes carry only ids; the app reads the rest by REST.
abstract interface class PushRegistrar {
  /// The permission as it is now, without asking.
  Future<PushPermission> permission();

  /// Asks the user for permission where the platform allows asking.
  Future<PushPermission> requestPermission();

  /// The current push token, or null without permission or channel.
  Future<String?> token();

  /// Every new token of this installation (null when it was revoked).
  Stream<String?> get tokenRefreshes;
}

/// The registrar of builds without a push channel: desktop, web without
/// keys, tests and CI. It never has a token.
final class NoopPushRegistrar implements PushRegistrar {
  const NoopPushRegistrar();

  @override
  Future<PushPermission> permission() async => PushPermission.unavailable;

  @override
  Future<PushPermission> requestPermission() async =>
      PushPermission.unavailable;

  @override
  Future<String?> token() async => null;

  @override
  Stream<String?> get tokenRefreshes => const Stream.empty();
}

/// The push channel of this build; null means none, as
/// [NoopPushRegistrar].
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
