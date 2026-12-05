import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  /// Background shown until Flutter renders its first frame (the engine paints
  /// FlutterView black until then). Matches the app's scaffold background:
  /// ColorScheme.fromSeed(Colors.green.shade300).surface per brightness.
  private static let startupBackground = NSColor(name: nil) { appearance in
    let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
    return isDark
      ? NSColor(srgbRed: 16 / 255.0, green: 21 / 255.0, blue: 16 / 255.0, alpha: 1) // #101510
      : NSColor(srgbRed: 247 / 255.0, green: 251 / 255.0, blue: 242 / 255.0, alpha: 1) // #F7FBF2
  }

  /// Custom green title bar (pure AppKit, no extra dependencies).
  private static let titleBarColor = NSColor(
    srgbRed: 74 / 255.0, green: 124 / 255.0, blue: 89 / 255.0, alpha: 1 // #4A7C59
  )

  /// White title label: the system title text color cannot be customized, so
  /// the system title is hidden and we draw our own after the traffic lights.
  private static let appTitle =
    (Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String) ?? "Invoice Manager"

  override func awakeFromNib() {
    // Persist the user's window size/position across launches: AppKit saves
    // the frame on resize/move and restores it as soon as the name is set.
    // Must run before the frame is read below, so the restored frame wins.
    setFrameAutosaveName("InvoiceManagerMainWindow")

    let flutterViewController = FlutterViewController()
    flutterViewController.backgroundColor = Self.startupBackground
    titlebarAppearsTransparent = true
    backgroundColor = Self.titleBarColor
    titleVisibility = .hidden

    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)
    NativeActionsPlugin.register(
      with: flutterViewController.registrar(forPlugin: "NativeActionsPlugin")
    )

    super.awakeFromNib()

    addCustomTitle()
  }

  /// White title after the traffic lights. Uses the official titlebar
  /// accessory API: plain subviews of the theme frame get purged when AppKit
  /// rebuilds the title bar after awakeFromNib.
  private func addCustomTitle() {
    let container = NSView(frame: NSRect(x: 0, y: 0, width: 180, height: 28))
    let label = NSTextField(labelWithString: Self.appTitle)
    label.textColor = .white
    label.font = NSFont.systemFont(ofSize: 13, weight: .semibold)
    label.translatesAutoresizingMaskIntoConstraints = false
    container.addSubview(label)
    NSLayoutConstraint.activate([
      label.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 4),
      label.trailingAnchor.constraint(
        lessThanOrEqualTo: container.trailingAnchor, constant: -4),
      label.centerYAnchor.constraint(equalTo: container.centerYAnchor),
    ])

    let accessory = NSTitlebarAccessoryViewController()
    accessory.view = container
    accessory.layoutAttribute = .left
    addTitlebarAccessoryViewController(accessory)
  }
}
