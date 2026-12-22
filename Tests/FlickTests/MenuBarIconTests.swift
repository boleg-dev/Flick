import AppKit
import XCTest
@testable import Flick

final class MenuBarIconTests: XCTestCase {
    @MainActor
    func testMenuBarIconFollowsAccessibilityPermission() throws {
        let button = NSButton()
        MenuBarIcon.update(button, accessibilityGranted: false)
        let warning = try XCTUnwrap(button.image)
        XCTAssertTrue(warning.isTemplate)

        MenuBarIcon.update(button, accessibilityGranted: true)
        let logo = try XCTUnwrap(button.image)
        XCTAssertNotEqual(logo, warning)
        XCTAssertTrue(logo.isTemplate)
        XCTAssertEqual(logo.size, NSSize(width: 18, height: 18))
        XCTAssertEqual(logo.accessibilityDescription, "Flick")

        MenuBarIcon.update(button, accessibilityGranted: false)
        XCTAssertEqual(button.image, warning)
    }
}
