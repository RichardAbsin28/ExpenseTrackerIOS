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
}
#endif
