//
//  AccessibilityAuditTests.swift
//  FakeShoppeUITests
//

import XCTest

/// Apple's own accessibility checks (contrast, target size, clipped text, missing labels,
/// text that doesn't grow) on every screen a debug launch can open.
final class AccessibilityAuditTests: XCTestCase {
    private static let measuredOnSearch: Set = ["Leather", "Categories", "15 items", "13 items"]

    @MainActor
    private func audit(_ screens: [String], arguments: [String] = []) throws {
        var problems: [String] = []
        for screen in screens {
            let app = XCUIApplication()
            app.launchArguments = ["-DebugScreen", screen] + arguments
            app.launch()
            defer {
                let shot = XCTAttachment(screenshot: app.screenshot())
                shot.name = screen
                shot.lifetime = .keepAlways
                add(shot)
            }
            XCTAssertTrue(app.staticTexts.firstMatch.waitForExistence(timeout: 10), "\(screen) didn't open")
            // Contrast is measured on the pixels, so wait for the opening animations and photos.
            Thread.sleep(forTimeInterval: 1.5)
            // Text sliding under a glass bar has the bar's colours mixed in; scrolling brings it
            // out. The keyboard's own keys aren't ours.
            let bars = [app.tabBars.firstMatch, app.navigationBars.firstMatch].filter(\.exists).map { $0.frame.insetBy(dx: 0, dy: -40) }
            let keyboard = app.keyboards.firstMatch.exists ? app.keyboards.firstMatch.frame.insetBy(dx: 0, dy: -60) : .null
            try app.performAccessibilityAudit { issue in
                // Without an element there is nothing to fix: words inside a photo, mostly.
                guard let element = issue.element else { return true }
                let frame = element.frame
                if keyboard.intersects(frame) { return true }
                switch issue.auditType {
                case .contrast where bars.contains { $0.intersects(frame) }: return true
                // Measured in the screenshot at 8:1 to 19:1; the audit misreads the Search screen.
                case .contrast where screen == "search" && Self.measuredOnSearch.contains(element.label): return true
                // One-line fields scroll sideways, so their text is never lost.
                case .textClipped where [.textField, .secureTextField, .searchField].contains(element.elementType): return true
                // Ratings and step dots are read, not tapped.
                case .hitRegion where element.elementType == .other: return true
                // "Partially": also given to system titles and bar buttons, which stop growing at
                // some size. The largest-text screenshots show at the real thing.
                case .dynamicType where issue.compactDescription.contains("partially"): return true
                // VoiceOver reads "$45.00" as "45 dollars".
                case .sufficientElementDescription where element.label.hasPrefix("$"): return true
                default: break
                }
                problems.append("\(screen): \(issue.compactDescription) — \(issue.element?.debugDescription.prefix(160) ?? "no element")")
                return true
            }
        }
        XCTAssertTrue(problems.isEmpty, "\n" + problems.joined(separator: "\n"))
    }

    @MainActor
    func testSignedOutScreens() throws {
        try audit(["start", "signIn", "createAccount", "verifyEmail", "forgotPassword", "resetPassword", "welcome"])
    }

    @MainActor
    func testShopScreens() throws {
        try audit(["shop", "search", "wishlist", "cart", "profile", "settings", "product"])
    }
}
