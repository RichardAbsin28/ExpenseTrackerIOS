import Foundation
import SwiftData
import Testing
@testable import ExpenseTrackerIOS

@MainActor
struct CategorySuggestionTests {
    @Test func normalizedMerchantNamesAndKnownSeeds() {
        let cases: [(String, ExpenseTrackerIOS.Category)] = [
            ("  TST* STARBUCKS   #123 ", .food),
            ("SQ * Philz Coffee", .food),
            ("Nike", .shopping),
            ("LULULEMON", .shopping),
            ("PAYPAL* Under Armour", .shopping),
            ("Netflix", .subscriptions),
            ("Spotify", .subscriptions),
            ("Uber Trip", .travel),
            ("Uber Eats", .food),
            ("Uber Eats Chipotle", .food),
            ("Mendocino Farms", .food),
            ("Daiso Japantown", .shopping),
            ("Preply", .subscriptions),
            ("Hyatt Regency", .travel),
            ("Amazon Prime", .subscriptions),
            ("Amazon", .shopping),
            ("Costco Executive", .subscriptions),
            ("Costco Gas", .travel),
            ("Costco", .shopping),
            ("Disney+", .subscriptions),
            ("Trader Joe’s", .food)
        ]
        for (name, expected) in cases {
            #expect(CategorySuggestions.suggest(for: name, history: []) == CategorySuggestion(category: expected, source: .merchant))
        }
        #expect(MerchantName.normalize("  POS PURCHASE  Starbucks  ") == "starbucks")
        #expect(MerchantName.normalize("SQ * CAFÉ   CENTRAL") == "cafe central")
        #expect(MerchantName.normalize("PAYPAL*Trader Joe’s") == "trader joes")
    }

    @Test func keywordRulesUseWordBoundariesAndSpecificPrecedence() {
        #expect(CategorySuggestions.suggest(for: "Local coffee stand", history: []) == CategorySuggestion(category: .food, source: .keyword))
        #expect(CategorySuggestions.suggest(for: "Green tea shop", history: [])?.category == .food)
        #expect(CategorySuggestions.suggest(for: "Coffee table", history: [])?.category == .shopping)
        #expect(CategorySuggestions.suggest(for: "Monthly coffee subscription", history: [])?.category == .subscriptions)
        #expect(CategorySuggestions.suggest(for: "Water bill", history: [])?.category == .rentUtilities)
        #expect(CategorySuggestions.suggest(for: "Airport hotel", history: [])?.category == .travel)
        #expect(CategorySuggestions.suggest(for: "Steam", history: [])?.category == .shopping)
        #expect(CategorySuggestions.suggest(for: "Team meetup", history: []) == nil)
        #expect(CategorySuggestions.suggest(for: "Unknown merchant Qzxv", history: []) == nil)
        #expect(CategorySuggestions.suggest(for: "   ", history: []) == nil)
    }

    @Test func personalFrequencyOverridesSeedsAndKeywordsAndBreaksTiesByConfirmation() {
        let shoppingOld = MerchantConfirmation(name: "SQ* Starbucks", category: .shopping,
                                                confirmedAt: Date(timeIntervalSince1970: 100), dayKey: 20270103)
        let shoppingNew = MerchantConfirmation(name: "Starbucks", category: .shopping,
                                                confirmedAt: Date(timeIntervalSince1970: 200), dayKey: 20270102)
        let foodLatest = MerchantConfirmation(name: "STARBUCKS", category: .food,
                                              confirmedAt: Date(timeIntervalSince1970: 300), dayKey: 20270101)
        #expect(CategorySuggestions.suggest(for: "TST* Starbucks", history: [shoppingOld, shoppingNew, foodLatest])
                == CategorySuggestion(category: .shopping, source: .history))
        #expect(CategorySuggestions.suggest(for: "TST* Starbucks", history: [shoppingNew, foodLatest])
                == CategorySuggestion(category: .food, source: .history))
        let backdatedCorrection = MerchantConfirmation(name: "Local coffee shop", category: .shopping,
                                                        confirmedAt: Date(timeIntervalSince1970: 400), dayKey: 20261201)
        let older = MerchantConfirmation(name: "Local coffee shop", category: .food,
                                          confirmedAt: Date(timeIntervalSince1970: 350), dayKey: 20270101)
        #expect(CategorySuggestions.suggest(for: "local coffee shop", history: [older, backdatedCorrection])
                == CategorySuggestion(category: .shopping, source: .history))
        let credit = MerchantConfirmation(name: "Starbucks", category: .credits,
                                          confirmedAt: Date(timeIntervalSince1970: 500), dayKey: 20270101)
        #expect(CategorySuggestions.suggest(for: "Starbucks", history: [credit])
                == CategorySuggestion(category: .food, source: .merchant))
    }

    @Test func curatedCatalogContainsGenericNonConflictingMappings() {
        #expect(!MerchantCatalog.workbook.isEmpty)
        #expect(MerchantCatalog.workbook[.food]?.contains("Mendocino Farms") == true)
        #expect(MerchantCatalog.workbook[.shopping]?.contains("Sephora") == true)
        #expect(MerchantCatalog.workbook[.subscriptions]?.contains("ClassPass") == true)
        #expect(MerchantCatalog.workbook[.travel]?.contains("Alilaguna") == true)

        var assignments: [String: ExpenseTrackerIOS.Category] = [:]
        for (category, names) in MerchantCatalog.workbook.merging(MerchantCatalog.common, uniquingKeysWith: +) {
            #expect(category != .credits)
            for name in names {
                #expect(name.range(of: #"\$\d|\b20\d{2}\b|\d{1,2}/\d{1,2}"#, options: .regularExpression) == nil)
                let key = MerchantName.normalize(name)
                #expect(!key.isEmpty)
                if let previous = assignments[key] {
                    #expect(previous == category)
                }
                assignments[key] = category
            }
        }
    }

    @Test func savedHistoryCorrectsExistingVotesAndPersistsAcrossReopen() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "Ledger.store")
        let id: UUID
        do {
            let container = try LedgerStore.makeContainer(storeURL: url)
            let context = ModelContext(container)
            var draft = TransactionDraft()
            draft.name = "Starbucks"
            draft.amount = "4.25"
            draft.category = .food
            draft.date = try #require(LedgerDay(key: 20270110).date())
            let first = try TransactionLedger.save(draft, in: context,
                                                   confirmedAt: Date(timeIntervalSince1970: 100))
            id = first.id
            draft.name = "TST* STARBUCKS"
            draft.category = .shopping
            draft.date = try #require(LedgerDay(key: 20261201).date())
            let second = try TransactionLedger.save(draft, in: context,
                                                    confirmedAt: Date(timeIntervalSince1970: 200))
            var another = draft
            another.name = "SQ * Starbucks"
            another.category = .food
            _ = try TransactionLedger.save(another, in: context, confirmedAt: Date(timeIntervalSince1970: 300))
            #expect(CategorySuggestions.suggest(for: "Starbucks", history: [first, second].compactMap(\.merchantConfirmation))?.category == .shopping)

            var corrected = TransactionDraft(transaction: first)
            corrected.category = .shopping
            try TransactionLedger.save(corrected, editing: first, in: context,
                                       confirmedAt: Date(timeIntervalSince1970: 400))
            #expect(first.categoryConfirmedAt == Date(timeIntervalSince1970: 400))
            corrected.amount = "5.00"
            try TransactionLedger.save(corrected, editing: first, in: context,
                                       confirmedAt: Date(timeIntervalSince1970: 500))
            #expect(first.categoryConfirmedAt == Date(timeIntervalSince1970: 400))

            var credit = TransactionDraft()
            credit.changeKind(to: .credit)
            credit.name = "Starbucks"
            credit.amount = "1.00"
            let savedCredit = try TransactionLedger.save(credit, in: context)
            #expect(savedCredit.merchantConfirmation == nil)
        }
        let reopened = try LedgerStore.makeContainer(storeURL: url)
        let context = ModelContext(reopened)
        let records = try context.fetch(FetchDescriptor<LedgerTransaction>())
        #expect(records.count == 4)
        #expect(records.compactMap(\.merchantConfirmation).count == 3)
        #expect(CategorySuggestions.suggest(for: "starbucks", history: records.compactMap(\.merchantConfirmation))
                == CategorySuggestion(category: .shopping, source: .history))
        let corrected = try #require(records.first { $0.id == id })
        #expect(corrected.name == "Starbucks")
        #expect(corrected.category == .shopping)
        try TransactionLedger.delete(corrected, in: context)
        let remaining = try context.fetch(FetchDescriptor<LedgerTransaction>())
        #expect(CategorySuggestions.suggest(for: "starbucks", history: remaining.compactMap(\.merchantConfirmation))
                == CategorySuggestion(category: .food, source: .history))
    }

    @Test func populatedM1StoreMigratesWithoutLosingTransactionsBudgetsOrLinks() throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "Ledger.store")
        let purchaseID = UUID()
        let creditID = UUID()
        let month = LedgerMonth(key: 202701)
        do {
            let schema = Schema(versionedSchema: LedgerSchemaV1.self)
            let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
            let old = try ModelContainer(for: schema, configurations: [configuration])
            let context = ModelContext(old)
            context.insert(LedgerSchemaV1.Transaction(name: "Starbucks", amountCents: 20000,
                                                      day: month.firstDay, kind: .purchase, category: .shopping,
                                                      notes: "Retain this note", includedInBudget: false, id: purchaseID))
            context.insert(LedgerSchemaV1.Transaction(name: "Benefit", amountCents: 7500,
                                                      day: month.firstDay, kind: .credit, category: .credits,
                                                      offsetCategory: .shopping, linkedPurchaseID: purchaseID,
                                                      includedInBudget: false, id: creditID))
            context.insert(LedgerSchemaV1.Transaction(name: "Starbucks", amountCents: 425,
                                                      day: LedgerDay(key: 20270103), kind: .purchase, category: .food))
            context.insert(LedgerSchemaV1.MonthlyBudget(month: month, amountCents: 530000))
            try context.save()
        }
        let latest = try LedgerStore.makeContainer(storeURL: url)
        let context = ModelContext(latest)
        let records = try context.fetch(FetchDescriptor<LedgerTransaction>())
        #expect(records.count == 3)
        let purchase = try #require(records.first { $0.id == purchaseID })
        let credit = try #require(records.first { $0.id == creditID })
        #expect(purchase.amountCents == 20000)
        #expect(purchase.notes == "Retain this note")
        #expect(!purchase.includedInBudget)
        #expect(purchase.categoryConfirmedAt == nil)
        #expect(credit.linkedPurchaseID == purchaseID)
        #expect(credit.offsetCategory == .shopping)
        #expect(!credit.includedInBudget)
        #expect(credit.entry.signedCents == -7500)
        #expect(try context.fetch(FetchDescriptor<MonthlyBudget>()).first?.amountCents == 530000)
        #expect(CategorySuggestions.suggest(for: "Starbucks", history: records.compactMap(\.merchantConfirmation))
                == CategorySuggestion(category: .food, source: .history))
    }
}
