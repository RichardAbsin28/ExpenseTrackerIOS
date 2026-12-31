import Foundation
import SwiftData

enum LedgerSchemaV1: VersionedSchema {
    static var versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] { [Transaction.self, MonthlyBudget.self] }

    @Model
    final class Transaction {
        @Attribute(.unique) var id: UUID
        var name: String
        var amountCents: Int64
        var dayKey: Int
        var kind: TransactionKind
        var category: Category
        var notes: String
        var offsetCategory: Category?
        var linkedPurchaseID: UUID?
        var includedInBudget: Bool

        init(name: String, amountCents: Int64, day: LedgerDay,
             kind: TransactionKind, category: Category, notes: String = "",
             offsetCategory: Category? = nil, linkedPurchaseID: UUID? = nil,
             includedInBudget: Bool = true, id: UUID = UUID()) {
            self.id = id
            self.name = name
            self.amountCents = amountCents
            self.dayKey = day.key
            self.kind = kind
            self.category = category
            self.notes = notes
            self.offsetCategory = offsetCategory
            self.linkedPurchaseID = linkedPurchaseID
            self.includedInBudget = includedInBudget
        }

        var entry: LedgerEntry {
            LedgerEntry(day: LedgerDay(key: dayKey), amountCents: amountCents,
                        kind: kind, category: category, offsetCategory: offsetCategory,
                        includedInBudget: includedInBudget)
        }
    }

    @Model
    final class MonthlyBudget {
        @Attribute(.unique) var monthKey: Int
        var amountCents: Int64

        init(month: LedgerMonth, amountCents: Int64) {
            self.monthKey = month.key
            self.amountCents = amountCents
        }
    }
}

typealias LedgerTransaction = LedgerSchemaV1.Transaction
typealias MonthlyBudget = LedgerSchemaV1.MonthlyBudget

enum LedgerMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [LedgerSchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}

enum LedgerStore {
    static func makeContainer(inMemory: Bool = false, storeURL: URL? = nil,
                              allowsSave: Bool = true) throws -> ModelContainer {
        let schema = Schema(versionedSchema: LedgerSchemaV1.self)
        let configuration: ModelConfiguration
        if let storeURL {
            configuration = ModelConfiguration(schema: schema, url: storeURL, allowsSave: allowsSave, cloudKitDatabase: .none)
        } else {
            configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory,
                                               allowsSave: allowsSave, cloudKitDatabase: .none)
        }
        return try ModelContainer(for: schema, migrationPlan: LedgerMigrationPlan.self,
                                  configurations: [configuration])
    }
}
