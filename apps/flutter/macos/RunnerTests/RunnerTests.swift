import AppKit
import XCTest
@testable import c001apk

class RunnerTests: XCTestCase {
  func testFirstLaunchUsesTheProMaxWindowFrame() {
    let display = CGRect(x: 0, y: 0, width: 1440, height: 1080)
    XCTAssertEqual(
      MacWindowPlacement.frame(in: display),
      CGRect(x: 500, y: 62, width: 440, height: 956))
  }

  func testShortDisplayKeepsWidthAndShowsTheEntireWindow() {
    let display = CGRect(x: 20, y: 24, width: 1280, height: 740)
    XCTAssertEqual(
      MacWindowPlacement.frame(in: display),
      CGRect(x: 440, y: 24, width: 440, height: 740))
  }

  func testRestoresTheResizedWindowOnAnAvailableDisplay() {
    let display = CGRect(x: 0, y: 0, width: 1440, height: 1080)
    let saved = CGRect(x: 80, y: 90, width: 1100, height: 800)
    XCTAssertEqual(MacWindowPlacement.frame(in: display, restoring: saved), saved)
  }

  func testWindowFitsWhenTheOriginalDisplayIsUnavailable() {
    let display = CGRect(x: 0, y: 20, width: 1280, height: 740)
    let saved = CGRect(x: 1500, y: 70, width: 1450, height: 900)
    XCTAssertEqual(MacWindowPlacement.frame(in: display, restoring: saved), display)
  }

  func testWindowExtendsTheBackdropIntoTheTitlebarAndKeepsTrafficLights() throws {
    let window = try XCTUnwrap(NSApp.windows.compactMap { $0 as? MainFlutterWindow }.first)
    let backdrop = try XCTUnwrap(window.contentView as? NSVisualEffectView)
    let content = try XCTUnwrap(window.contentViewController?.children.first?.view)
    backdrop.layoutSubtreeIfNeeded()

    XCTAssertEqual(backdrop.blendingMode, .behindWindow)
    XCTAssertTrue(window.styleMask.contains(.fullSizeContentView))
    XCTAssertTrue(window.titlebarAppearsTransparent)
    XCTAssertEqual(window.titleVisibility, .hidden)
    XCTAssertEqual(content.frame.maxY, window.contentLayoutRect.maxY, accuracy: 1)
    for type: NSWindow.ButtonType in [.closeButton, .miniaturizeButton, .zoomButton] {
      XCTAssertNotNil(window.standardWindowButton(type))
    }
  }

  func testNativeButtonSendsItsCurrentAction() throws {
    let view = MacGlassBarView(inline: false)
    var chosen: Int?
    view.onAction = { chosen = $0 }
    view.update([
      ["label": "首页", "symbol": "house", "selected": false, "enabled": true],
      ["label": "关注", "symbol": "person.2", "selected": true, "enabled": true],
    ])

    let bar = try XCTUnwrap(view.contentView as? NSStackView)
    let follow = try XCTUnwrap(bar.arrangedSubviews[1] as? NSButton)
    XCTAssertEqual(follow.title, "关注")
    XCTAssertEqual(follow.contentTintColor, .controlAccentColor)
    follow.performClick(nil)
    XCTAssertEqual(chosen, 1)
  }

  func testInlineGlassSupportsTextTabsAndIconOnlyActions() throws {
    let view = MacGlassBarView(inline: true)
    var selectedIndex: Int?
    view.onAction = { selectedIndex = $0 }
    view.update([
      ["label": "动态", "selected": true, "enabled": true],
      ["label": "编辑主页分类", "symbol": "slider.horizontal.3", "iconOnly": true, "enabled": true],
    ])
    let stack = try XCTUnwrap(view.contentView as? NSStackView)
    let tab = try XCTUnwrap(stack.arrangedSubviews[0] as? NSButton)
    let edit = try XCTUnwrap(stack.arrangedSubviews[1] as? NSButton)
    XCTAssertEqual(tab.imagePosition, .noImage)
    XCTAssertFalse(tab.isBordered)
    XCTAssertEqual(tab.contentTintColor, .controlAccentColor)
    XCTAssertEqual(edit.imagePosition, .imageOnly)
    XCTAssertEqual(edit.toolTip, "编辑主页分类")
    edit.performClick(nil)
    XCTAssertEqual(selectedIndex, 1)
  }

}
