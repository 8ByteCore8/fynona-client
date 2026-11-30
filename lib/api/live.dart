import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fynona_api/fynona_api.dart' hide Locale, Theme;

import '../auth/auth.dart';
import 'api.dart';

/// Makes the live event stream of the signed-in user (API-40…API-42);
/// tests replace it with a fake socket.
final eventStreamFactoryProvider = Provider<EventStream Function()>((ref) {
  final transport = ref.watch(apiTransportProvider);
  return transport.eventStream;
});

/// The live event stream while someone is signed in, null otherwise. It
/// starts paused; the shell resumes it while the app is in the foreground
/// (CLI-6).
final liveEventsProvider = Provider<EventStream?>((ref) {
  final signedIn = ref.watch(
    authStateProvider.select((state) => state == AuthState.signedIn),
  );
  if (!signedIn) return null;
  final stream = ref.watch(eventStreamFactoryProvider)();
  ref.onDispose(stream.close);
  return stream;
});

/// Whether the live socket is open; while it is not, screens poll.
final liveConnectedProvider = StreamProvider<bool>((ref) async* {
  final stream = ref.watch(liveEventsProvider);
  if (stream == null) {
    yield false;
    return;
  }
  yield stream.connected;
  yield* stream.connectedChanges;
});
