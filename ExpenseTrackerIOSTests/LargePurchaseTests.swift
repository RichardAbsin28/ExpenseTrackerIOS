import Foundation
import SwiftData
import Testing
@testable import ExpenseTrackerIOS

@MainActor
struct LargePurchaseTests {
    @Test func classificationUsesGrossAndExplicitExemptions() throws {
        let container = try LedgerStore.makeContainer(inMemory: true)
        let context = ModelContext(container)
        var draft = TransactionDraft()
        draft.name = "Coat"
        draft.category = .shopping
        draft.amount = "500"
        #expect(!draft.isLargePurchase)
        draft.amount = "500.01"
        #expect(draft.isLargePurchase)
        draft.amount = "550"
        let purchase = try TransactionLedger.save(draft, in: context)
        #expect(purchase.isLargePurchase)
        #expect(purchase.includedInBudget)
        var credit = TransactionDraft()
        credit.changeKind(to: .credit)
        credit.name = "Benefit"
        credit.amount = "75"
        credit.link(to: purchase)
        let savedCredit = try TransactionLedger.save(credit, in: context)
        #expect(!savedCredit.isLargePurchase)
        #expect(purchase.isLargePurchase)
        draft.amount = "650"
        let shopping = try TransactionLedger.save(draft, in: context)
        #expect(shopping.includedInBudget)
        #expect(shopping.isLargePurchase)
        draft.name = "Monthly Rent"
        draft.category = .rentUtilities
        draft.amount = "2000"
        let rent = try TransactionLedger.save(draft, in: context)
        #expect(rent.largePurchaseExempt)
        #expect(!rent.isLargePurchase)
        draft.name = "Electricity"
        let utility = try TransactionLedger.save(draft, in: context)
        #expect(utility.isLargePurchase)
        draft.name = "Recurring lessons"
        draft.category = .subscriptions
        draft.largePurchaseExemptionOverride = true
        let exempt = try TransactionLedger.save(draft, in: context)
        #expect(exempt.largePurchaseExempt)
        #expect(!exempt.isLargePurchase)
        let filter = LedgerFilter(largePurchasesOnly: true)
        #expect(filter.matches(purchase))
        #expect(!filter.matches(rent))
        #expect(!filter.matches(savedCredit))
    }

    @Test func exclusionEditsPropagateToLinkedCreditAndCombinedTotals() throws {
        let container = try LedgerStore.makeContainer(inMemory: true)
        let context = ModelContext(container)
        let month = LedgerMonth(key: 202701)
        var draft = TransactionDraft()
        draft.name = "Ring"
        draft.amount = "6000"
        draft.date = try #require(month.firstDay.date())
        draft.category = .shopping
        draft.includedInBudget = false
        let ring = try TransactionLedger.save(draft, in: context)
        var credit = TransactionDraft()
        credit.changeKind(to: .credit)
        credit.name = "Ring benefit"
        credit.amount = "75"
        credit.date = draft.date
        credit.link(to: ring)
        let benefit = try TransactionLedger.save(credit, in: context)
        var foodDraft = TransactionDraft()
        foodDraft.name = "Dinner"
        foodDraft.amount = "120"
        foodDraft.category = .food
        foodDraft.date = draft.date
        let food = try TransactionLedger.save(foodDraft, in: context)
        let records = [ring, benefit, food]
        #expect(SpendingSummary.calculate(entries: records.map(\.entry), dates: month.days).netCents == 12000)
        #expect(SpendingSummary.calculate(entries: records.map(\.entry), dates: month.days, includeExcluded: true).netCents == 604500)
        #expect(!benefit.includedInBudget)
        #expect(!ring.includedInBudget)
        var edit = TransactionDraft(transaction: ring)
        edit.includedInBudget = true
        try TransactionLedger.save(edit, editing: ring, in: context)
        #expect(benefit.includedInBudget)
        #expect(SpendingSummary.calculate(entries: records.map(\.entry), dates: month.days).netCents == 604500)
        #expect(try context.fetchCount(FetchDescriptor<LedgerTransaction>()) == 3)
        edit.includedInBudget = false
        edit.largePurchaseExemptionOverride = true
        try TransactionLedger.save(edit, editing: ring, in: context)
        #expect(!ring.isLargePurchase)
        #expect(!ring.includedInBudget)
        #expect(!benefit.includedInBudget)
    }

    @Test func populatedV2StoreMigratesAndRetainsHistory() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "Ledger.store")
        let month = LedgerMonth(key: 202701)
        let purchaseID = UUID()
        let timestamp = Date(timeIntervalSince1970: 1000)
        do {
            let schema = Schema(versionedSchema: LedgerSchemaV2.self)
            let config = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
            let old = try ModelContainer(for: schema, configurations: [config])
            let context = ModelContext(old)
            context.insert(LedgerSchemaV2.Transaction(name: "Monthly rent", amountCents: 200000, day: month.firstDay,
                                                      kind: .purchase, category: .rentUtilities, includedInBudget: false,
                                                      id: purchaseID, categoryConfirmedAt: timestamp))
            context.insert(LedgerSchemaV2.Transaction(name: "Credit", amountCents: 7500, day: month.firstDay,
                                                      kind: .credit, category: .credits, offsetCategory: .rentUtilities,
                                                      linkedPurchaseID: purchaseID, includedInBudget: false))
            context.insert(MonthlyBudget(month: month, amountCents: 530000))
            try context.save()
        }
        let migrated = try LedgerStore.makeContainer(storeURL: url)
        let context = ModelContext(migrated)
        let records = try context.fetch(FetchDescriptor<LedgerTransaction>())
        let purchase = try #require(records.first { $0.id == purchaseID })
        let credit = try #require(records.first { $0.kind == .credit })
        #expect(purchase.categoryConfirmedAt == timestamp)
        #expect(purchase.largePurchaseExemptionOverride == nil)
        #expect(purchase.largePurchaseExempt)
        #expect(!purchase.includedInBudget)
        #expect(credit.linkedPurchaseID == purchaseID)
        #expect(!credit.includedInBudget)
        #expect(try context.fetch(FetchDescriptor<MonthlyBudget>()).first?.amountCents == 530000)
    }
}
