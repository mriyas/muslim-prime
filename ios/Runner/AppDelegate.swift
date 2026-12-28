import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "PrimeStickers") else { return }
    let channel = FlutterMethodChannel(name: "prime/stickers", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      guard call.method == "add" else { return result(FlutterMethodNotImplemented) }
      guard let bytes = call.arguments as? FlutterStandardTypedData,
            let url = URL(string: "whatsapp://stickerPack"),
            UIApplication.shared.canOpenURL(url) else {
        return result(FlutterError(code: "missing", message: nil, details: nil))
      }
      UIPasteboard.general.setItems(
        [["net.whatsapp.third-party.sticker-pack": bytes.data]],
        options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(60)])
      UIApplication.shared.open(url, options: [:]) { opened in
        // WhatsApp confirms the import in its own UI.
        if opened { result(nil) }
        else { result(FlutterError(code: "missing", message: nil, details: nil)) }
      }
    }
  }
}
