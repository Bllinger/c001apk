import AppKit
import FlutterMacOS

final class MacGlassBarFactory: NSObject, FlutterPlatformViewFactory {
  static let viewType = "app.awavenue.c001apk/macos_glass"

  private let channel: FlutterMethodChannel
  private let bars = NSMapTable<NSNumber, MacGlassBarView>.strongToWeakObjects()

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: Self.viewType, binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "update" else {
        result(FlutterMethodNotImplemented)
        return
      }
      if let args = call.arguments as? [String: Any],
         let id = args["view"] as? NSNumber,
         let actions = args["actions"] as? [[String: Any]] {
        self?.bars.object(forKey: id)?.update(actions)
      }
      result(nil)
    }
  }

  func createArgsCodec() -> (FlutterMessageCodec & NSObjectProtocol)? {
    FlutterStandardMessageCodec.sharedInstance()
  }

  func create(withViewIdentifier viewId: Int64, arguments args: Any?) -> NSView {
    let parameters = args as? [String: Any]
    let view = MacGlassBarView(inline: parameters?["inline"] as? Bool ?? false)
    view.update(parameters?["actions"] as? [[String: Any]] ?? [])
    view.onAction = { [weak self] index in
      self?.channel.invokeMethod("press", arguments: ["view": viewId, "index": index])
    }
    bars.setObject(view, forKey: NSNumber(value: viewId))
    return view
  }
}

final class MacGlassBarView: NSGlassEffectView {
  var onAction: ((Int) -> Void)?

  private let inline: Bool
  private let stack = NSStackView()
  private var buttons: [NSButton] = []

  init(inline: Bool) {
    self.inline = inline
    super.init(frame: .zero)
    stack.orientation = .horizontal
    stack.distribution = .fillEqually
    stack.spacing = 2
    stack.edgeInsets = NSEdgeInsets(top: 3, left: 7, bottom: 3, right: 7)
    stack.autoresizingMask = [.width, .height]
    contentView = stack
  }

  required init?(coder: NSCoder) {
    nil // These views are created by Flutter's factory rather than a nib.
  }

  override func layout() {
    super.layout()
    cornerRadius = bounds.height / 2
    stack.frame = bounds
  }

  func update(_ actions: [[String: Any]]) {
    while buttons.count > actions.count, let button = buttons.popLast() {
      stack.removeArrangedSubview(button)
      button.removeFromSuperview()
    }
    actions.enumerated().forEach { index, action in
      let button: NSButton
      if index == buttons.count {
        button = NSButton(title: "", target: self, action: #selector(activate(_:)))
        button.tag = index
        button.isBordered = false
        button.font = .systemFont(ofSize: inline ? 13 : 11, weight: .medium)
        buttons.append(button)
        stack.addArrangedSubview(button)
      } else {
        button = buttons[index]
      }

      let label = action["label"] as? String ?? ""
      let selected = action["selected"] as? Bool ?? false
      let symbol = action["symbol"] as? String
      let iconOnly = action["iconOnly"] as? Bool ?? false
      button.title = label
      button.toolTip = label
      button.isEnabled = action["enabled"] as? Bool ?? false
      button.contentTintColor = selected ? .controlAccentColor : .labelColor
      button.setAccessibilityLabel(label)
      button.setAccessibilitySelected(selected)
      button.image = symbol.flatMap {
        NSImage(systemSymbolName: $0, accessibilityDescription: nil)?
          .withSymbolConfiguration(.init(pointSize: inline ? 14 : 17, weight: .medium))
      }
      button.imagePosition = button.image == nil
        ? .noImage
        : (iconOnly ? .imageOnly : (inline ? .imageLeading : .imageAbove))
      if inline && symbol == nil {
        button.bezelStyle = .accessoryBarAction
        button.isBordered = selected
      }
    }
  }

  @objc private func activate(_ sender: NSButton) {
    onAction?(sender.tag)
  }
}
