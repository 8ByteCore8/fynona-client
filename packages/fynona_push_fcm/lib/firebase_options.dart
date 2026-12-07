// The public build has no Firebase project: this stub throws, so the app
// keeps NoopPushRegistrar. `flutterfire configure` overwrites this file in
// the owner's checkout only (README, "Real push (M7b)"); never commit the
// generated file.
import 'package:firebase_core/firebase_core.dart';

/// The Firebase options of this build; none in the public client.
abstract final class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform =>
      throw UnsupportedError('Firebase is not configured for this build.');
}
