import DeviceCheck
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
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "RtbgDevice") else { return }
    // Apple DeviceCheck token: lets the server remember "free photos used" for this iPhone,
    // even after the app is deleted. Simulators have no token (they send "").
    let channel = FlutterMethodChannel(name: "rtbg/device", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      guard call.method == "deviceCheckToken" else { return result(FlutterMethodNotImplemented) }
      guard DCDevice.current.isSupported else { return result("") }
      DCDevice.current.generateToken { data, _ in
        DispatchQueue.main.async { result(data?.base64EncodedString() ?? "") }
      }
    }
  }
}
