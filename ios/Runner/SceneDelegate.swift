import Flutter
import UIKit

/// Delegate for the app's one window scene. iOS 27 refuses to launch an app
/// built with its SDK unless it adopts the UIScene life cycle, so Info.plist's
/// UIApplicationSceneManifest names this class.
///
/// The scene's storyboard still creates the FlutterViewController, which takes
/// over the engine AppDelegate registered plugins on. FlutterSceneDelegate
/// forwards URL opens and quick actions to plugins; this covers the rest of
/// what moved from the app delegate to the scene.
class SceneDelegate: FlutterSceneDelegate {
  /// The URL the app was cold-launched with (a home-screen widget tap). Under
  /// scenes iOS no longer puts it in launchOptions, which is where home_widget
  /// looks for it, so Dart reads it from here over `com.zikrmobile.app/launch_url`.
  private(set) static var launchURL: URL?

  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    super.scene(scene, willConnectTo: session, options: connectionOptions)
    // UIKit now hands the window to the scene, but FlutterAppDelegate still
    // finds the root FlutterViewController through its own `window`.
    (UIApplication.shared.delegate as? FlutterAppDelegate)?.window = window
    Self.launchURL = connectionOptions.urlContexts.first?.url
  }
}
