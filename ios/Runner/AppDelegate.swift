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
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "AppFlutterDeviceInfo") {
      let channel = FlutterMethodChannel(
        name: "app_flutter/device_info",
        binaryMessenger: registrar.messenger()
      )
      channel.setMethodCallHandler { call, result in
        switch call.method {
        case "getAppVersion":
          let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String
          result(version)
        case "getDeviceInfo":
          let device = UIDevice.current
          #if targetEnvironment(simulator)
          let isSimulator = true
          let simulatorName = ProcessInfo.processInfo.environment["SIMULATOR_DEVICE_NAME"]
          let deviceName: String? = (simulatorName?.isEmpty == false) ? simulatorName : device.name
          #else
          let isSimulator = false
          let deviceName: String? = device.name
          #endif
          var systemInfo = utsname()
          uname(&systemInfo)
          let model = withUnsafePointer(to: &systemInfo.machine) {
            $0.withMemoryRebound(to: CChar.self, capacity: 1) {
              String(validatingUTF8: $0)
            }
          }
          result([
            "platform": device.systemName,
            "osVersion": device.systemVersion,
            "deviceName": deviceName as Any,
            "model": model as Any,
            "isSimulator": isSimulator,
          ])
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }
  }
}
