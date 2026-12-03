import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    super.awakeFromNib()
    let flutterViewController = FlutterViewController()
    installWindowMaterial(around: flutterViewController)
    title = Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "c001apk"

    let autosaveName = "c001apk.main"
    let restored = setFrameUsingName(autosaveName)
    if let display = (restored ? screen : NSScreen.main) ?? NSScreen.main {
      minSize = MacWindowPlacement.minimumSize(in: display.visibleFrame)
      setFrame(
        MacWindowPlacement.frame(in: display.visibleFrame, restoring: restored ? frame : nil),
        display: false)
    }
    setFrameAutosaveName(autosaveName)

    RegisterGeneratedPlugins(registry: flutterViewController)
    let registrar = flutterViewController.registrar(forPlugin: "C001apkMacGlass")
    registrar.register(MacGlassBarFactory(messenger: registrar.messenger), withId: MacGlassBarFactory.viewType)
  }

  private func installWindowMaterial(around flutter: FlutterViewController) {
    styleMask.insert(.fullSizeContentView)
    titleVisibility = .hidden
    titlebarAppearsTransparent = true
    titlebarSeparatorStyle = .none
    isOpaque = false
    backgroundColor = .clear
    flutter.backgroundColor = .clear

    let material = NSVisualEffectView()
    material.material = .titlebar
    material.blendingMode = .behindWindow
    material.state = .followsWindowActiveState

    let host = NSViewController()
    host.view = material
    host.addChild(flutter)
    let content = flutter.view
    content.translatesAutoresizingMaskIntoConstraints = false
    material.addSubview(content)
    contentViewController = host

    // AppKit updates this guide when the title bar changes in fullscreen.
    let top = (contentLayoutGuide as? NSLayoutGuide)?.topAnchor ?? material.topAnchor
    NSLayoutConstraint.activate([
      content.topAnchor.constraint(equalTo: top),
      content.leadingAnchor.constraint(equalTo: material.leadingAnchor),
      content.trailingAnchor.constraint(equalTo: material.trailingAnchor),
      content.bottomAnchor.constraint(equalTo: material.bottomAnchor),
    ])
  }
}
