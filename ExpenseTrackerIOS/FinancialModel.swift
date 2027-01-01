import Foundation

enum Category: String, CaseIterable, Codable {
    case rentUtilities = "Rent & Utilities"
    case food = "Food"
    case shopping = "Shopping"
    case subscriptions = "Subscriptions"
    case travel = "Travel & Adventures"
    case credits = "Credits"
}

enum TransactionKind: String, Codable {
    case purchase, credit
}

/// Store the selected local calendar day, independent of subsequent time-zone changes.
struct LedgerDay: Codable, Hashable, Comparable {
    let key: Int

    init(_ date: Date, timeZone: TimeZone = .current) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        key = parts.year! * 10000 + parts.month! * 100 + parts.day!
    }

    init(key: Int) {
        self.key = key
    }

    var month: LedgerMonth { LedgerMonth(key: key / 100) }

    func date(timeZone: TimeZone = .current) -> Date? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.date(from: DateComponents(year: key / 10000, month: key / 100 % 100,
                                                  day: key % 100, hour: 12))
    }

    static func < (lhs: Self, rhs: Self) -> Bool { lhs.key < rhs.key }
}

struct LedgerMonth: Codable, Hashable, Comparable {
    let key: Int

    var next: Self {
        let year = key / 100
        let month = key % 100
        return Self(key: month == 12 ? (year + 1) * 100 + 1 : key + 1)
    }

    var previous: Self {
        let year = key / 100
        let month = key % 100
        return Self(key: month == 1 ? (year - 1) * 100 + 12 : key - 1)
    }

    var firstDay: LedgerDay { LedgerDay(key: key * 100 + 1) }

    var days: ClosedRange<LedgerDay> {
        let calendar = Calendar(identifier: .gregorian)
        let dayCount = calendar.range(of: .day, in: .month, for: firstDay.date()!)!.count
        return firstDay...LedgerDay(key: key * 100 + dayCount)
    }

    var title: String {
        firstDay.date()!.formatted(.dateTime.month(.wide).year())
    }

    static func < (lhs: Self, rhs: Self) -> Bool { lhs.key < rhs.key }
}

enum Money {
    static func inputText(cents: Int64) -> String {
        let fraction = String(cents % 100)
        return "\(cents / 100).\(fraction.count == 1 ? "0" + fraction : fraction)"
    }

    static func display(cents: Decimal) -> String {
        (cents / 100).formatted(.currency(code: "USD"))
    }

    /// Accept positive USD input with at most two fractional digits.
    static func cents(from input: String) -> Int64? {
        let parts = input.trimmingCharacters(in: .whitespacesAndNewlines)
            .split(separator: ".", omittingEmptySubsequences: false)
        guard (1...2).contains(parts.count),
              parts.allSatisfy({ $0.utf8.allSatisfy { (48...57).contains($0) } }),
              let dollars = Int64(parts[0]) else { return nil }
        let fraction = parts.count == 2 ? String(parts[1]) : ""
        guard fraction.count <= 2, parts.count == 1 || !fraction.isEmpty else { return nil }
        let fractionalCents = Int64(fraction.padding(toLength: 2, withPad: "0", startingAt: 0)) ?? 0
        let (wholeCents, multiplyOverflow) = dollars.multipliedReportingOverflow(by: 100)
        let (total, addOverflow) = wholeCents.addingReportingOverflow(fractionalCents)
        return !multiplyOverflow && !addOverflow && total > 0 ? total : nil
    }
}

enum LargePurchasePolicy {
    static let thresholdCents: Int64 = 50000

    static func defaultExemption(name: String, category: Category?) -> Bool {
        category == .rentUtilities && MerchantName.normalize(name).split(separator: " ").contains("rent")
    }

    static func isLarge(kind: TransactionKind, amountCents: Int64, exempt: Bool) -> Bool {
        kind == .purchase && amountCents > thresholdCents && !exempt
    }
}

struct LedgerEntry {
    let day: LedgerDay
    let amountCents: Int64
    let kind: TransactionKind
    let category: Category
    var offsetCategory: Category? = nil
    var includedInBudget = true

    var signedCents: Decimal {
        kind == .credit ? -Decimal(amountCents) : Decimal(amountCents)
    }

    /// Allocated credits participate in the spending category they offset.
    /// The Credits category in analytics represents unallocated credits.
    var spendingCategory: Category {
        kind == .credit ? (offsetCategory ?? .credits) : category
    }
}

struct SpendingSummary {
    private(set) var categoryCents: [Category: Decimal] = [:]
    private(set) var unallocatedCreditCents: Decimal = 0

    var netCents: Decimal {
        categoryCents.values.reduce(unallocatedCreditCents, +)
    }

    static func calculate(
        entries: [LedgerEntry],
        dates: ClosedRange<LedgerDay>,
        includeExcluded: Bool = false
    ) -> Self {
        calculate(entries: entries, selection: SpendingSelection(dates: dates, includeExcluded: includeExcluded))
    }

    static func calculate(entries: [LedgerEntry], selection: SpendingSelection) -> Self {
        var result = Self()
        for entry in entries where selection.matches(entry) {
            if entry.spendingCategory == .credits {
                result.unallocatedCreditCents += entry.signedCents
            } else {
                result.categoryCents[entry.spendingCategory, default: 0] += entry.signedCents
            }
        }
        return result
    }

    func amount(for category: Category) -> Decimal {
        category == .credits ? unallocatedCreditCents : categoryCents[category, default: 0]
    }
}

enum BudgetState: Equatable {
    case unconfigured, healthy, warning, exceeded
}

struct BudgetSummary {
    let budgetCents: Int64?
    let netCents: Decimal

    var remainingCents: Decimal? {
        guard let budgetCents, budgetCents > 0 else { return nil }
        return Decimal(budgetCents) - netCents
    }

    var utilization: Decimal? {
        guard let budgetCents, budgetCents > 0 else { return nil }
        return netCents / Decimal(budgetCents)
    }

    var progress: Double {
        guard let utilization else { return 0 }
        return min(1, max(0, NSDecimalNumber(decimal: utilization).doubleValue))
    }

    var state: BudgetState {
        guard let budgetCents, budgetCents > 0 else { return .unconfigured }
        if netCents > Decimal(budgetCents) { return .exceeded }
        if netCents * 5 >= Decimal(budgetCents) * 4 { return .warning }
        return .healthy
    }
}

/// Materialize every elapsed month once so later edits preserve established history.
enum BudgetHistory {
    static func fillingMissingMonths(
        in established: [LedgerMonth: Int64],
        through lastMonth: LedgerMonth
    ) -> [LedgerMonth: Int64] {
        guard var month = established.keys.min(), month <= lastMonth else { return established }
        var result = established
        var preceding = established[month]!
        while month <= lastMonth {
            if let amount = result[month] {
                preceding = amount
            } else {
                result[month] = preceding
            }
            month = month.next
        }
        return result
    }
}
