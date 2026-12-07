# fynona_push_fcm

The Firebase Cloud Messaging push channel of the Fynona client (M7) and the only
Firebase code in it. `FirebasePushRegistrar` implements `PushRegistrar` of
`fynona_core` over a `MessagingBackend` (Firebase Messaging in the app, a fake in
tests): no token before the user allows notifications, pushes read from `data` only,
the cold-start push first. `startFirebasePushRegistrar` starts Firebase with
`lib/firebase_options.dart` and returns `NoopPushRegistrar` on any failure.

`lib/firebase_options.dart` is a stub that throws: the public build has no Firebase
project. The owner's checkout replaces it with `flutterfire configure` (client README,
"Push notifications (M7)"); the generated file is never committed.

Platforms: `firebase_messaging` has Android, iOS, macOS and web implementations and
`firebase_core` also Windows; Linux links neither. The app uses the channel on Android,
iOS and the web only.

```sh
flutter analyze
flutter test
```
