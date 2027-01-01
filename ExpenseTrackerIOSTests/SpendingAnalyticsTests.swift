import Foundation
import Testing
@testable import ExpenseTrackerIOS

@MainActor
struct SpendingAnalyticsTests {
    private func purchase(_ day: Int, _ amount: Int64, _ category: ExpenseTrackerIOS.Category,
                          included: Bool = true) -> LedgerEntry {
        LedgerEntry(day: LedgerDay(key: day), amountCents: amount, kind: .purchase,
                    category: category, includedInBudget: included)
    }

    private func credit(_ day: Int, _ amount: Int64, _ category: ExpenseTrackerIOS.Category? = nil,
                        included: Bool = true) -> LedgerEntry {
        LedgerEntry(day: LedgerDay(key: day), amountCents: amount, kind: .credit,
                    category: .credits, offsetCategory: category, includedInBudget: included)
    }

    @Test func donutReconcilesNegativeCategoriesAndUnallocatedCredits() {
        let entries = [
            purchase(20270101, 20000, .food), credit(20270102, 7500, .food),
            purchase(20270103, 30000, .shopping), purchase(20270104, 5000, .travel),
            credit(20270105, 8000, .travel), credit(20270106, 2500),
            purchase(20270107, 60000, .shopping, included: false)
        ]
        let selection = SpendingSelection(dates: LedgerMonth(key: 202701).days)
        let spending = SpendingSummary.calculate(entries: entries, selection: selection)
        #expect(spending.netCents == 37000)
        #expect(spending.amount(for: .food) == 12500)
        #expect(spending.amount(for: .shopping) == 30000)
        #expect(spending.amount(for: .travel) == -3000)
        #expect(spending.amount(for: .credits) == -2500)
        #expect(spending.drawableCents == 42500)
        #expect(spending.positiveSlices.map(\.category) == [.shopping, .food])
        #expect(spending.donutShare(for: .food) == Decimal(12500) / Decimal(42500))
        #expect(spending.donutShare(for: .travel) == nil)
        #expect(spending.donutShare(for: .credits) == nil)
        #expect(spending.slice(at: 0) == .shopping)
        #expect(spending.slice(at: 30000) == .food)
        #expect(spending.slice(at: 42500) == .food)
        #expect(spending.slice(at: 42501) == nil)

        let food = SpendingSelection(dates: selection.dates, category: .food)
        #expect(entries.filter(food.matches).count == 2)
        #expect(SpendingSummary.calculate(entries: entries, selection: food).netCents == 12500)
        let unallocated = SpendingSelection(dates: selection.dates, category: .credits)
        #expect(entries.filter(unallocated.matches).count == 1)
        #expect(SpendingSummary.calculate(entries: entries, selection: unallocated).netCents == -2500)
        let all = SpendingSelection(dates: selection.dates, includeExcluded: true)
        #expect(SpendingSummary.calculate(entries: entries, selection: all).netCents == 97000)
    }

    @Test func emptyAndNegativeOnlyDonutNeverDrawsInvalidShares() {
        let dates = LedgerMonth(key: 202701).days
        let empty = SpendingSummary.calculate(entries: [], dates: dates)
        #expect(empty.netCents == 0)
        #expect(empty.positiveSlices.isEmpty)
        #expect(empty.drawableCents == 0)
        #expect(empty.slice(at: 0) == nil)
        let negative = SpendingSummary.calculate(entries: [credit(20270101, 101, .food), credit(20270102, 99)], dates: dates)
        #expect(negative.netCents == -200)
        #expect(negative.positiveSlices.isEmpty)
        #expect(negative.donutShare(for: .food) == nil)
    }

    @Test func overviewWeeksClipAtMonthBoundariesAndTrendWeeksCrossYears() throws {
        let entries = [
            purchase(20261130, 900, .food),
            purchase(20261201, 100, .food),
            purchase(20261205, 200, .food),
            purchase(20261206, 300, .food),
            purchase(20261231, 400, .food),
            purchase(20270101, 500, .food),
            credit(20270102, 100, .food),
            purchase(20270103, 999, .shopping)
        ]
        let december = LedgerMonth(key: 202612)
        let today = LedgerDay(key: 20270115)
        let overview = SpendingSeries.buckets(entries: entries, selection: SpendingSelection(dates: december.days),
                                              interval: .weekly, today: today)
        #expect(overview.map(\.id) == [20261129, 20261206, 20261213, 20261220, 20261227])
        #expect(overview.first?.period.dates == LedgerDay(key: 20261201)...LedgerDay(key: 20261205))
        #expect(overview.last?.period.dates == LedgerDay(key: 20261227)...LedgerDay(key: 20261231))
        #expect(overview.map { $0.summary.netCents } == [300, 300, 0, 0, 400])
        #expect(overview.first?.period.isPartial == true)
        #expect(overview.last?.period.isPartial == true)

        let selection = SpendingSelection(dates: december.firstDay...today, category: .food)
        let trend = SpendingSeries.buckets(entries: entries, selection: selection, interval: .weekly, today: today)
        let crossing = try #require(trend.first { $0.id == 20261227 })
        #expect(crossing.period.dates == LedgerDay(key: 20261227)...LedgerDay(key: 20270102))
        #expect(crossing.summary.netCents == 800)
        let drill = selection.replacingDates(with: crossing.period.dates)
        #expect(entries.filter(drill.matches).count == 3)
        #expect(SpendingSummary.calculate(entries: entries, selection: drill).netCents == crossing.summary.netCents)
        #expect(trend.last?.period.isPartial == true)

        let monthly = SpendingSeries.buckets(entries: entries, selection: selection, interval: .monthly, today: today)
        #expect(monthly.map { $0.summary.netCents } == [1000, 400])
        #expect(monthly.last?.period.dates.upperBound == today)
        #expect(monthly.last?.period.isPartial == true)
        #expect(trend.reduce(0) { $0 + $1.summary.netCents } == monthly.reduce(0) { $0 + $1.summary.netCents })
    }

    @Test func selectedRangesIncludeZerosAndHandleCustomAndYearToDate() {
        let today = LedgerDay(key: 20270315)
        let reference = today.month
        #expect(TrendRange.yearToDate.dates(ending: reference, today: today, customMonths: 1)
                == LedgerDay(key: 20270101)...today)
        #expect(TrendRange.threeMonths.dates(ending: reference, today: today, customMonths: 1).lowerBound.key == 20270101)
        #expect(TrendRange.sixMonths.dates(ending: reference, today: today, customMonths: 1).lowerBound.key == 20261001)
        #expect(TrendRange.twelveMonths.dates(ending: reference, today: today, customMonths: 1).lowerBound.key == 20260401)
        #expect(TrendRange.custom.dates(ending: reference, today: today, customMonths: 2).lowerBound.key == 20270201)
        #expect(TrendRange.custom.dates(ending: reference, today: today, customMonths: Int.max).lowerBound.key == 10101)
        let leap = LedgerMonth(key: 202402)
        #expect(TrendRange.custom.dates(ending: leap, today: today, customMonths: 1).upperBound.key == 20240229)

        let entries = [purchase(20270101, 1000, .food), purchase(20270301, 2000, .food), purchase(20270316, 3000, .food)]
        let selection = SpendingSelection(dates: TrendRange.threeMonths.dates(ending: reference, today: today, customMonths: 1))
        let buckets = SpendingSeries.buckets(entries: entries, selection: selection, interval: .monthly, today: today)
        #expect(buckets.map { $0.summary.netCents } == [1000, 0, 2000])
        #expect(buckets.map { $0.period.isPartial } == [false, false, true])
    }

    @Test func insightsUseSelectedCategoryZeroMonthsAndSameElapsedDates() {
        let today = LedgerDay(key: 20270315)
        let entries = [
            purchase(20270201, 7000, .food), purchase(20270220, 5000, .food),
            credit(20270215, 1000, .food), purchase(20270301, 15000, .food),
            credit(20270310, 3000, .food), purchase(20270316, 5000, .food),
            purchase(20270301, 12345, .shopping)
        ]
        let selection = SpendingSelection(dates: LedgerDay(key: 20270101)...today, category: .food)
        let monthly = SpendingSeries.buckets(entries: entries, selection: selection, interval: .monthly, today: today)
        let insights = SpendingInsights.calculate(entries: entries, selection: selection, reference: today.month, monthly: monthly)
        #expect(insights.monthCount == 3)
        #expect(insights.hasPartialMonth)
        #expect(insights.monthlyAverageCents == Decimal(23000) / 3)
        #expect(insights.categoryAverages.count == 1)
        #expect(insights.categoryAverages.first?.cents == Decimal(23000) / 3)
        #expect(insights.yearToDateCents == 23000)
        #expect(insights.priorMonth?.currentCents == 12000)
        #expect(insights.priorMonth?.priorCents == 11000)
        #expect(insights.priorMonth?.change == Decimal(1000) / Decimal(11000))
        #expect(insights.sameElapsedPeriod?.priorDates.upperBound.key == 20270215)
        #expect(insights.sameElapsedPeriod?.priorCents == 6000)
        #expect(insights.sameElapsedPeriod?.change == 1)
    }

    @Test func insightsHandleZeroAndNegativeComparisonAndShorterPriorMonth() {
        let today = LedgerDay(key: 20270331)
        let dates = LedgerMonth(key: 202703).days
        let selection = SpendingSelection(dates: dates)
        let entries = [credit(20270201, 500), purchase(20270301, 500, .food)]
        let buckets = SpendingSeries.buckets(entries: entries, selection: selection, interval: .monthly, today: today)
        let insights = SpendingInsights.calculate(entries: entries, selection: selection, reference: today.month, monthly: buckets)
        #expect(insights.priorMonth?.change == 2)
        #expect(insights.sameElapsedPeriod?.priorDates.upperBound.key == 20270228)
        #expect(insights.sameElapsedPeriod?.change == 2)
        let zero = SpendingInsights.calculate(entries: [], selection: selection, reference: today.month,
                                              monthly: SpendingSeries.buckets(entries: [], selection: selection,
                                                                             interval: .monthly, today: today))
        #expect(zero.priorMonth?.change == nil)
        #expect(zero.sameElapsedPeriod?.change == nil)
        #expect(zero.monthlyAverageCents == 0)
    }
}
