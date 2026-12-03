import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    super.awakeFromNib()
    let flutterViewController = FlutterViewController()
    contentViewController = flutterViewController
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
}
