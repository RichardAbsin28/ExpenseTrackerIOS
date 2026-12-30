import Foundation
import SwiftData

enum BudgetLedgerError: LocalizedError {
    case invalidAmount

    var errorDescription: String? { "Enter a budget greater than zero with up to two decimal places." }
}

enum BudgetLedger {
    /// Establish inherited budgets through the viewed month and every elapsed calendar month.
    static func establish(through month: LedgerMonth, in context: ModelContext) throws {
        let existing = try context.fetch(FetchDescriptor<MonthlyBudget>())
        let amounts = Dictionary(uniqueKeysWithValues: existing.map { (LedgerMonth(key: $0.monthKey), $0.amountCents) })
        let horizon = max(month, amounts.keys.max() ?? month)
        let established = BudgetHistory.fillingMissingMonths(in: amounts, through: horizon)
        try persist(established, existing: existing, in: context)
    }

    /// Freeze previously effective values before changing a month, then establish any new defaults.
    static func setBudget(amountCents: Int64, for month: LedgerMonth,
                          currentMonth: LedgerMonth, in context: ModelContext) throws {
        guard amountCents > 0 else { throw BudgetLedgerError.invalidAmount }
        let existing = try context.fetch(FetchDescriptor<MonthlyBudget>())
        let amounts = Dictionary(uniqueKeysWithValues: existing.map { (LedgerMonth(key: $0.monthKey), $0.amountCents) })
        let horizon = max(currentMonth, month, amounts.keys.max() ?? month)
        var established = BudgetHistory.fillingMissingMonths(in: amounts, through: horizon)
        established[month] = amountCents
        established = BudgetHistory.fillingMissingMonths(in: established, through: horizon)
        try persist(established, existing: existing, in: context)
    }

    private static func persist(_ amounts: [LedgerMonth: Int64], existing: [MonthlyBudget],
                                in context: ModelContext) throws {
        let byMonth = Dictionary(uniqueKeysWithValues: existing.map { (LedgerMonth(key: $0.monthKey), $0) })
        do {
            for (month, amount) in amounts {
                if let budget = byMonth[month] {
                    if budget.amountCents != amount { budget.amountCents = amount }
                } else {
                    context.insert(MonthlyBudget(month: month, amountCents: amount))
                }
            }
            if context.hasChanges { try context.save() }
        } catch {
            context.rollback()
            throw error
        }
    }
}
