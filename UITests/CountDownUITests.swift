import XCTest

// Screen tests, by identifier, on invented data in a temporary folder (never iCloud).
// Run on iPhone:  xcodebuild test -scheme AMSCountDown -destination 'platform=iOS Simulator,…'
final class CountDownUITests: XCTestCase {
    override func setUp() { continueAfterFailure = false }

    private func launch(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-demo"] + extra
        app.launch()
        return app
    }
    private func el(_ app: XCUIApplication, _ id: String) -> XCUIElement { app.descendants(matching: .any)[id].firstMatch }

    /// The main path: the list, a countdown's page, the big number turning into sleeps, Change with Cancel and Save.
    func testOpenACountdownAndChangeIt() {
        let app = launch()
        XCTAssertTrue(el(app, "home-card-count-trip").waitForExistence(timeout: 20))
        XCTAssertTrue(el(app, "home-card-count-trip").label.contains("166"), el(app, "home-card-count-trip").label)
        XCTAssertTrue(el(app, "home-card-count-moved").label.contains("DAYS SINCE"))
        el(app, "home-card-count-trip").tap()

        XCTAssertTrue(el(app, "detail-number").waitForExistence(timeout: 5))
        XCTAssertEqual(el(app, "detail-number").label, "166")
        XCTAssertEqual(el(app, "detail-label").label, "DAYS TO GO")
        XCTAssertTrue(el(app, "detail-work").exists)
        XCTAssertTrue(el(app, "detail-real-work").label.contains("5 days off"))
        el(app, "detail-big").tap()
        XCTAssertEqual(el(app, "detail-label").label, "SLEEPS TO GO")

        el(app, "detail-change").tap()
        XCTAssertTrue(el(app, "edit-save").waitForExistence(timeout: 5))
        XCTAssertTrue(el(app, "edit-cancel").exists)
        let name = el(app, "edit-name")
        name.tap(); name.typeText(" 2")
        el(app, "edit-save").tap()
        XCTAssertTrue(el(app, "detail-name").waitForExistence(timeout: 5))
        XCTAssertEqual(el(app, "detail-name").label, "Big trip 2")
    }

    /// A new countdown: the page with Save, the picture search, and the new card on the list.
    func testAddACountdown() {
        let app = launch(["-empty"])
        XCTAssertTrue(el(app, "home-empty").waitForExistence(timeout: 20))
        el(app, "home-add").tap()
        XCTAssertTrue(el(app, "edit-name").waitForExistence(timeout: 5))
        el(app, "edit-name").tap(); el(app, "edit-name").typeText("Party")
        el(app, "edit-picture").tap()
        XCTAssertTrue(el(app, "symbol-balloon.fill").waitForExistence(timeout: 5))
        el(app, "symbol-balloon.fill").tap()
        XCTAssertTrue(el(app, "edit-save").waitForExistence(timeout: 5))
        el(app, "edit-save").tap()
        XCTAssertTrue(app.staticTexts["Party"].waitForExistence(timeout: 5))
        XCTAssertFalse(el(app, "home-empty").exists)
    }

    func testSettingsHasGuideSignsAndWhatsNew() {
        let app = launch(["-open", "settings"])
        XCTAssertTrue(el(app, "settings-version").waitForExistence(timeout: 20))
        XCTAssertTrue(el(app, "settings-version").label.contains("AMS CountDown 0."))
        XCTAssertTrue(el(app, "settings-notices").exists)
        XCTAssertTrue(el(app, "settings-bring-in").exists)
        el(app, "settings-guide").tap()
        XCTAssertTrue(el(app, "guide-part-home").waitForExistence(timeout: 5))
        let signs = launch(["-open", "whatsnew"])
        XCTAssertTrue(el(signs, "whatsnew-0.1").waitForExistence(timeout: 20))
    }
}
