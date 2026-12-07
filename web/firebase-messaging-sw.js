// Firebase Cloud Messaging service worker of the web client (M7). Only the
// owner's push build uses it: the Firebase SDK registers it on the first
// token request (--dart-define=FYNONA_PUSH=fcm). Pushes in the background
// show the server's generic title and body; the app reads the rest by REST.
//
// The Firebase web config comes from firebase-config.js next to this file,
// which the owner writes and never commits (README, "Real push (M7b)"):
//   self.fynonaFirebaseConfig = { apiKey: "...", projectId: "...", ... };
// The SDK version follows firebase_core_web (supportedFirebaseJsSdkVersion).
importScripts("https://www.gstatic.com/firebasejs/13.3.0/firebase-app-compat.js");
importScripts("https://www.gstatic.com/firebasejs/13.3.0/firebase-messaging-compat.js");
importScripts("firebase-config.js");

firebase.initializeApp(self.fynonaFirebaseConfig);
firebase.messaging();
