import Flutter
import UIKit
#if canImport(firebase_messaging)
import firebase_messaging
#endif

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    #if canImport(firebase_messaging)
    // With UIScene, plugins register after launch; a tapped push needs the
    // notification delegate before this method returns (firebase_messaging
    // README, "iOS apps using UIScene").
    FLTFirebaseMessagingPlugin.configureNotificationCenterDelegate()
    #endif
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
