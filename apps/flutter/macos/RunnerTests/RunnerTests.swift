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

}
