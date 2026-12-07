/// Fynona push channel over Firebase Cloud Messaging (M7): the only
/// library of the client that imports Firebase. The app uses it when built
/// with `--dart-define=FYNONA_PUSH=fcm`.
library;

export 'src/firebase.dart' show startFirebasePushRegistrar;
export 'src/registrar.dart';
