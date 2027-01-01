import Foundation
import SwiftData

struct TransactionDraft {
    var name = ""
    var amount = ""
    var date = Date()
    var category: Category?
    var notes = ""
    private(set) var kind: TransactionKind = .purchase
    var offsetCategory: Category?
    var linkedPurchaseID: UUID?
    var includedInBudget = true
    var largePurchaseExemptionOverride: Bool?

    var largePurchaseExempt: Bool {
        largePurchaseExemptionOverride ?? LargePurchasePolicy.defaultExemption(name: name, category: category)
    }

    var isLargePurchase: Bool {
        LargePurchasePolicy.isLarge(kind: kind, amountCents: Money.cents(from: amount) ?? 0, exempt: largePurchaseExempt)
    }

    init() {}

    init(transaction: LedgerTransaction) {
        name = transaction.name
        amount = Money.inputText(cents: transaction.amountCents)
        date = LedgerDay(key: transaction.dayKey).date() ?? .now
        category = transaction.category
        notes = transaction.notes
        kind = transaction.kind
        offsetCategory = transaction.offsetCategory
        linkedPurchaseID = transaction.linkedPurchaseID
        includedInBudget = transaction.includedInBudget
        largePurchaseExemptionOverride = transaction.largePurchaseExemptionOverride
    }

    mutating func changeKind(to newKind: TransactionKind) {
        guard kind != newKind else { return }
        kind = newKind
        category = kind == .credit ? .credits : nil
        offsetCategory = nil
        linkedPurchaseID = nil
        includedInBudget = true
        largePurchaseExemptionOverride = nil
    }

    mutating func link(to purchase: LedgerTransaction?) {
        linkedPurchaseID = purchase?.id
        if let purchase { offsetCategory = purchase.category }
    }

    func validated() throws -> ValidatedTransaction {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { throw TransactionValidationError.missingName }
        guard let cents = Money.cents(from: amount) else { throw TransactionValidationError.invalidAmount }
        guard let category, (kind == .credit) == (category == .credits) else {
            throw TransactionValidationError.missingCategory
        }
        guard offsetCategory != .credits else { throw TransactionValidationError.invalidAllocation }
        return ValidatedTransaction(name: trimmedName, amountCents: cents, day: LedgerDay(date),
                                    kind: kind, category: category, notes: notes,
                                    offsetCategory: kind == .credit ? offsetCategory : nil,
                                    linkedPurchaseID: kind == .credit ? linkedPurchaseID : nil,
                                    includedInBudget: includedInBudget,
                                    largePurchaseExemptionOverride: kind == .purchase ? largePurchaseExemptionOverride : nil)
    }
}

struct ValidatedTransaction {
    let name: String
    let amountCents: Int64
    let day: LedgerDay
    let kind: TransactionKind
    let category: Category
    let notes: String
    let offsetCategory: Category?
    let linkedPurchaseID: UUID?
    let includedInBudget: Bool
    let largePurchaseExemptionOverride: Bool?
}

enum TransactionValidationError: LocalizedError {
    case missingName, invalidAmount, missingCategory, invalidAllocation, missingPurchase, changedKind

    var errorDescription: String? {
        switch self {
        case .missingName: "Enter a transaction name."
        case .invalidAmount: "Enter an amount greater than zero with up to two decimal places."
        case .missingCategory: "Choose a category."
        case .invalidAllocation: "Choose a purchase category to offset, or leave the credit unallocated."
        case .missingPurchase: "The linked purchase is no longer available. Choose another purchase or remove the link."
        case .changedKind: "The transaction type cannot be changed while editing."
        }
    }
}

struct LedgerFilter {
    var search = ""
    var category: Category?
    var dateRange: ClosedRange<LedgerDay>?
    var largePurchasesOnly = false

    var hasFilters: Bool { category != nil || dateRange != nil || largePurchasesOnly }

    func matches(_ transaction: LedgerTransaction) -> Bool {
        let term = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return (term.isEmpty || transaction.name.localizedStandardContains(term))
            && (category == nil || transaction.category == category)
            && (dateRange?.contains(LedgerDay(key: transaction.dayKey)) ?? true)
            && (!largePurchasesOnly || transaction.isLargePurchase)
    }
}

enum TransactionLedger {
    @discardableResult
    static func save(_ draft: TransactionDraft, editing transaction: LedgerTransaction? = nil,
                     in context: ModelContext, confirmedAt: Date = .now) throws -> LedgerTransaction {
        let value = try draft.validated()
        if let transaction, transaction.kind != value.kind {
            throw TransactionValidationError.changedKind
        }
        let purchase = try linkedPurchase(value.linkedPurchaseID, in: context)
        let allocation = purchase?.category ?? value.offsetCategory
        let inclusion = value.kind == .purchase ? value.includedInBudget :
            (purchase?.includedInBudget ?? transaction?.includedInBudget ?? true)

        do {
            let saved: LedgerTransaction
            if let transaction {
                if value.kind == .purchase,
                   transaction.category != value.category ||
                    MerchantName.normalize(transaction.name) != MerchantName.normalize(value.name) {
                    transaction.categoryConfirmedAt = confirmedAt
                }
                transaction.name = value.name
                transaction.amountCents = value.amountCents
                transaction.dayKey = value.day.key
                transaction.category = value.category
                transaction.notes = value.notes
                transaction.offsetCategory = allocation
                transaction.linkedPurchaseID = purchase?.id
                transaction.includedInBudget = inclusion
                transaction.largePurchaseExemptionOverride = value.largePurchaseExemptionOverride
                saved = transaction

                if value.kind == .purchase {
                    for credit in try associatedCredits(to: transaction.id, in: context) {
                        credit.offsetCategory = transaction.category
                        credit.includedInBudget = transaction.includedInBudget
                    }
                }
            } else {
                saved = LedgerTransaction(name: value.name, amountCents: value.amountCents,
                                          day: value.day, kind: value.kind, category: value.category,
                                          notes: value.notes, offsetCategory: allocation,
                                          linkedPurchaseID: purchase?.id, includedInBudget: inclusion,
                                          categoryConfirmedAt: value.kind == .purchase ? confirmedAt : nil,
                                          largePurchaseExemptionOverride: value.largePurchaseExemptionOverride)
                context.insert(saved)
            }
            try context.save()
            return saved
        } catch {
            context.rollback()
            throw error
        }
    }

    static func delete(_ transaction: LedgerTransaction, in context: ModelContext) throws {
        do {
            for credit in try associatedCredits(to: transaction.id, in: context) {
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

    private static func linkedPurchase(_ id: UUID?, in context: ModelContext) throws -> LedgerTransaction? {
        guard let id else { return nil }
        let descriptor = FetchDescriptor<LedgerTransaction>(
            predicate: #Predicate { $0.id == id }
        )
        guard let purchase = try context.fetch(descriptor).first, purchase.kind == .purchase else {
            throw TransactionValidationError.missingPurchase
        }
        return purchase
    }

    private static func associatedCredits(to id: UUID, in context: ModelContext) throws -> [LedgerTransaction] {
        let descriptor = FetchDescriptor<LedgerTransaction>(
            predicate: #Predicate { $0.linkedPurchaseID == id }
        )
        return try context.fetch(descriptor)
    }
}
