import Flutter
import UIKit
import FirebaseCore

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // Mirror the affected app: initialize Firebase before the engine starts.
    // Explicit options avoid needing a bundled GoogleService-Info.plist.
    let options = FirebaseOptions(
      googleAppID: "1:123456789012:ios:abcdef1234567890abcdef",
      gcmSenderID: "123456789012"
    )
    options.apiKey = "AIzaSyDUMMYdummyDUMMYdummyDUMMYdummy123" // 39 chars, format-valid
    options.projectID = "objc-ffi-repro"
    options.bundleID = "com.attainate.objcFfiRepro"
    FirebaseApp.configure(options: options)

    UNUserNotificationCenter.current().delegate = self

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
