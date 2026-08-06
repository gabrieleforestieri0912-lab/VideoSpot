import UIKit
import Flutter

@UIApplicationMain
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)

    // audio_service runs on the main isolate, so once Dart calls
    // AudioService.init we are good. The UIBackgroundModes = audio entry
    // in Info.plist is what keeps playback alive when the app is suspended.
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}
