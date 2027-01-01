import Foundation
import Testing
import XCUIAutomation

@MainActor
struct ExpenseTrackerIOSUITests {
    private func launch(representativeYear: Bool = false, analyticsFixture: Bool = false) throws -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-test-session", UUID().uuidString]
        if representativeYear { app.launchArguments.append("--ui-test-year") }
        if analyticsFixture { app.launchArguments.append("--ui-test-analytics") }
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
        if app.toolbars.buttons["Done"].exists { app.toolbars.buttons["Done"].tap() }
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
        try reveal(shopping, in: app)
        #expect(shopping.label.contains("125.00"))

        app.buttons["addTransaction"].tap()
        app.segmentedControls["transactionKind"].buttons["Credit"].tap()
        fillAmountAndName(in: app, name: "Reimbursement", amount: "25.00")
        app.buttons["saveTransaction"].tap()
        #expect(app.staticTexts["budgetNetSpending"].label.contains("100.00"))
        #expect(app.staticTexts["budgetRemaining"].label.contains("5,200.00"))
        let unallocated = app.descendants(matching: .any)["categoryTotal-Unallocated Credits"].firstMatch
        try reveal(unallocated, in: app)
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
        try reveal(food, in: app)
        #expect(food.label.contains("25.00"))

        try reveal(app.buttons["nextMonth"], in: app)
        app.buttons["nextMonth"].tap()
        #expect(app.staticTexts["budgetAmount"].label.contains("5,300.00"))
        #expect(app.staticTexts["budgetRemaining"].label.contains("5,300.00"))
        app.buttons["previousMonth"].tap()
        try setBudget(in: app, amount: "5000", replacing: true)
        #expect(app.staticTexts["budgetRemaining"].label.contains("4,900.00"))
        try reveal(app.buttons["nextMonth"], in: app)
        app.buttons["nextMonth"].tap()
        #expect(app.staticTexts["budgetAmount"].label.contains("5,300.00"))
        app.buttons["previousMonth"].tap()

        try relaunch(app)
        try #require(app.staticTexts["budgetRemaining"].waitForExistence(timeout: 10))
        #expect(app.staticTexts["budgetRemaining"].label.contains("4,900.00"))
        #expect(app.staticTexts["budgetNetSpending"].label.contains("100.00"))
        try reveal(app.buttons["nextMonth"], in: app)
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
        if app.toolbars.buttons["Done"].exists { app.toolbars.buttons["Done"].tap() }
        app.buttons["saveTransaction"].tap()
        try #require(record.waitForExistence(timeout: 5))
        #expect(record.label.contains("3,640.00"))
        if app.buttons["Close"].exists { app.buttons["Close"].tap() }
        app.tabBars.buttons["Overview"].tap()
        try #require(remaining.waitForExistence(timeout: 5))
        #expect(remaining.label.contains("1,660.00"))
        #expect(status.label.contains("On track"))

        app.tabBars.buttons["Transactions"].tap()
        try #require(app.navigationBars["Transactions"].waitForExistence(timeout: 5))
        try #require(record.waitForExistence(timeout: 5))
        try reveal(record, in: app)
        record.tap()
        try #require(app.navigationBars["Edit Transaction"].waitForExistence(timeout: 5))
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
        if app.toolbars.buttons["Done"].exists { app.toolbars.buttons["Done"].tap() }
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

    @Test func overviewAndTrendsReconcileAndDrillDown() throws {
        let app = try launch(analyticsFixture: true)
        let calendar = Calendar(identifier: .gregorian)
        let today = calendar.startOfDay(for: .now)
        let month = try #require(calendar.dateInterval(of: .month, for: today)?.start)
        let previous = try #require(calendar.date(byAdding: .month, value: -1, to: month))
        let emptyMonth = try #require(calendar.date(byAdding: .month, value: -2, to: month))
        let monthTitle = month.formatted(.dateTime.month(.wide).year())
        let previousTitle = previous.formatted(.dateTime.month(.wide).year())
        let emptyTitle = emptyMonth.formatted(.dateTime.month(.wide).year())

        try #require(app.staticTexts["budgetNetSpending"].waitForExistence(timeout: 10))
        #expect(app.staticTexts["budgetNetSpending"].label.contains("370.00"))
        #expect(app.staticTexts["budgetRemaining"].label.contains("4,930.00"))

        let donut = app.descendants(matching: .any).matching(identifier: "overviewDonutChart").firstMatch
        try reveal(donut, in: app, needsHit: false)
        Attachment.record(XCUIScreen.main.screenshot().pngRepresentation, named: "Overview-donut.png")

        // Food is the smaller, final sector: its 125/425 drawable share lies
        // in the upper-left arc, at a radius between the donut's inner and outer edges.
        let radius = min(donut.frame.width, donut.frame.height) * 0.42
        let angle = 315.0 * Double.pi / 180
        donut.coordinate(withNormalizedOffset: CGVector(
            dx: 0.5 + sin(angle) * radius / donut.frame.width,
            dy: 0.5 - cos(angle) * radius / donut.frame.height
        )).tap()
        try #require(app.navigationBars["Food"].waitForExistence(timeout: 5))
        let detailNet = app.staticTexts["detailNetSpending"]
        #expect(detailNet.label.contains("125.00"))
        let food = app.buttons["analyticsTransaction-Analytics Food"]
        let benefit = app.buttons["analyticsTransaction-Analytics benefit"]
        try reveal(benefit, in: app)
        try reveal(food, in: app)
        food.tap()
        let amount = app.textFields["transactionAmount"]
        try #require(amount.waitForExistence(timeout: 5))
        amount.tap()
        if let previousValue = amount.value as? String {
            amount.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: previousValue.count))
        }
        amount.typeText("210")
        if app.toolbars.buttons["Done"].exists { app.toolbars.buttons["Done"].tap() }
        app.buttons["saveTransaction"].tap()
        try #require(app.navigationBars["Edit Transaction"].waitForNonExistence(timeout: 5))
        try reveal(detailNet, in: app)
        #expect(detailNet.label.contains("135.00"))
        app.navigationBars["Food"].buttons["Done"].tap()

        let budgetNet = app.staticTexts["budgetNetSpending"]
        try reveal(budgetNet, in: app)
        #expect(budgetNet.label.contains("380.00"))
        let categoryFood = app.buttons["categoryTotal-Food"]
        try reveal(categoryFood, in: app)
        #expect(categoryFood.label.contains("135.00"))
        #expect(app.buttons["categoryTotal-Travel & Adventures"].label.contains("30.00"))
        #expect(app.buttons["categoryTotal-Unallocated Credits"].label.contains("25.00"))
        categoryFood.tap()
        try #require(app.navigationBars["Food"].waitForExistence(timeout: 5))
        #expect(app.staticTexts["detailNetSpending"].label.contains("135.00"))
        app.navigationBars["Food"].buttons["Done"].tap()

        let firstWeek = try #require(calendar.date(byAdding: .day, value: 1 - calendar.component(.weekday, from: month), to: month))
        let firstWeekTitle = "Week of " + firstWeek.formatted(.dateTime.month(.abbreviated).day().year())
        let weeklyMenu = app.buttons["overviewWeeklyChartPeriods"]
        try reveal(weeklyMenu, in: app)
        weeklyMenu.tap()
        try selectPeriod(firstWeekTitle, in: app)
        try #require(app.navigationBars[firstWeekTitle].waitForExistence(timeout: 5))
        try reveal(app.buttons["analyticsTransaction-Analytics Food"], in: app)
        app.navigationBars[firstWeekTitle].buttons["Done"].tap()

        app.tabBars.buttons["Trends"].tap()
        try #require(app.navigationBars["Trends"].waitForExistence(timeout: 5))
        let range = app.buttons["trendRange"]
        try reveal(range, in: app)
        range.tap()
        app.buttons["3 months"].tap()
        app.buttons["trendCategory"].tap()
        app.buttons["Food"].tap()
        let compositionMenu = app.buttons["monthlyCompositionChartPeriods"]
        let compositionChart = app.descendants(matching: .any).matching(identifier: "monthlyCompositionChart").firstMatch
        try reveal(compositionChart, in: app, needsHit: false)
        Attachment.record(XCUIScreen.main.screenshot().pngRepresentation, named: "Trends-composition.png")
        compositionChart.coordinate(withNormalizedOffset: CGVector(dx: 0.85, dy: 0.5)).tap()
        try #require(app.navigationBars[monthTitle].waitForExistence(timeout: 5))
        #expect(app.staticTexts["detailNetSpending"].label.contains("135.00"))
        try reveal(app.buttons["analyticsTransaction-Analytics benefit"], in: app)
        #expect(!app.buttons["analyticsTransaction-Analytics Shopping"].exists)
        app.navigationBars[monthTitle].buttons["Done"].tap()

        try reveal(compositionMenu, in: app)
        compositionMenu.tap()
        try selectPeriod(previousTitle, in: app)
        try #require(app.navigationBars[previousTitle].waitForExistence(timeout: 5))
        #expect(app.staticTexts["detailNetSpending"].label.contains("70.00"))
        app.navigationBars[previousTitle].buttons["Done"].tap()

        try reveal(compositionMenu, in: app)
        compositionMenu.tap()
        try selectPeriod(emptyTitle, in: app)
        try #require(app.navigationBars[emptyTitle].waitForExistence(timeout: 5))
        #expect(app.staticTexts["detailNetSpending"].label.contains("0.00"))
        try reveal(app.staticTexts["No transactions in this period."], in: app)
        app.navigationBars[emptyTitle].buttons["Done"].tap()

        let interval = app.segmentedControls["trendInterval"]
        try reveal(interval, in: app)
        interval.buttons["Weekly"].tap()
        let trend = app.descendants(matching: .any).matching(identifier: "spendingTrendChart").firstMatch
        try reveal(trend, in: app, needsHit: false)
        Attachment.record(XCUIScreen.main.screenshot().pngRepresentation, named: "Trends-weekly.png")
        let latestWeek = try #require(calendar.date(byAdding: .day, value: 1 - calendar.component(.weekday, from: today), to: today))
        let latestWeekTitle = "Week of " + latestWeek.formatted(.dateTime.month(.abbreviated).day().year())
        trend.coordinate(withNormalizedOffset: CGVector(dx: 0.91, dy: 0.5)).tap()
        try #require(app.navigationBars[latestWeekTitle].waitForExistence(timeout: 5))
        app.navigationBars[latestWeekTitle].buttons["Done"].tap()

        let average = app.descendants(matching: .any).matching(identifier: "averageCategory-Food").firstMatch
        try reveal(average, in: app)
        #expect(average.label.contains("68.33"))
        let change = app.staticTexts["priorMonthComparisonChange"]
        try reveal(change, in: app)
        #expect(change.label.contains("92.86%"))
        #expect(app.staticTexts["priorMonthComparisonPrior"].label.contains("70.00"))

        try reveal(range, in: app)
        range.tap()
        app.buttons["Custom (6 months)"].tap()
        let monthCount = app.textFields["customMonthCount"]
        try #require(monthCount.waitForExistence(timeout: 5))
        monthCount.tap()
        monthCount.typeText(XCUIKeyboardKey.delete.rawValue)
        monthCount.typeText("0")
        app.buttons["applyCustomRange"].tap()
        #expect(app.staticTexts["Enter a positive number of months within the calendar range."].waitForExistence(timeout: 5))
        monthCount.tap()
        monthCount.typeText(XCUIKeyboardKey.delete.rawValue)
        monthCount.typeText("2")
        app.buttons["applyCustomRange"].tap()
        try #require(app.navigationBars["Custom Range"].waitForNonExistence(timeout: 5))
        try reveal(average, in: app)
        #expect(average.label.contains("102.50"))
    }

    @Test func overviewHistoricalMonthsAndDeletion() throws {
        let app = try launch(analyticsFixture: true)
        let budgetNet = app.staticTexts["budgetNetSpending"]
        try #require(budgetNet.waitForExistence(timeout: 10))
        let previous = app.buttons["previousMonth"]
        let next = app.buttons["nextMonth"]
        previous.tap()
        #expect(budgetNet.label.contains("90.00"))
        try reveal(app.buttons["categoryTotal-Food"], in: app)
        #expect(app.buttons["categoryTotal-Food"].label.contains("70.00"))
        try reveal(app.buttons["analyticsTransaction-Prior Food"], in: app)
        try reveal(previous, in: app)
        previous.tap()
        #expect(budgetNet.label.contains("0.00"))
        let empty = app.descendants(matching: .any).matching(identifier: "overviewDonutEmpty").firstMatch
        try reveal(empty, in: app, needsHit: false)
        Attachment.record(XCUIScreen.main.screenshot().pngRepresentation, named: "Overview-empty.png")
        try reveal(next, in: app)
        next.tap()
        next.tap()
        #expect(budgetNet.label.contains("370.00"))
        let donut = app.descendants(matching: .any).matching(identifier: "overviewDonutChart").firstMatch
        try reveal(donut, in: app, needsHit: false)
        Attachment.record(XCUIScreen.main.screenshot().pngRepresentation, named: "Overview-chart.png")
        try reveal(app.buttons["categoryTotal-Travel & Adventures"], in: app)
        Attachment.record(XCUIScreen.main.screenshot().pngRepresentation, named: "Overview-category-totals.png")

        app.tabBars.buttons["Transactions"].tap()
        let search = app.searchFields.firstMatch
        try #require(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("Analytics Shopping")
        let shopping = app.buttons["transaction-Analytics Shopping"]
        try #require(shopping.waitForExistence(timeout: 5))
        shopping.swipeLeft()
        app.buttons["Delete"].tap()
        let alert = app.alerts["Delete Transaction?"]
        try #require(alert.waitForExistence(timeout: 5))
        alert.buttons["Delete Transaction"].tap()
        try #require(shopping.waitForNonExistence(timeout: 5))
        app.tabBars.buttons["Overview"].tap()
        try reveal(budgetNet, in: app)
        #expect(budgetNet.label.contains("70.00"))
        try reveal(app.buttons["categoryTotal-Food"], in: app)
        #expect(!app.buttons["categoryTotal-Shopping"].exists)
        #expect(app.buttons["categoryTotal-Food"].label.contains("125.00"))
        app.tabBars.buttons["Trends"].tap()
        let composition = app.buttons["monthlyCompositionChartPeriods"]
        try reveal(composition, in: app)
        Attachment.record(XCUIScreen.main.screenshot().pngRepresentation, named: "Trends-composition.png")
        composition.tap()
        let monthTitle = Date.now.formatted(.dateTime.month(.wide).year())
        try selectPeriod(monthTitle, in: app)
        try #require(app.navigationBars[monthTitle].waitForExistence(timeout: 5))
        #expect(app.staticTexts["detailNetSpending"].label.contains("70.00"))
        #expect(!app.buttons["analyticsTransaction-Analytics Shopping"].exists)
    }

    @Test func adaptiveAnalyticsCharts() throws {
        let app = try launch(analyticsFixture: true)
        try #require(app.staticTexts["budgetNetSpending"].waitForExistence(timeout: 10))
        let donut = app.descendants(matching: .any).matching(identifier: "overviewDonutChart").firstMatch
        try reveal(donut, in: app, needsHit: false)
        Attachment.record(XCUIScreen.main.screenshot().pngRepresentation, named: "Adaptive-donut.png")
        let food = app.buttons["categoryTotal-Food"]
        try reveal(food, in: app)
        #expect(food.label.contains("125.00"))
        Attachment.record(XCUIScreen.main.screenshot().pngRepresentation, named: "Adaptive-categories.png")
        food.tap()
        try #require(app.navigationBars["Food"].waitForExistence(timeout: 5))
        #expect(app.staticTexts["detailNetSpending"].label.contains("125.00"))
        app.navigationBars["Food"].buttons["Done"].tap()
        let weekly = app.descendants(matching: .any).matching(identifier: "overviewWeeklyChart").firstMatch
        try reveal(weekly, in: app, needsHit: false)
        Attachment.record(XCUIScreen.main.screenshot().pngRepresentation, named: "Adaptive-overview-weekly.png")
        app.tabBars.buttons["Trends"].tap()
        let composition = app.descendants(matching: .any).matching(identifier: "monthlyCompositionChart").firstMatch
        try reveal(composition, in: app, needsHit: false)
        Attachment.record(XCUIScreen.main.screenshot().pngRepresentation, named: "Adaptive-composition.png")
        let interval = app.segmentedControls["trendInterval"]
        try reveal(interval, in: app)
        interval.buttons["Weekly"].tap()
        let trend = app.descendants(matching: .any).matching(identifier: "spendingTrendChart").firstMatch
        try reveal(trend, in: app, needsHit: false)
        Attachment.record(XCUIScreen.main.screenshot().pngRepresentation, named: "Adaptive-trend-weekly.png")
    }

    @Test func largePurchasesAndCombinedSpendingReconcile() throws {
        let app = try launch()
        try #require(app.buttons["editBudget"].waitForExistence(timeout: 10))
        try setBudget(in: app, amount: "5300")
        app.buttons["addTransaction"].tap()
        fillTransaction(in: app, name: "Dinner", amount: "120", category: "Food")
        app.buttons["saveTransaction"].tap()
        try #require(app.navigationBars["Add Transaction"].waitForNonExistence(timeout: 5))
        app.buttons["addTransaction"].tap()
        fillTransaction(in: app, name: "Ring", amount: "6000", category: "Shopping")
        let treatment = app.switches["includeInBudget"]
        try reveal(treatment, in: app)
        #expect(treatment.value as? String == "1")
        try setSwitch(treatment, to: false)
        app.buttons["saveTransaction"].tap()
        try #require(app.navigationBars["Add Transaction"].waitForNonExistence(timeout: 5))
        app.buttons["addTransaction"].tap()
        app.segmentedControls["transactionKind"].buttons["Credit"].tap()
        fillAmountAndName(in: app, name: "Ring benefit", amount: "75")
        app.buttons["creditPurchasePicker"].tap()
        app.buttons["linkPurchase-Ring"].tap()
        app.buttons["saveTransaction"].tap()
        try #require(app.navigationBars["Add Transaction"].waitForNonExistence(timeout: 5))
        let budgetNet = app.staticTexts["budgetNetSpending"]
        #expect(budgetNet.label.contains("120.00"))
        let toggle = app.switches["includeExcludedExpenses"]
        try reveal(toggle, in: app)
        try setSwitch(toggle, to: true)
        try reveal(app.staticTexts["categoryNetTotal"], in: app)
        #expect(app.staticTexts["categoryNetTotal"].label.contains("6,045.00"))
        #expect(budgetNet.label.contains("120.00"))
        let shopping = app.buttons["categoryTotal-Shopping"]
        try reveal(shopping, in: app)
        shopping.tap()
        try #require(app.navigationBars["Shopping"].waitForExistence(timeout: 5))
        #expect(app.staticTexts["detailNetSpending"].label.contains("5,925.00"))
        let detailToggle = app.switches["detailIncludeExcludedExpenses"]
        try reveal(detailToggle, in: app)
        try setSwitch(detailToggle, to: false)
        #expect(app.staticTexts["detailNetSpending"].label.contains("0.00"))
        app.navigationBars["Shopping"].buttons["Done"].tap()

        app.tabBars.buttons["Trends"].tap()
        let trendToggle = app.switches["trendIncludeExcludedExpenses"]
        try reveal(trendToggle, in: app)
        try setSwitch(trendToggle, to: true)
        let compositionMenu = app.buttons["monthlyCompositionChartPeriods"]
        try reveal(compositionMenu, in: app)
        compositionMenu.tap()
        let monthTitle = Date.now.formatted(.dateTime.month(.wide).year())
        try selectPeriod(monthTitle, in: app)
        try #require(app.navigationBars[monthTitle].waitForExistence(timeout: 5))
        #expect(app.staticTexts["detailNetSpending"].label.contains("6,045.00"))
        app.navigationBars[monthTitle].buttons["Done"].tap()

        app.tabBars.buttons["Big Buys"].tap()
        #expect(app.staticTexts["largePurchaseNet"].label.contains("5,925.00"))
        let ring = app.buttons["bigBuyTransaction-Ring"]
        try reveal(ring, in: app)
        #expect(ring.label.contains("Excluded from budget"))
        try reveal(app.staticTexts["combinedAllNet"], in: app)
        #expect(app.staticTexts["combinedAllNet"].label.contains("6,045.00"))
        #expect(app.staticTexts["combinedBudgetNet"].label.contains("120.00"))
        #expect(app.staticTexts["combinedExcludedNet"].label.contains("5,925.00"))
        try reveal(ring, in: app)
        ring.tap()
        try #require(app.navigationBars["Edit Transaction"].waitForExistence(timeout: 5))
        try reveal(treatment, in: app)
        try setSwitch(treatment, to: true)
        app.buttons["saveTransaction"].tap()
        try #require(app.navigationBars["Edit Transaction"].waitForNonExistence(timeout: 5))
        try reveal(app.staticTexts["combinedBudgetNet"], in: app)
        #expect(app.staticTexts["combinedBudgetNet"].label.contains("6,045.00"))
        #expect(app.staticTexts["combinedExcludedNet"].label.contains("0.00"))
        app.tabBars.buttons["Overview"].tap()
        try reveal(budgetNet, in: app)
        #expect(budgetNet.label.contains("6,045.00"))
        #expect(app.staticTexts["budgetRemaining"].label.contains("745.00"))
        app.tabBars.buttons["Transactions"].tap()
        app.buttons["transactionFilters"].tap()
        let largeFilter = app.switches["filterLargePurchases"]
        try setSwitch(largeFilter, to: true)
        app.buttons["Apply"].tap()
        try #require(app.buttons["transaction-Ring"].waitForExistence(timeout: 5))
        #expect(!app.buttons["transaction-Dinner"].exists)
        #expect(!app.buttons["transaction-Ring benefit"].exists)
    }

    @Test func bigBuysCategoryFilterAndCombinedDetail() throws {
        let app = try launch(representativeYear: true)
        app.tabBars.buttons["Big Buys"].tap()
        let largeNet = app.staticTexts["largePurchaseNet"]
        try #require(largeNet.waitForExistence(timeout: 10))
        #expect(largeNet.label.contains("5,640.00"))
        let category = app.buttons["largePurchaseCategory"]
        try reveal(category, in: app)
        category.tap()
        app.buttons["Food"].tap()
        #expect(largeNet.label.contains("0.00"))
        #expect(!app.buttons["bigBuyTransaction-Integration purchase"].exists)
        category.tap()
        app.buttons["All Categories"].tap()
        #expect(largeNet.label.contains("5,640.00"))
        let combined = app.buttons["combinedSpendingDetail"]
        try reveal(combined, in: app)
        Attachment.record(XCUIScreen.main.screenshot().pngRepresentation, named: "Combined-spending.png")
        combined.tap()
        try #require(app.navigationBars["Combined Spending"].waitForExistence(timeout: 5))
        #expect(app.staticTexts["detailNetSpending"].label.contains("5,640.00"))
        try reveal(app.buttons["analyticsTransaction-Integration purchase"], in: app)
    }

    private func setSwitch(_ element: XCUIElement, to enabled: Bool) throws {
        try #require(element.waitForExistence(timeout: 5))
        let value = enabled ? "1" : "0"
        if element.value as? String != value {
            element.tap()
            if element.value as? String != value {
                element.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
            }
        }
        try #require(element.value as? String == value)
    }

    private func reveal(_ element: XCUIElement, in app: XCUIApplication, needsHit: Bool = true) throws {
        for _ in 0..<8 {
            if element.exists {
                let frame = element.frame
                let screen = app.frame
                if needsHit ? element.isHittable : (frame.midY > screen.minY + 100 && frame.midY < screen.maxY - 100 && frame.width > 0) {
                    return
                }
                if frame.midY < screen.midY {
                    app.swipeDown()
                } else {
                    app.swipeUp()
                }
            } else {
                app.swipeUp()
            }
        }
        try #require(element.exists)
        if needsHit { try #require(element.isHittable) }
    }

    private func selectPeriod(_ title: String, in app: XCUIApplication) throws {
        let option = app.buttons.matching(NSPredicate(format: "label BEGINSWITH[c] %@", title + " ·")).firstMatch
        try #require(option.waitForExistence(timeout: 5))
        option.tap()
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
        if app.toolbars.buttons["Done"].exists { app.toolbars.buttons["Done"].tap() }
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
