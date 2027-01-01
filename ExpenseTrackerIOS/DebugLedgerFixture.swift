#if DEBUG
import Foundation
import SwiftData

/// Synthetic data for an explicitly isolated UI-test session.
enum DebugLedgerFixture {
    static func seedRepresentativeYear(in container: ModelContainer) throws {
        let context = ModelContext(container)
        let today = LedgerDay(.now)
        let calendar = Calendar(identifier: .gregorian)
        let monthStart = today.month.firstDay.date()!
        let categories: [Category] = [.food, .shopping, .travel]
        let amounts: [Int64] = [425, 1599, 2400]
        for dayOffset in 1...365 {
            guard let date = calendar.date(byAdding: .day, value: -dayOffset, to: monthStart) else { continue }
            for (index, category) in categories.enumerated() {
                context.insert(LedgerTransaction(
                    name: "Fixture \(category.rawValue) \(dayOffset)",
                    amountCents: amounts[index],
                    day: LedgerDay(date),
                    kind: .purchase,
                    category: category
                ))
            }
        }
        context.insert(LedgerTransaction(name: "Integration purchase", amountCents: 564000,
                                         day: today, kind: .purchase, category: .shopping))
        context.insert(MonthlyBudget(month: today.month, amountCents: 530000))
        try context.save()
    }


    static func seedAnalytics(in container: ModelContainer) throws {
        let context = ModelContext(container)
        let today = LedgerDay(.now)
        let month = today.month
        let prior = month.previous
        let older = prior.previous.previous
        let shoppingDay = min(today, month.firstDay.addingDays(9))

        let food = LedgerTransaction(name: "Analytics Food", amountCents: 20000,
                                     day: month.firstDay, kind: .purchase, category: .food)
        context.insert(food)
        context.insert(LedgerTransaction(name: "Analytics benefit", amountCents: 7500,
                                         day: month.firstDay, kind: .credit, category: .credits,
                                         offsetCategory: .food, linkedPurchaseID: food.id))
        context.insert(LedgerTransaction(name: "Analytics Shopping", amountCents: 30000,
                                         day: shoppingDay, kind: .purchase, category: .shopping))
        context.insert(LedgerTransaction(name: "Analytics Travel", amountCents: 5000,
                                         day: today, kind: .purchase, category: .travel))
        context.insert(LedgerTransaction(name: "Analytics travel credit", amountCents: 8000,
                                         day: today, kind: .credit, category: .credits, offsetCategory: .travel))
        context.insert(LedgerTransaction(name: "Analytics unallocated", amountCents: 2500,
                                         day: today, kind: .credit, category: .credits))
        context.insert(LedgerTransaction(name: "Prior Food", amountCents: 8000,
                                         day: prior.firstDay, kind: .purchase, category: .food))
        context.insert(LedgerTransaction(name: "Prior food credit", amountCents: 1000,
                                         day: prior.firstDay, kind: .credit, category: .credits, offsetCategory: .food))
        context.insert(LedgerTransaction(name: "Prior Shopping", amountCents: 2000,
                                         day: prior.days.upperBound, kind: .purchase, category: .shopping))
        context.insert(LedgerTransaction(name: "Older Food", amountCents: 6000,
                                         day: older.firstDay, kind: .purchase, category: .food))
        context.insert(LedgerTransaction(name: "Older Shopping", amountCents: 4000,
                                         day: older.firstDay, kind: .purchase, category: .shopping))
        context.insert(MonthlyBudget(month: month, amountCents: 530000))
        try context.save()
    }
}
#endif
