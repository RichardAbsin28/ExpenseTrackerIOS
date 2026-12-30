import Testing
import XCUIAutomation

@MainActor
struct ExpenseTrackerIOSUITests {
    @Test func launchAndNavigateTabs() {
        let app = XCUIApplication()
        app.launch()
        #expect(app.navigationBars["Overview"].waitForExistence(timeout: 10))
        app.tabBars.buttons["Transactions"].tap()
        #expect(app.navigationBars["Transactions"].waitForExistence(timeout: 5))
        #expect(app.staticTexts["No Transactions"].exists)
        app.tabBars.buttons["Trends"].tap()
        #expect(app.navigationBars["Trends"].waitForExistence(timeout: 5))
        app.tabBars.buttons["Big Buys"].tap()
        #expect(app.navigationBars["Large Purchases"].waitForExistence(timeout: 5))
    }
}
