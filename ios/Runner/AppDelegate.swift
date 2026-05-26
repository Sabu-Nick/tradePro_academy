// ios/Runner/AppDelegate.swift
// Full AppDelegate with Method Channel for screen recording detection & protection

import UIKit
import Flutter

@UIApplicationMain
@objc class AppDelegate: FlutterAppDelegate {

  private var secureTextField: UITextField?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {

    let controller = window?.rootViewController as! FlutterViewController
    let channel = FlutterMethodChannel(
      name: "com.tradepro.academy/screen_protection",
      binaryMessenger: controller.binaryMessenger
    )

    channel.setMethodCallHandler { [weak self] (call, result) in
      switch call.method {
      case "enableSecure":
        self?.enableSecureMode()
        result(nil)
      case "disableSecure":
        self?.disableSecureMode()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    // Observe screen recording status
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(screenCaptureDidChange),
      name: UIScreen.capturedDidChangeNotification,
      object: nil
    )

    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // ── Secure Mode: overlay a UITextField (DRM trick for iOS) ────────────────
  private func enableSecureMode() {
    guard secureTextField == nil else { return }
    let field = UITextField()
    field.isSecureTextEntry = true
    field.isUserInteractionEnabled = false
    field.frame = CGRect(x: 0, y: 0, width: 1, height: 1)
    window?.addSubview(field)
    window?.layer.superlayer?.addSublayer(field.layer)
    field.layer.sublayers?.last?.addSublayer(window!.layer)
    secureTextField = field
  }

  private func disableSecureMode() {
    secureTextField?.removeFromSuperview()
    secureTextField = nil
  }

  // ── If screen recording starts mid-session, blur the window ──────────────
  @objc private func screenCaptureDidChange() {
    if UIScreen.main.isCaptured {
      window?.isHidden = true
    } else {
      window?.isHidden = false
    }
  }
}
