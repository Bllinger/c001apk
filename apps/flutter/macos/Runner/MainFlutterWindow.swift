import Cocoa
import CFNetwork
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
    let proxyChannel = FlutterMethodChannel(
      name: "app.c001apk/macos_system_proxy",
      binaryMessenger: flutterViewController.engine.binaryMessenger)
    proxyChannel.setMethodCallHandler { call, result in
      guard call.method == "routes", let urls = call.arguments as? [String] else {
        result(FlutterMethodNotImplemented)
        return
      }
      result(Self.systemProxyRoutes(for: urls))
    }
    let registrar = flutterViewController.registrar(forPlugin: "C001apkMacGlass")
    registrar.register(MacGlassBarFactory(messenger: registrar.messenger), withId: MacGlassBarFactory.viewType)
  }

  private static func systemProxyRoutes(for urls: [String]) -> [String: String] {
    guard let settings = CFNetworkCopySystemProxySettings()?.takeRetainedValue() else {
      return [:]
    }
    var routes: [String: String] = [:]
    for address in urls {
      guard let url = URL(string: address), let host = url.host,
        let proxies = CFNetworkCopyProxiesForURL(url as CFURL, settings)
          .takeRetainedValue() as? [[String: Any]],
        let proxy = proxies.first,
        let type = proxy[kCFProxyTypeKey as String] as? String,
        type == (kCFProxyTypeHTTPS as String) || type == (kCFProxyTypeHTTP as String),
        let proxyHost = proxy[kCFProxyHostNameKey as String] as? String,
        !proxyHost.isEmpty,
        let port = proxy[kCFProxyPortNumberKey as String] as? Int,
        (1...65535).contains(port)
      else {
        continue
      }
      // CFNetwork resolves the system bypass list for each URL before returning a proxy.
      let endpoint = proxyHost.contains(":") && !proxyHost.hasPrefix("[")
        ? "[\(proxyHost)]" : proxyHost
      routes[host] = "\(endpoint):\(port)"
    }
    return routes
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
