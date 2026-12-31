import Foundation
import Testing
import XCUIAutomation

@MainActor
struct ExpenseTrackerIOSUITests {
    private func launch(representativeYear: Bool = false) throws -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-test-session", UUID().uuidString]
        if representativeYear { app.launchArguments.append("--ui-test-year") }
        try relaunch(app)
        return app
    }

    private func relaunch(_ app: XCUIApplication) throws {
        if app.state != .notRunning {
            app.terminate()
            try #require(app.wait(for: .notRunning, timeout: 10))
            // Give the simulator's automation session time to finish disconnecting.
            Thread.sleep(forTimeInterval: 1.5)
        }
        app.launch()
        if !app.wait(for: .runningForeground, timeout: 10) {
            // The simulator can report a stale state immediately after relaunch.
            Thread.sleep(forTimeInterval: 1.5)
            app.launch()
        }
        try #require(app.wait(for: .runningForeground, timeout: 10))
    }

    @Test func launchNavigateAndManageTransactions() throws {
        let app = try launch()
        #expect(app.navigationBars["Overview"].waitForExistence(timeout: 10))
        #expect(!app.staticTexts["budgetUtilization"].exists)
        try setBudget(in: app, amount: "5300")
        #expect(app.staticTexts["budgetRemaining"].label.contains("5,300.00"))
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
        fillTransaction(in: app, name: "Shirt", amount: "200.00", category: "Shopping")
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
        try enableDateRange(in: app)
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

        app.buttons["addTransaction"].tap()
        app.segmentedControls["transactionKind"].buttons["Credit"].tap()
        fillAmountAndName(in: app, name: "Card Benefit", amount: "75.00")
        app.buttons["creditPurchasePicker"].tap()
        app.buttons["linkPurchase-Shirt"].tap()
        #expect(app.navigationBars["Add Transaction"].waitForExistence(timeout: 5))
        app.buttons["saveTransaction"].tap()

        let benefit = app.buttons["transaction-Card Benefit"]
        try #require(benefit.waitForExistence(timeout: 5))
        #expect(benefit.label.contains("75.00"))
        #expect(benefit.label.contains("-") || benefit.label.contains("−"))
        #expect(benefit.label.contains("Shopping"))
        app.tabBars.buttons["Overview"].tap()
        #expect(app.staticTexts["budgetNetSpending"].label.contains("125.00"))
        #expect(app.staticTexts["budgetRemaining"].label.contains("5,175.00"))
        let shopping = app.descendants(matching: .any)["categoryTotal-Shopping"].firstMatch
        #expect(shopping.label.contains("125.00"))

        app.buttons["addTransaction"].tap()
        app.segmentedControls["transactionKind"].buttons["Credit"].tap()
        fillAmountAndName(in: app, name: "Reimbursement", amount: "25.00")
        app.buttons["saveTransaction"].tap()
        #expect(app.staticTexts["budgetNetSpending"].label.contains("100.00"))
        #expect(app.staticTexts["budgetRemaining"].label.contains("5,200.00"))
        let unallocated = app.descendants(matching: .any)["categoryTotal-Unallocated Credits"].firstMatch
        #expect(unallocated.label.contains("25.00"))

        app.tabBars.buttons["Transactions"].tap()
        app.buttons["transaction-Reimbursement"].tap()
        app.buttons["creditOffsetCategory"].tap()
        app.buttons["Food"].tap()
        app.buttons["saveTransaction"].tap()
        app.tabBars.buttons["Overview"].tap()
        #expect(app.staticTexts["budgetNetSpending"].label.contains("100.00"))
        #expect(!unallocated.exists)
        let food = app.descendants(matching: .any)["categoryTotal-Food"].firstMatch
        #expect(food.label.contains("25.00"))

        app.buttons["nextMonth"].tap()
        #expect(app.staticTexts["budgetAmount"].label.contains("5,300.00"))
        #expect(app.staticTexts["budgetRemaining"].label.contains("5,300.00"))
        app.buttons["previousMonth"].tap()
        try setBudget(in: app, amount: "5000", replacing: true)
        #expect(app.staticTexts["budgetRemaining"].label.contains("4,900.00"))
        app.buttons["nextMonth"].tap()
        #expect(app.staticTexts["budgetAmount"].label.contains("5,300.00"))
        app.buttons["previousMonth"].tap()

        try relaunch(app)
        try #require(app.staticTexts["budgetRemaining"].waitForExistence(timeout: 10))
        #expect(app.staticTexts["budgetRemaining"].label.contains("4,900.00"))
        #expect(app.staticTexts["budgetNetSpending"].label.contains("100.00"))
        app.buttons["nextMonth"].tap()
        #expect(app.staticTexts["budgetAmount"].label.contains("5,300.00"))
    }

    @Test func representativeYearBudgetAndBackdating() throws {
        let app = try launch(representativeYear: true)
        let remaining = app.staticTexts["budgetRemaining"]
        try #require(remaining.waitForExistence(timeout: 10))
        #expect(remaining.label.contains("340.00"))
        #expect(remaining.label.contains("-") || remaining.label.contains("−"))
        let status = app.descendants(matching: .any).matching(identifier: "budgetStatus").firstMatch
        #expect(status.label.contains("Over budget"))
        #expect(app.staticTexts["budgetNetSpending"].label.contains("5,640.00"))

        app.tabBars.buttons["Transactions"].tap()
        let search = app.searchFields.firstMatch
        try #require(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("Integration purchase")
        let record = app.buttons["transaction-Integration purchase"]
        try #require(record.waitForExistence(timeout: 5))
        record.tap()
        let amount = app.textFields["transactionAmount"]
        try #require(amount.waitForExistence(timeout: 5))
        amount.tap()
        if let previous = amount.value as? String {
            amount.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: previous.count))
        }
        amount.typeText("3640")
        if app.buttons["Done"].exists { app.buttons["Done"].tap() }
        app.buttons["saveTransaction"].tap()
        try #require(record.waitForExistence(timeout: 5))
        #expect(record.label.contains("3,640.00"))
        if app.buttons["Close"].exists { app.buttons["Close"].tap() }
        app.tabBars.buttons["Overview"].tap()
        try #require(remaining.waitForExistence(timeout: 5))
        #expect(remaining.label.contains("1,660.00"))
        #expect(status.label.contains("On track"))

        app.tabBars.buttons["Transactions"].tap()
        try #require(record.waitForExistence(timeout: 5))
        record.tap()
        let datePicker = app.descendants(matching: .any).matching(identifier: "transactionDate").firstMatch
        try #require(datePicker.waitForExistence(timeout: 5))
        datePicker.tap()
        let previousMonth = app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "Previous Month")).firstMatch
        try #require(previousMonth.waitForExistence(timeout: 5))
        previousMonth.tap()
        let calendar = Calendar(identifier: .gregorian)
        let currentMonth = try #require(calendar.dateInterval(of: .month, for: .now)?.start)
        let historicalDate = try #require(calendar.date(byAdding: .month, value: -1, to: currentMonth))
        let dateLabel = historicalDate.formatted(.dateTime.weekday(.wide).month(.wide).day())
        let historicalDay = app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@", dateLabel)).firstMatch
        try #require(historicalDay.waitForExistence(timeout: 5))
        historicalDay.tap()
        if previousMonth.exists {
            app.navigationBars["Edit Transaction"].coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        }
        try #require(previousMonth.waitForNonExistence(timeout: 5))
        app.buttons["saveTransaction"].tap()
        try #require(app.navigationBars["Edit Transaction"].waitForNonExistence(timeout: 5))
        app.tabBars.buttons["Overview"].tap()
        try #require(remaining.waitForExistence(timeout: 5))
        #expect(app.staticTexts["budgetNetSpending"].label.contains("0.00"))
        #expect(remaining.label.contains("5,300.00"))
    }

    @Test func adaptiveNavigationAndEntry() throws {
        let app = try launch(representativeYear: true)
        let remaining = app.staticTexts["budgetRemaining"]
        try #require(remaining.waitForExistence(timeout: 10))
        #expect(remaining.isHittable)
        #expect(remaining.label.contains("340.00"))
        #expect(app.buttons["addTransaction"].isHittable)
        Attachment.record(XCUIScreen.main.screenshot().pngRepresentation, named: "Overview.png")

        app.buttons["addTransaction"].tap()
        try #require(app.navigationBars["Add Transaction"].waitForExistence(timeout: 5))
        #expect(app.textFields["transactionName"].isHittable)
        #expect(app.buttons["saveTransaction"].isHittable)
        Attachment.record(XCUIScreen.main.screenshot().pngRepresentation, named: "Entry.png")
        fillTransaction(in: app, name: "Accessible purchase", amount: "1.25", category: "Food")
        app.buttons["saveTransaction"].tap()
        try #require(app.navigationBars["Add Transaction"].waitForNonExistence(timeout: 10))
        try #require(remaining.waitForExistence(timeout: 5))
        #expect(remaining.label.contains("341.25"))

        app.tabBars.buttons["Transactions"].tap()
        try #require(app.navigationBars["Transactions"].waitForExistence(timeout: 5))
        app.buttons["transactionFilters"].tap()
        app.buttons["filterCategory"].tap()
        app.buttons["Food"].tap()
        try enableDateRange(in: app)
        app.buttons["Apply"].tap()
        let purchase = app.buttons["transaction-Accessible purchase"]
        try #require(purchase.waitForExistence(timeout: 5))
        #expect(!app.buttons["transaction-Integration purchase"].exists)
        #expect(!app.buttons["transaction-Fixture Food 1"].exists)
        Attachment.record(XCUIScreen.main.screenshot().pngRepresentation, named: "Transactions.png")
        purchase.tap()
        try #require(app.navigationBars["Edit Transaction"].waitForExistence(timeout: 5))
        #expect(app.textFields["transactionName"].value as? String == "Accessible purchase")
        #expect(app.buttons["saveTransaction"].isHittable)
        Attachment.record(XCUIScreen.main.screenshot().pngRepresentation, named: "Details.png")
        app.buttons["Cancel"].tap()

        app.tabBars.buttons["Trends"].tap()
        try #require(app.navigationBars["Trends"].waitForExistence(timeout: 5))
        #expect(app.buttons["addTransaction"].isHittable)
        Attachment.record(XCUIScreen.main.screenshot().pngRepresentation, named: "Trends.png")
        app.tabBars.buttons["Big Buys"].tap()
        try #require(app.navigationBars["Large Purchases"].waitForExistence(timeout: 5))
        #expect(app.buttons["addTransaction"].isHittable)
        Attachment.record(XCUIScreen.main.screenshot().pngRepresentation, named: "Big-Buys.png")
    }

    @Test func failedSaveShowsFeedbackAndRetainsDraft() throws {
        let app = try launch()
        try #require(app.navigationBars["Overview"].waitForExistence(timeout: 5))
        app.launchArguments.append("--ui-test-read-only")
        try relaunch(app)
        try #require(app.buttons["addTransaction"].waitForExistence(timeout: 10))

        app.buttons["addTransaction"].tap()
        fillAmountAndName(in: app, name: "Retry purchase", amount: "8.99")
        app.buttons["saveTransaction"].tap()
        #expect(app.staticTexts["Choose a category."].waitForExistence(timeout: 5))
        app.buttons["transactionCategory"].tap()
        app.buttons["Food"].tap()
        app.buttons["saveTransaction"].tap()
        try #require(app.staticTexts["Unable to save. Your inputs are still here. Try again."].waitForExistence(timeout: 5))
        #expect(app.textFields["transactionName"].value as? String == "Retry purchase")
        #expect(app.textFields["transactionAmount"].value as? String == "8.99")
        Attachment.record(XCUIScreen.main.screenshot().pngRepresentation, named: "Failed-save.png")
        app.buttons["Cancel"].tap()
        app.tabBars.buttons["Transactions"].tap()
        #expect(app.staticTexts["No Transactions"].waitForExistence(timeout: 5))

        // The actual writable-store reopen and retry are verified by
        // failedWritesRollbackAndRetryWithoutDuplicates.
    }

    @Test func suggestsCategoriesLearnsOverridesAndRetainsHistory() throws {
        let app = try launch()
        try #require(app.buttons["addTransaction"].waitForExistence(timeout: 10))
        app.buttons["addTransaction"].tap()

        fillAmountAndName(in: app, name: "Starbucks", amount: "4.25")
        try expectCategory("Food", source: "Suggested category", in: app)
        app.buttons["saveAndAddAnother"].tap()

        fillAmountAndName(in: app, name: "TST* STARBUCKS", amount: "6.25")
        try expectCategory("Food", source: "Suggested from your history", in: app)
        app.buttons["transactionCategory"].tap()
        app.buttons["Shopping"].tap()
        try expectCategory("Shopping", source: nil, in: app)
        let name = app.textFields["transactionName"]
        name.tap()
        name.typeText(" ")
        if app.buttons["Done"].exists { app.buttons["Done"].tap() }
        try expectCategory("Shopping", source: nil, in: app)
        app.buttons["saveAndAddAnother"].tap()

        fillAmountAndName(in: app, name: "SQ * Starbucks", amount: "7.50")
        try expectCategory("Shopping", source: "Suggested from your history", in: app)
        app.buttons["saveAndAddAnother"].tap()

        fillAmountAndName(in: app, name: "Nike", amount: "25")
        try expectCategory("Shopping", source: "Suggested category", in: app)
        app.buttons["saveAndAddAnother"].tap()

        fillAmountAndName(in: app, name: "Team meetup", amount: "3")
        try expectCategory("Choose", source: nil, in: app)
        app.buttons["transactionCategory"].tap()
        app.buttons["Food"].tap()
        app.buttons["saveTransaction"].tap()
        try #require(app.navigationBars["Add Transaction"].waitForNonExistence(timeout: 10))
        #expect(app.staticTexts["budgetNetSpending"].label.contains("46.00"))
        #expect(app.descendants(matching: .any).matching(identifier: "categoryTotal-Shopping").firstMatch.label.contains("38.75"))
        #expect(app.descendants(matching: .any).matching(identifier: "categoryTotal-Food").firstMatch.label.contains("7.25"))

        try relaunch(app)
        try #require(app.buttons["addTransaction"].waitForExistence(timeout: 10))
        #expect(app.staticTexts["budgetNetSpending"].label.contains("46.00"))
        app.buttons["addTransaction"].tap()
        fillAmountAndName(in: app, name: "STARBUCKS", amount: "1")
        try expectCategory("Shopping", source: "Suggested from your history", in: app)
        Attachment.record(XCUIScreen.main.screenshot().pngRepresentation, named: "Learned-suggestion.png")
        app.segmentedControls["transactionKind"].buttons["Credit"].tap()
        #expect(!app.staticTexts["categorySuggestion"].exists)
        let creditCategory = app.descendants(matching: .any).matching(identifier: "creditCategory").firstMatch
        try #require(creditCategory.waitForExistence(timeout: 5))
        #expect(creditCategory.label.contains("Credits") || (creditCategory.value as? String) == "Credits")
        app.buttons["Cancel"].tap()
    }

    private func expectCategory(_ category: String, source: String?, in app: XCUIApplication) throws {
        let picker = app.buttons["transactionCategory"]
        try #require(picker.waitForExistence(timeout: 5))
        #expect(picker.value as? String == category || picker.label.contains(category))
        let suggestion = app.staticTexts["categorySuggestion"]
        if let source {
            try #require(suggestion.waitForExistence(timeout: 5))
            #expect(suggestion.label == source)
        } else {
            #expect(!suggestion.exists)
        }
    }

    private func enableDateRange(in app: XCUIApplication) throws {
        let toggle = app.switches["filterDateRange"]
        try #require(toggle.waitForExistence(timeout: 5))
        if toggle.value as? String != "1" {
            toggle.tap()
            if toggle.value as? String != "1" {
                toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
            }
        }
        try #require(toggle.value as? String == "1")
        let fromDate = app.descendants(matching: .any).matching(identifier: "filterFromDate").firstMatch
        try #require(fromDate.waitForExistence(timeout: 5))
    }

    private func fillTransaction(in app: XCUIApplication, name: String, amount: String, category: String) {
        fillAmountAndName(in: app, name: name, amount: amount)
        app.buttons["transactionCategory"].tap()
        app.buttons[category].tap()
    }

    private func fillAmountAndName(in app: XCUIApplication, name: String, amount: String) {
        let nameField = app.textFields["transactionName"]
        nameField.tap()
        nameField.typeText(name)
        let amountField = app.textFields["transactionAmount"]
        amountField.tap()
        amountField.typeText(amount)
        if app.buttons["Done"].exists { app.buttons["Done"].tap() }
    }

    private func setBudget(in app: XCUIApplication, amount: String, replacing: Bool = false) throws {
        app.buttons["editBudget"].tap()
        let field = app.textFields["budgetInput"]
        try #require(field.waitForExistence(timeout: 5))
        field.tap()
        if replacing, let previous = field.value as? String {
            field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: previous.count))
        }
        field.typeText(amount)
        app.buttons["saveBudget"].tap()
        try #require(app.staticTexts["budgetAmount"].waitForExistence(timeout: 5))
    }
}
