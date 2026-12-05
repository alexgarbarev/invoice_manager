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
    case "composeEmail":
      guard
        let arguments = call.arguments as? [String: Any],
        let path = arguments["path"] as? String,
        let subject = arguments["subject"] as? String,
        let body = arguments["body"] as? String
      else {
        result(
          FlutterError(
            code: "invalid_arguments",
            message: "path, subject and body are required",
            details: nil
          )
        )
        return
      }
      let fromAddress = arguments["from"] as? String ?? ""
      let toRecipients = arguments["to"] as? [[String: Any]] ?? []
      let ccRecipients = arguments["cc"] as? [[String: Any]] ?? []
      // Apple events are a blocking IPC round trip: keep them off the main
      // thread so the UI never freezes, and hop back to report the outcome.
      let startedAt = ProcessInfo.processInfo.systemUptime
      // Unbuffered: stdout to a redirected file is block-buffered, and the
      // app stays alive for a long time.
      func stamp(_ stage: String) {
        let line = String(
          format: "composeEmail t=%.2f %@\n",
          ProcessInfo.processInfo.systemUptime - startedAt,
          stage
        )
        FileHandle.standardOutput.write(line.data(using: .utf8)!)
      }
      stamp("entry")
      DispatchQueue.global(qos: .userInitiated).async {
        stamp("bg-queue-start")
        let scriptError = self.composeWithMailApp(
          path: path,
          subject: subject,
          body: body,
          from: fromAddress,
          to: toRecipients,
          cc: ccRecipients
        )
        stamp(scriptError == nil ? "script-ok" : "script-error")
        DispatchQueue.main.async {
          stamp("result-dispatch")
          if scriptError == nil {
            result(nil)
          } else if self.composeWithMailto(
            path: path,
            subject: subject,
            body: body,
            to: toRecipients,
            cc: ccRecipients
          ) {
            result("mailto_fallback::\(scriptError!)")
          } else {
            result(
              FlutterError(
                code: "compose_failed",
                message: "No mail composer could be opened",
                details: nil
              )
            )
          }
        }
      }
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

  /// A sandboxed app cannot let AppleScript auto-launch the target app
  /// (`tell application "Mail"` fails with "Application isn't running" when
  /// Mail is not in memory), so start Mail through LaunchServices first and
  /// wait for it to come up. Runs on a background queue.
  /// Unbuffered stdout line (redirected stdout is block-buffered).
  private func nativeLog(_ message: String) {
    FileHandle.standardOutput.write("\(message)\n".data(using: .utf8)!)
  }

  private func ensureMailRunning() {
    // Mail's real bundle id is lowercase; a wrong case makes the running
    // check always fail and the wait loop spin for its full timeout.
    let bundleId = "com.apple.mail"
    guard NSRunningApplication.runningApplications(withBundleIdentifier: bundleId).isEmpty else {
      nativeLog("composeEmail: mail already running, skip launch")
      return
    }
    nativeLog("composeEmail: mail not running, launching")
    guard let mailURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleId) else {
      return
    }
    NSWorkspace.shared.openApplication(
      at: mailURL,
      configuration: NSWorkspace.OpenConfiguration(),
      completionHandler: nil
    )
    for _ in 0..<100 {
      if !NSRunningApplication.runningApplications(withBundleIdentifier: bundleId).isEmpty {
        return
      }
      usleep(100_000)
    }
  }

  /// AppleScript into Mail.app: opens a draft with subject, body and the
  /// PDF attached. Needs the `com.apple.security.automation.apple-events`
  /// entitlement plus a one-time TCC consent for controlling Mail.
  /// Returns nil on success, or the AppleScript error message.
  private func composeWithMailApp(
    path: String,
    subject: String,
    body: String,
    from: String,
    to: [[String: Any]],
    cc: [[String: Any]]
  ) -> String? {
    ensureMailRunning()
    // No `activate`: bringing Mail forward also raises its viewer window;
    // the compose window arrives on its own.
    // `sender` picks the identity when Mail has several accounts.
    let senderProperty =
      from.isEmpty ? "" : "sender:\(appleQuoted(from)), "
    let recipients =
      recipientLines(kind: "to", recipients: to)
      + recipientLines(kind: "cc", recipients: cc)
    let source = """
    tell application "Mail"
      set newMessage to make new outgoing message with properties {\(senderProperty)subject:\(appleQuoted(subject)), content:\(appleQuoted(body)), visible:true}
      tell newMessage
    \(recipients)      make new attachment with properties {file name:(POSIX file \(appleQuoted(path)))}
      end tell
    end tell
    """
    var error: NSDictionary?
    NSAppleScript(source: source)?.executeAndReturnError(&error)
    if let error {
      nativeLog("composeEmail applescript error: \(error)")
      return (error[NSAppleScript.errorMessage] as? String) ?? "\(error)"
    }
    return nil
  }

  /// Fallback when Mail.app cannot be scripted: open a mailto: draft with
  /// subject and body. mailto: cannot carry attachments, so the caller tells
  /// the user where the PDF is to attach it manually.
  /// One `make new <kind> recipient` line per parsed recipient, so several
  /// addresses become separate recipient chips instead of one glued string.
  private func recipientLines(
    kind: String,
    recipients: [[String: Any]]
  ) -> String {
    var lines = ""
    for recipient in recipients {
      let address = recipient["address"] as? String ?? ""
      let name = recipient["name"] as? String ?? ""
      if address.isEmpty {
        continue
      }
      let properties = name.isEmpty
        ? "{address:\(appleQuoted(address))}"
        : "{name:\(appleQuoted(name)), address:\(appleQuoted(address))}"
      lines +=
        "      make new \(kind) recipient at end of \(kind) recipients with properties \(properties)\n"
    }
    return lines
  }

  private func composeWithMailto(
    path: String,
    subject: String,
    body: String,
    to: [[String: Any]],
    cc: [[String: Any]]
  ) -> Bool {
    // mailto: takes a plain comma-separated address list (no display names).
    func addresses(_ recipients: [[String: Any]]) -> String {
      recipients
        .map { $0["address"] as? String ?? "" }
        .filter { !$0.isEmpty }
        .joined(separator: ",")
    }
    var components = URLComponents()
    components.scheme = "mailto"
    components.path = addresses(to)
    var queryItems = [
      URLQueryItem(name: "subject", value: subject),
      URLQueryItem(name: "body", value: body),
    ]
    let ccAddresses = addresses(cc)
    if !ccAddresses.isEmpty {
      queryItems.append(URLQueryItem(name: "cc", value: ccAddresses))
    }
    components.queryItems = queryItems
    guard let url = components.url else { return false }
    return NSWorkspace.shared.open(url)
  }

  private func appleQuoted(_ value: String) -> String {
    let escaped = value
      .replacingOccurrences(of: "\\", with: "\\\\")
      .replacingOccurrences(of: "\"", with: "\\\"")
    return "\"\(escaped)\""
  }
}
