import Foundation

/// Shared eligibility and attribution for totals, charts and transaction drill-downs.
struct SpendingSelection: Equatable {
    let dates: ClosedRange<LedgerDay>
    var category: Category? = nil
    var includeExcluded = false

    func matches(_ entry: LedgerEntry) -> Bool {
        dates.contains(entry.day)
            && (includeExcluded || entry.includedInBudget)
            && (category == nil || entry.spendingCategory == category)
    }

    func replacingDates(with dates: ClosedRange<LedgerDay>) -> Self {
        Self(dates: dates, category: category, includeExcluded: includeExcluded)
    }
}

extension Category {
    var spendingTitle: String {
        self == .credits ? "Unallocated Credits" : rawValue
    }
}

struct CategoryAmount: Identifiable, Equatable {
    let category: Category
    let cents: Decimal

    var id: Category { category }
}

extension SpendingSummary {
    var categoryAmounts: [CategoryAmount] {
        var amounts = categoryCents.map { CategoryAmount(category: $0.key, cents: $0.value) }
        if unallocatedCreditCents != 0 {
            amounts.append(CategoryAmount(category: .credits, cents: unallocatedCreditCents))
        }
        return amounts.sorted {
            if $0.cents != $1.cents { return $0.cents > $1.cents }
            return $0.category.rawValue < $1.category.rawValue
        }
    }

    var positiveSlices: [CategoryAmount] {
        categoryAmounts.filter { $0.category != .credits && $0.cents > 0 }
    }

    var drawableCents: Decimal {
        positiveSlices.reduce(0) { $0 + $1.cents }
    }

    func donutShare(for category: Category) -> Decimal? {
        let cents = amount(for: category)
        guard category != .credits, cents > 0, drawableCents > 0 else { return nil }
        return cents / drawableCents
    }

    /// Chart selection is a display coordinate only. Financial amounts remain exact.
    func slice(at plottedCents: Double) -> Category? {
        guard plottedCents >= 0 else { return nil }
        var cumulative: Decimal = 0
        for slice in positiveSlices {
            cumulative += slice.cents
            if plottedCents < NSDecimalNumber(decimal: cumulative).doubleValue { return slice.category }
        }
        if plottedCents == NSDecimalNumber(decimal: drawableCents).doubleValue {
            return positiveSlices.last?.category
        }
        return nil
    }
}

enum AnalyticsInterval: String, CaseIterable, Identifiable {
    case weekly = "Weekly"
    case monthly = "Monthly"

    var id: Self { self }
}

enum TrendRange: String, CaseIterable, Identifiable {
    case yearToDate = "Year to date"
    case threeMonths = "3 months"
    case sixMonths = "6 months"
    case twelveMonths = "12 months"
    case custom = "Custom"

    var id: Self { self }

    func dates(ending reference: LedgerMonth, today: LedgerDay, customMonths: Int) -> ClosedRange<LedgerDay> {
        let end = reference == today.month ? today : reference.days.upperBound
        let months: Int
        switch self {
        case .yearToDate: months = reference.key % 100
        case .threeMonths: months = 3
        case .sixMonths: months = 6
        case .twelveMonths: months = 12
        case .custom: months = max(1, customMonths)
        }
        let count = min(months, reference.monthOrdinal + 1)
        let first = reference.offset(by: -(count - 1)) ?? reference
        return first.firstDay...end
    }
}

extension LedgerMonth {
    /// Zero-based month index since January in Gregorian year 1.
    var monthOrdinal: Int { (key / 100 - 1) * 12 + (key % 100 - 1) }

    func offset(by count: Int) -> Self? {
        let (index, overflow) = monthOrdinal.addingReportingOverflow(count)
        guard !overflow, index >= 0, index < 9999 * 12 else { return nil }
        return Self(key: (index / 12 + 1) * 100 + index % 12 + 1)
    }

    var shortTitle: String {
        firstDay.date()!.formatted(.dateTime.month(.abbreviated).year(.twoDigits))
    }
}

extension LedgerDay {
    private static let arithmeticZone = TimeZone(secondsFromGMT: 0)!

    private static var arithmeticCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = arithmeticZone
        calendar.firstWeekday = 1
        return calendar
    }

    func addingDays(_ count: Int) -> Self {
        let date = date(timeZone: Self.arithmeticZone)!
        let shifted = Self.arithmeticCalendar.date(byAdding: .day, value: count, to: date)!
        let components = Self.arithmeticCalendar.dateComponents([.era, .year], from: shifted)
        if components.era == 0 { return Self(key: 10101) }
        if (components.year ?? 1) > 9999 { return Self(key: 99991231) }
        return Self(shifted, timeZone: Self.arithmeticZone)
    }

    private var weekday: Int {
        Self.arithmeticCalendar.component(.weekday, from: date(timeZone: Self.arithmeticZone)!)
    }

    var sunday: Self { addingDays(1 - weekday) }

    var saturday: Self { addingDays(7 - weekday) }

    var shortTitle: String {
        date()!.formatted(.dateTime.month(.abbreviated).day())
    }

    var fullTitle: String {
        date()!.formatted(.dateTime.month(.abbreviated).day().year())
    }
}

extension ClosedRange where Bound == LedgerDay {
    var spendingTitle: String {
        if lowerBound == upperBound { return lowerBound.fullTitle }
        return "\(lowerBound.fullTitle) – \(upperBound.fullTitle)"
    }
}

struct AnalyticsPeriod: Identifiable, Equatable {
    let anchor: LedgerDay
    let dates: ClosedRange<LedgerDay>
    let interval: AnalyticsInterval
    let isPartial: Bool

    var id: Int { anchor.key }
    var axisTitle: String {
        let title = interval == .monthly ? anchor.month.shortTitle : anchor.shortTitle
        return title + (isPartial ? "*" : "")
    }
    var title: String {
        interval == .monthly ? anchor.month.title : "Week of \(anchor.fullTitle)"
    }
}

struct SpendingBucket: Identifiable {
    let period: AnalyticsPeriod
    let summary: SpendingSummary

    var id: Int { period.id }
}

enum SpendingSeries {
    static func periods(in dates: ClosedRange<LedgerDay>, interval: AnalyticsInterval,
                        today: LedgerDay) -> [AnalyticsPeriod] {
        var anchor = periodAnchor(for: dates.lowerBound, interval: interval)
        var result: [AnalyticsPeriod] = []
        while anchor <= dates.upperBound {
            let fullRange = interval == .monthly ? anchor.month.days : anchor...anchor.saturday
            let clipped = max(dates.lowerBound, fullRange.lowerBound)...min(dates.upperBound, fullRange.upperBound)
            let partial = clipped != fullRange || (fullRange.contains(today) && today < fullRange.upperBound)
            result.append(AnalyticsPeriod(anchor: anchor, dates: clipped, interval: interval, isPartial: partial))
            if fullRange.upperBound >= dates.upperBound { break }
            anchor = interval == .monthly ? anchor.month.next.firstDay : fullRange.upperBound.addingDays(1)
        }
        return result
    }

    static func buckets(entries: [LedgerEntry], selection: SpendingSelection,
                        interval: AnalyticsInterval, today: LedgerDay) -> [SpendingBucket] {
        let eligible = entries.filter(selection.matches)
        let grouped = Dictionary(grouping: eligible) { periodAnchor(for: $0.day, interval: interval) }
        return periods(in: selection.dates, interval: interval, today: today).map { period in
            let summary = SpendingSummary.calculate(entries: grouped[period.anchor, default: []],
                                                    selection: selection.replacingDates(with: period.dates))
            return SpendingBucket(period: period, summary: summary)
        }
    }

    private static func periodAnchor(for day: LedgerDay, interval: AnalyticsInterval) -> LedgerDay {
        interval == .monthly ? day.month.firstDay : day.sunday
    }
}

struct SpendingComparison {
    let currentDates: ClosedRange<LedgerDay>
    let priorDates: ClosedRange<LedgerDay>
    let currentCents: Decimal
    let priorCents: Decimal

    /// A zero prior balance has no meaningful percentage change.
    /// Using the prior balance's magnitude keeps the change direction meaningful
    /// when a month has negative net spending.
    var change: Decimal? {
        guard priorCents != 0 else { return nil }
        let magnitude = priorCents < 0 ? -priorCents : priorCents
        return (currentCents - priorCents) / magnitude
    }
}

struct SpendingInsights {
    let monthlyAverageCents: Decimal
    let categoryAverages: [CategoryAmount]
    let monthCount: Int
    let hasPartialMonth: Bool
    let yearToDateCents: Decimal
    let yearToDateDates: ClosedRange<LedgerDay>
    let priorMonth: SpendingComparison?
    let sameElapsedPeriod: SpendingComparison?

    static func calculate(entries: [LedgerEntry], selection: SpendingSelection,
                          reference: LedgerMonth, monthly: [SpendingBucket]) -> Self {
        let months = monthly.count
        let divisor = Decimal(max(months, 1))
        let average = monthly.reduce(Decimal(0)) { $0 + $1.summary.netCents } / divisor
        let categories = selection.category.map { [$0] } ?? Category.allCases
        let categoryAverages = categories.map { category in
            CategoryAmount(category: category, cents: monthly.reduce(Decimal(0)) {
                $0 + $1.summary.amount(for: category)
            } / divisor)
        }

        let referenceDates = reference.firstDay...min(reference.days.upperBound, selection.dates.upperBound)
        let firstOfYear = LedgerMonth(key: reference.key / 100 * 100 + 1).firstDay
        let yearToDate = firstOfYear...referenceDates.upperBound
        let yearToDateCents = SpendingSummary.calculate(entries: entries,
                                                        selection: selection.replacingDates(with: yearToDate)).netCents
        let current = SpendingSummary.calculate(entries: entries,
                                                selection: selection.replacingDates(with: referenceDates)).netCents

        var priorMonth: SpendingComparison?
        var sameElapsed: SpendingComparison?
        if let previous = reference.offset(by: -1) {
            let priorDates = previous.days
            let elapsedDays = referenceDates.upperBound.key % 100
            let lastElapsedDay = min(priorDates.upperBound, previous.firstDay.addingDays(elapsedDays - 1))
            let elapsedDates = priorDates.lowerBound...lastElapsedDay
            priorMonth = comparison(entries: entries, selection: selection, currentDates: referenceDates,
                                    current: current, priorDates: priorDates)
            sameElapsed = comparison(entries: entries, selection: selection, currentDates: referenceDates,
                                      current: current, priorDates: elapsedDates)
        }

        return Self(monthlyAverageCents: average, categoryAverages: categoryAverages,
                    monthCount: months, hasPartialMonth: monthly.contains { $0.period.isPartial },
                    yearToDateCents: yearToDateCents, yearToDateDates: yearToDate,
                    priorMonth: priorMonth, sameElapsedPeriod: sameElapsed)
    }

    private static func comparison(entries: [LedgerEntry], selection: SpendingSelection,
                                   currentDates: ClosedRange<LedgerDay>, current: Decimal,
                                   priorDates: ClosedRange<LedgerDay>) -> SpendingComparison {
        let prior = SpendingSummary.calculate(entries: entries,
                                              selection: selection.replacingDates(with: priorDates)).netCents
        return SpendingComparison(currentDates: currentDates, priorDates: priorDates,
                                  currentCents: current, priorCents: prior)
    }
}
