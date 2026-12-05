import Cocoa
import FlutterMacOS

@main
class AppDelegate: FlutterAppDelegate {
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}

/// Small native surface for OS integrations that Flutter plugins do not cover.
/// Currently: revealing a saved file in Finder.
///
/// Lives in this file on purpose: the Xcode project lists Runner sources
/// explicitly, so a new .swift file would only compile after editing
/// project.pbxproj.
public class NativeActionsPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "invoice_manager/native",
      binaryMessenger: registrar.messenger
    )
    registrar.addMethodCallDelegate(NativeActionsPlugin(), channel: channel)
  }

  public func handle(
    _ call: FlutterMethodCall,
    result: @escaping FlutterResult
  ) {
    switch call.method {
    case "revealInFinder":
      guard
        let arguments = call.arguments as? [String: Any],
        let path = arguments["path"] as? String
      else {
        result(
          FlutterError(
            code: "invalid_arguments",
            message: "path is required",
            details: nil
          )
        )
        return
      }
      NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: path)])
      result(nil)
    case "saveFile":
      guard
        let arguments = call.arguments as? [String: Any],
        let name = arguments["name"] as? String,
        let bytes = arguments["bytes"] as? FlutterStandardTypedData
      else {
        result(
          FlutterError(
            code: "invalid_arguments",
            message: "name and bytes are required",
            details: nil
          )
        )
        return
      }
      let panel = NSSavePanel()
      panel.nameFieldStringValue = name
      panel.canCreateDirectories = true
      panel.begin { response in
        guard
          response.rawValue == NSApplication.ModalResponse.OK.rawValue,
          let url = panel.url
        else {
          result(nil) // User cancelled.
          return
        }
        do {
          try Data(bytes.data).write(to: url, options: .atomic)
          result(url.absoluteString)
        } catch {
          result(
            FlutterError(
              code: "write_failed",
              message: "\(error)",
              details: nil
            )
          )
        }
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
