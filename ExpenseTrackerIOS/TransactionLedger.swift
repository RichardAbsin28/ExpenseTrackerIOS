import Foundation
import SwiftData

struct TransactionDraft {
    var name = ""
    var amount = ""
    var date = Date()
    var category: Category?
    var notes = ""
    var kind: TransactionKind = .purchase

    init() {}

    init(transaction: LedgerTransaction) {
        name = transaction.name
        amount = Money.inputText(cents: transaction.amountCents)
        date = LedgerDay(key: transaction.dayKey).date() ?? .now
        category = transaction.category
        notes = transaction.notes
        kind = transaction.kind
    }

    func validated() throws -> ValidatedTransaction {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { throw TransactionValidationError.missingName }
        guard let cents = Money.cents(from: amount) else { throw TransactionValidationError.invalidAmount }
        guard let category, (kind == .credit) == (category == .credits) else {
            throw TransactionValidationError.missingCategory
        }
        return ValidatedTransaction(name: trimmedName, amountCents: cents, day: LedgerDay(date),
                                    kind: kind, category: category, notes: notes)
    }
}

struct ValidatedTransaction {
    let name: String
    let amountCents: Int64
    let day: LedgerDay
    let kind: TransactionKind
    let category: Category
    let notes: String
}

enum TransactionValidationError: LocalizedError {
    case missingName, invalidAmount, missingCategory

    var errorDescription: String? {
        switch self {
        case .missingName: "Enter a transaction name."
        case .invalidAmount: "Enter an amount greater than zero with up to two decimal places."
        case .missingCategory: "Choose a category."
        }
    }
}

struct LedgerFilter {
    var search = ""
    var category: Category?
    var dateRange: ClosedRange<LedgerDay>?

    var hasFilters: Bool { category != nil || dateRange != nil }

    func matches(_ transaction: LedgerTransaction) -> Bool {
        let term = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return (term.isEmpty || transaction.name.localizedStandardContains(term))
            && (category == nil || transaction.category == category)
            && (dateRange?.contains(LedgerDay(key: transaction.dayKey)) ?? true)
    }
}

enum TransactionLedger {
    @discardableResult
    static func save(_ draft: TransactionDraft, editing transaction: LedgerTransaction? = nil,
                     in context: ModelContext) throws -> LedgerTransaction {
        let value = try draft.validated()
        let saved: LedgerTransaction
        if let transaction {
            transaction.name = value.name
            transaction.amountCents = value.amountCents
            transaction.dayKey = value.day.key
            transaction.category = value.category
            transaction.notes = value.notes
            saved = transaction
        } else {
            saved = LedgerTransaction(name: value.name, amountCents: value.amountCents,
                                      day: value.day, kind: value.kind,
                                      category: value.category, notes: value.notes)
            context.insert(saved)
        }
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        return saved
    }

    static func delete(_ transaction: LedgerTransaction, in context: ModelContext) throws {
        let id = transaction.id
        do {
            let descriptor = FetchDescriptor<LedgerTransaction>(
                predicate: #Predicate { $0.linkedPurchaseID == id }
            )
            for credit in try context.fetch(descriptor) {
                if credit.offsetCategory == nil {
                    credit.offsetCategory = transaction.category
                }
                credit.linkedPurchaseID = nil
            }
            context.delete(transaction)
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
