import Foundation
import SwiftData
import Testing
@testable import ExpenseTrackerIOS

@MainActor
struct ExpenseTrackerIOSTests {
    @Test func exactAmountValidation() {
        #expect(Money.cents(from: "120.05") == 12005)
        #expect(Money.cents(from: "0.01") == 1)
        #expect(Money.cents(from: "15.1") == 1510)
        for input in ["", "0", "-1", "1.001", "1e2", "1.", "99999999999999999999999"] {
            #expect(Money.cents(from: input) == nil)
        }
    }

    @Test func creditAllocationAndPeriodFiltering() {
        let january = LedgerDay(key: 20270101)...LedgerDay(key: 20270131)
        let february = LedgerDay(key: 20270201)...LedgerDay(key: 20270228)
        let entries = [
            LedgerEntry(day: LedgerDay(key: 20270101), amountCents: 20000, kind: .purchase, category: .shopping),
            LedgerEntry(day: LedgerDay(key: 20270102), amountCents: 7500, kind: .credit, category: .credits, offsetCategory: .shopping),
            LedgerEntry(day: LedgerDay(key: 20270103), amountCents: 1001, kind: .credit, category: .credits),
            LedgerEntry(day: LedgerDay(key: 20270104), amountCents: 60000, kind: .purchase, category: .shopping, includedInBudget: false),
            LedgerEntry(day: LedgerDay(key: 20270201), amountCents: 500, kind: .credit, category: .credits, offsetCategory: .shopping)
        ]
        let summary = SpendingSummary.calculate(entries: entries, dates: january)
        #expect(summary.categoryCents[.shopping] == 12500)
        #expect(summary.unallocatedCreditCents == -1001)
        #expect(summary.netCents == 11499)
        #expect(SpendingSummary.calculate(entries: entries, dates: january, includeExcluded: true).netCents == 71499)
        #expect(SpendingSummary.calculate(entries: entries, dates: february).netCents == -500)
    }

    @Test func budgetThresholdsAndRemaining() {
        #expect(BudgetSummary(budgetCents: 530000, netCents: 364000).remainingCents == 166000)
        #expect(BudgetSummary(budgetCents: 530000, netCents: 564000).remainingCents == -34000)
        #expect(BudgetSummary(budgetCents: 10000, netCents: 7999).state == .healthy)
        #expect(BudgetSummary(budgetCents: 10000, netCents: 8000).state == .warning)
        #expect(BudgetSummary(budgetCents: 10000, netCents: 10000).state == .warning)
        #expect(BudgetSummary(budgetCents: 10000, netCents: 10001).state == .exceeded)
        #expect(BudgetSummary(budgetCents: 10000, netCents: -500).progress == 0)
        #expect(BudgetSummary(budgetCents: 0, netCents: 0).utilization == nil)
    }

    @Test func establishedBudgetHistorySurvivesEarlierEdit() {
        let december = LedgerMonth(key: 202612)
        let january = LedgerMonth(key: 202701)
        let february = LedgerMonth(key: 202702)
        var history = BudgetHistory.fillingMissingMonths(in: [december: 530000], through: january)
        history[december] = 400000
        history = BudgetHistory.fillingMissingMonths(in: history, through: february)
        #expect(history[december] == 400000)
        #expect(history[january] == 530000)
        #expect(history[february] == 530000)
    }

    @Test func versionedStoreRoundTrip() throws {
        let container = try LedgerStore.makeContainer(inMemory: true)
        let context = ModelContext(container)
        #expect(try context.fetchCount(FetchDescriptor<LedgerTransaction>()) == 0)
        let purchase = LedgerTransaction(name: "Test purchase", amountCents: 20000,
                                         day: LedgerDay(key: 20270101), kind: .purchase, category: .shopping)
        context.insert(purchase)
        context.insert(MonthlyBudget(month: LedgerMonth(key: 202701), amountCents: 530000))
        try context.save()
        let fresh = ModelContext(container)
        let saved = try #require(fresh.fetch(FetchDescriptor<LedgerTransaction>()).first)
        #expect(saved.id == purchase.id)
        #expect(saved.entry.signedCents == 20000)
        #expect(try fresh.fetch(FetchDescriptor<MonthlyBudget>()).first?.amountCents == 530000)
    }
    @Test func persistedLedgerReopens() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "Ledger.store")
        let id = UUID()
        do {
            let container = try LedgerStore.makeContainer(storeURL: url)
            let context = ModelContext(container)
            context.insert(LedgerTransaction(name: "Credit", amountCents: 7500,
                                             day: LedgerDay(key: 20270201), kind: .credit,
                                             category: .credits, offsetCategory: .shopping, id: id))
            context.insert(MonthlyBudget(month: LedgerMonth(key: 202702), amountCents: 530000))
            try context.save()
        }
        let reopened = try LedgerStore.makeContainer(storeURL: url)
        let context = ModelContext(reopened)
        let transaction = try #require(context.fetch(FetchDescriptor<LedgerTransaction>()).first)
        #expect(transaction.id == id)
        #expect(transaction.entry.signedCents == -7500)
        #expect(transaction.offsetCategory == .shopping)
        #expect(try context.fetch(FetchDescriptor<MonthlyBudget>()).first?.amountCents == 530000)
    }

    @Test func calendarDayMatchesLocalDate() {
        let date = Date(timeIntervalSince1970: 1798763400)
        let west = LedgerDay(date, timeZone: TimeZone(secondsFromGMT: -8 * 3600)!)
        let east = LedgerDay(date, timeZone: TimeZone(secondsFromGMT: 8 * 3600)!)
        #expect(west.key == 20261231)
        #expect(east.key == 20270101)
    }

    @Test func transactionEntryEditAndFilter() throws {
        let container = try LedgerStore.makeContainer(inMemory: true)
        let context = ModelContext(container)
        let day = LedgerDay(key: 20270105)
        var draft = TransactionDraft()
        #expect(throws: TransactionValidationError.self) { try TransactionLedger.save(draft, in: context) }
        draft.name = "Coffee"
        draft.amount = "4.257"
        draft.category = .food
        #expect(throws: TransactionValidationError.self) { try TransactionLedger.save(draft, in: context) }
        #expect(try context.fetchCount(FetchDescriptor<LedgerTransaction>()) == 0)
        draft.amount = "4.25"
        draft.date = try #require(day.date())
        draft.notes = "With a friend"
        let coffee = try TransactionLedger.save(draft, in: context)
        let firstID = coffee.id
        draft.name = "Coffee beans"
        draft.category = .shopping
        let beans = try TransactionLedger.save(draft, in: context)
        #expect(beans.id != firstID)
        #expect(try context.fetchCount(FetchDescriptor<LedgerTransaction>()) == 2)
        let range = LedgerDay(key: 20270101)...LedgerDay(key: 20270131)
        let filtered = LedgerFilter(search: "COFFEE", category: .food, dateRange: range)
        #expect(filtered.matches(coffee))
        #expect(!filtered.matches(beans))
        #expect(LedgerFilter(search: "beans").matches(beans))
        #expect(LedgerFilter().matches(beans))
        #expect(coffee.notes == "With a friend")
        #expect(coffee.dayKey == 20270105)

        var edited = TransactionDraft(transaction: coffee)
        #expect(edited.amount == "4.25")
        edited.amount = "6.00"
        edited.category = .shopping
        edited.date = try #require(LedgerDay(key: 20270201).date())
        let validEdit = edited
        edited.amount = "0"
        #expect(throws: TransactionValidationError.self) {
            try TransactionLedger.save(edited, editing: coffee, in: context)
        }
        #expect(coffee.amountCents == 425)
        edited = validEdit
        try TransactionLedger.save(edited, editing: coffee, in: context)
        #expect(coffee.id == firstID)
        #expect(coffee.amountCents == 600)
        #expect(coffee.dayKey == 20270201)
        #expect(coffee.category == .shopping)
        #expect(!filtered.matches(coffee))
        #expect(SpendingSummary.calculate(entries: [coffee.entry, beans.entry], dates: range).netCents == 425)
        try TransactionLedger.delete(coffee, in: context)
        #expect(try context.fetchCount(FetchDescriptor<LedgerTransaction>()) == 1)
    }

    @Test func deletingPurchaseRetainsLinkedCreditAllocation() throws {
        let container = try LedgerStore.makeContainer(inMemory: true)
        let context = ModelContext(container)
        let day = LedgerDay(key: 20270105)
        let purchase = LedgerTransaction(name: "Purchase", amountCents: 20000, day: day,
                                         kind: .purchase, category: .shopping)
        let credit = LedgerTransaction(name: "Refund", amountCents: 7500, day: day, kind: .credit,
                                       category: .credits, linkedPurchaseID: purchase.id)
        context.insert(purchase)
        context.insert(credit)
        try context.save()
        try TransactionLedger.delete(purchase, in: context)
        let remaining = try context.fetch(FetchDescriptor<LedgerTransaction>())
        #expect(remaining.count == 1)
        #expect(remaining.first?.id == credit.id)
        #expect(remaining.first?.linkedPurchaseID == nil)
        #expect(remaining.first?.offsetCategory == .shopping)
        #expect(remaining.first?.entry.signedCents == -7500)
    }
}
