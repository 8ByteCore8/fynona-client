import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;

import '../api/api.dart';
import '../auth/auth.dart';
import 'push.dart';

/// The platform of this installation as `/v1/devices` names it.
DevicePlatform devicePlatform() {
  if (kIsWeb) return DevicePlatform.web;
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => DevicePlatform.android,
    TargetPlatform.iOS => DevicePlatform.ios,
    _ => DevicePlatform.desktop,
  };
}

/// Keeps this installation registered with the server while signed in
/// (M7): `PUT /v1/devices/{install_id}` once at sign-in and once per token
/// change, never again for the same state; `DELETE` before sign-out.
/// Failures are left alone: a missing registration costs pushes only.
final class DeviceRegistry {
  DeviceRegistry({
    required this.transport,
    required this.installIds,
    required this.registrar,
    required this.platform,
    required this.name,
    required this.appVersion,
  });

  final ApiTransport transport;
  final InstallIdStore installIds;
  final PushRegistrar registrar;
  final DevicePlatform platform;
  final String name;
  final String appVersion;

  StreamSubscription<String?>? _refreshes;
  Future<void> _queue = Future.value();
  bool _registered = false;
  String? _sentToken;
  bool _stopped = false;

  /// Registers now and on every token refresh.
  void start() {
    _refreshes = registrar.tokenRefreshes.listen(_send);
    unawaited(sync());
  }

  /// Reads the current token and registers it if it changed, e.g. after
  /// the user allowed notifications.
  Future<void> sync() => _enqueue(() async {
    final token = await registrar.token();
    await _register(token);
  });

  /// Ends the registration on the server before sign-out, best effort;
  /// nothing is registered afterwards.
  Future<void> unregister() async {
    final registered = _enqueue(() async {
      if (!_registered) return;
      final id = await installIds.read();
      await transport.unregisterDevice(id);
      _registered = false;
    });
    _stop();
    await registered;
  }

  void _send(String? token) => unawaited(_enqueue(() => _register(token)));

  Future<void> _register(String? token) async {
    if (_stopped || (_registered && token == _sentToken)) return;
    _registered = true;
    _sentToken = token;
    final id = await installIds.read();
    await transport.registerDevice(
      id,
      DeviceRegistration(
        platform: platform,
        pushToken: token,
        appVersion: appVersion,
        name: name,
      ),
    );
  }

  Future<void> _enqueue(Future<void> Function() step) =>
      _queue = _queue.then((_) => step()).catchError((Object _) {});

  void _stop() {
    _stopped = true;
    unawaited(_refreshes?.cancel());
    _refreshes = null;
  }

  /// Stops without telling the server (the session ended there already).
  void dispose() => _stop();
}

/// The registry of the signed-in session; null while signed out. The app
/// keeps it alive, so this installation is registered right after sign-in.
final deviceRegistryProvider = Provider<DeviceRegistry?>((ref) {
  final signedIn = ref.watch(
    authStateProvider.select((state) => state == AuthState.signedIn),
  );
  if (!signedIn) return null;
  final registry = DeviceRegistry(
    transport: ref.watch(apiTransportProvider),
    installIds: ref.watch(installIdStoreProvider),
    registrar: ref.watch(pushRegistrarProvider) ?? const NoopPushRegistrar(),
    platform: devicePlatform(),
    name: 'Fynona ${clientPlatform()}',
    appVersion: clientVersion,
  )..start();
  ref.onDispose(registry.dispose);
  return registry;
});
