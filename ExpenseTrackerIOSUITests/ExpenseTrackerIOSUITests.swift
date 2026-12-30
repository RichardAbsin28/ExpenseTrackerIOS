import Testing
import XCUIAutomation

@MainActor
struct ExpenseTrackerIOSUITests {
    private func launch() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-test"]
        app.launch()
        return app
    }

    @Test func launchNavigateAndManageTransactions() throws {
        let app = launch()
        #expect(app.navigationBars["Overview"].waitForExistence(timeout: 10))
        app.tabBars.buttons["Transactions"].tap()
        #expect(app.navigationBars["Transactions"].waitForExistence(timeout: 5))
        #expect(app.staticTexts["No Transactions"].exists)
        app.tabBars.buttons["Trends"].tap()
        #expect(app.navigationBars["Trends"].waitForExistence(timeout: 5))
        app.tabBars.buttons["Big Buys"].tap()
        #expect(app.navigationBars["Large Purchases"].waitForExistence(timeout: 5))
        app.tabBars.buttons["Overview"].tap()
        try #require(app.buttons["addTransaction"].waitForExistence(timeout: 5))
        app.buttons["addTransaction"].tap()
        #expect(app.navigationBars["Add Transaction"].waitForExistence(timeout: 5))
        app.buttons["saveTransaction"].tap()
        #expect(app.staticTexts["Enter a transaction name."].waitForExistence(timeout: 5))
        fillTransaction(in: app, name: "Coffee", amount: "4.25", category: "Food")
        app.buttons["saveAndAddAnother"].tap()
        #expect(app.navigationBars["Add Transaction"].exists)
        fillTransaction(in: app, name: "Shirt", amount: "20.00", category: "Shopping")
        app.buttons["saveTransaction"].tap()

        app.tabBars.buttons["Transactions"].tap()
        let coffee = app.buttons["transaction-Coffee"]
        let shirt = app.buttons["transaction-Shirt"]
        #expect(coffee.waitForExistence(timeout: 5))
        #expect(shirt.exists)

        let search = app.searchFields.firstMatch
        try #require(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("Shirt")
        #expect(shirt.waitForExistence(timeout: 5))
        #expect(!coffee.exists)
        search.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 5))
        if app.buttons["Close"].exists { app.buttons["Close"].tap() }
        else if app.buttons["Cancel"].exists { app.buttons["Cancel"].tap() }
        #expect(coffee.waitForExistence(timeout: 5))

        try #require(app.buttons["transactionFilters"].waitForExistence(timeout: 5))
        app.buttons["transactionFilters"].tap()
        app.buttons["filterCategory"].tap()
        app.buttons["Food"].tap()
        app.switches["filterDateRange"].tap()
        app.buttons["Apply"].tap()
        #expect(coffee.waitForExistence(timeout: 5))
        #expect(!shirt.exists)
        app.buttons["Clear Filters"].tap()
        #expect(shirt.waitForExistence(timeout: 5))

        coffee.tap()
        #expect(app.navigationBars["Edit Transaction"].waitForExistence(timeout: 5))
        let amount = app.textFields["transactionAmount"]
        amount.tap()
        amount.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 4))
        amount.typeText("5.50")
        if app.buttons["Done"].exists { app.buttons["Done"].tap() }
        app.buttons["saveTransaction"].tap()
        #expect(coffee.waitForExistence(timeout: 5))
        #expect(coffee.label.contains("5.50"))

        coffee.swipeLeft()
        app.buttons["Delete"].tap()
        let deleteAlert = app.alerts["Delete Transaction?"]
        try #require(deleteAlert.waitForExistence(timeout: 5))
        deleteAlert.buttons["Cancel"].tap()
        #expect(coffee.waitForExistence(timeout: 5))
        coffee.swipeLeft()
        app.buttons["Delete"].tap()
        try #require(deleteAlert.waitForExistence(timeout: 5))
        deleteAlert.buttons["Delete Transaction"].tap()
        #expect(!coffee.exists)
        #expect(shirt.exists)
    }

    private func fillTransaction(in app: XCUIApplication, name: String, amount: String, category: String) {
        let nameField = app.textFields["transactionName"]
        nameField.tap()
        nameField.typeText(name)
        let amountField = app.textFields["transactionAmount"]
        amountField.tap()
        amountField.typeText(amount)
        if app.buttons["Done"].exists { app.buttons["Done"].tap() }
        app.buttons["transactionCategory"].tap()
        app.buttons[category].tap()
    }
}
