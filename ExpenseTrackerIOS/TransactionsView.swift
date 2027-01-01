import SwiftUI
import SwiftData

struct TransactionsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: [SortDescriptor(\LedgerTransaction.dayKey, order: .reverse),
                  SortDescriptor(\LedgerTransaction.name)]) private var transactions: [LedgerTransaction]
    @State private var filter = LedgerFilter()
    @State private var showingFilters = false
    @State private var editing: LedgerTransaction?
    @State private var pendingDeletion: LedgerTransaction?
    @State private var showingDeleteConfirmation = false
    @State private var deletionFailed = false

    let addTransaction: () -> Void

    private var matchingTransactions: [LedgerTransaction] {
        transactions.filter(filter.matches)
    }

    var body: some View {
        List {
            if transactions.isEmpty {
                ContentUnavailableView {
                    Label("No Transactions", systemImage: "list.bullet.rectangle")
                } description: {
                    Text("Add your first purchase to start tracking spending.")
                } actions: {
                    Button("Add Transaction", action: addTransaction)
                        .buttonStyle(.borderedProminent)
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            } else if matchingTransactions.isEmpty {
                ContentUnavailableView {
                    Label("No Matches", systemImage: "magnifyingglass")
                } description: {
                    Text("Try another search or clear your filters.")
                } actions: {
                    Button("Clear All") { filter = LedgerFilter() }
                        .buttonStyle(.bordered)
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            } else {
                if filter.hasFilters {
                    Section {
                        Button("Clear Filters") { filter = LedgerFilter() }
                    }
                }
                Section {
                    ForEach(matchingTransactions) { transaction in
                        Button {
                            editing = transaction
                        } label: {
                            TransactionRow(transaction: transaction)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("transaction-\(transaction.name)")
                        .swipeActions(allowsFullSwipe: false) {
                            Button {
                                pendingDeletion = transaction
                                showingDeleteConfirmation = true
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                            .tint(.red)
                        }
                        .contextMenu {
                            Button("Edit", systemImage: "pencil") { editing = transaction }
                            Button("Delete", systemImage: "trash", role: .destructive) {
                                pendingDeletion = transaction
                                showingDeleteConfirmation = true
                            }
                        }
                    }
                }
            }
        }
        .navigationTitle("Transactions")
        .searchable(text: $filter.search, placement: .navigationBarDrawer(displayMode: .always),
                    prompt: "Search transactions")
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    showingFilters = true
                } label: {
                    Label("Filters", systemImage: filter.hasFilters ?
                          "line.3.horizontal.decrease.circle.fill" : "line.3.horizontal.decrease.circle")
                }
                .accessibilityIdentifier("transactionFilters")
            }
            ToolbarItem(placement: .primaryAction) {
                Button(action: addTransaction) { Label("Add Transaction", systemImage: "plus") }
                    .accessibilityIdentifier("addTransaction")
            }
        }
        .sheet(isPresented: $showingFilters) {
            TransactionFilterEditor(filter: $filter)
        }
        .sheet(item: $editing) { transaction in
            TransactionEditor(transaction: transaction)
        }
        .alert("Delete Transaction?", isPresented: $showingDeleteConfirmation,
               presenting: pendingDeletion) { transaction in
            Button("Delete Transaction", role: .destructive) { delete(transaction) }
            Button("Cancel", role: .cancel) { pendingDeletion = nil }
        } message: { transaction in
            if transactions.contains(where: { $0.linkedPurchaseID == transaction.id }) {
                Text("This will delete \(transaction.name). Its linked credits will remain in the ledger with their category allocation, and their links will be cleared.")
            } else {
                Text("This will permanently remove \(transaction.name) from your ledger.")
            }
        }
        .alert("Unable to Delete", isPresented: $deletionFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your transaction is still in the ledger. Try again.")
        }
    }

    private func delete(_ transaction: LedgerTransaction) {
        do {
            try TransactionLedger.delete(transaction, in: context)
        } catch {
            deletionFailed = true
        }
        pendingDeletion = nil
    }
}

struct TransactionRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let transaction: LedgerTransaction

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
        layout {
            VStack(alignment: .leading, spacing: 4) {
                Text(transaction.name)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)
                Text(transaction.category.rawValue)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if transaction.kind == .credit {
                    Text(transaction.offsetCategory.map { "Offsets \($0.rawValue)" } ?? "Unallocated")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if transaction.isLargePurchase {
                    Label("Large purchase", systemImage: "bag")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if !transaction.includedInBudget {
                    Text("Excluded from budget")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if let date = LedgerDay(key: transaction.dayKey).date() {
                    Text(date, format: .dateTime.year().month(.abbreviated).day())
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            if !dynamicTypeSize.isAccessibilitySize { Spacer(minLength: 8) }
            Text(Money.display(cents: transaction.entry.signedCents))
                .font(.body.weight(.semibold))
                .monospacedDigit()
                .layoutPriority(1)
                .foregroundStyle(.primary)
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

private struct TransactionFilterEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Binding private var filter: LedgerFilter
    @State private var category: Category?
    @State private var largePurchasesOnly: Bool
    @State private var useDateRange: Bool
    @State private var startDate: Date
    @State private var endDate: Date

    init(filter: Binding<LedgerFilter>) {
        _filter = filter
        let value = filter.wrappedValue
        let today = Date()
        let monthStart = Calendar.current.dateInterval(of: .month, for: today)?.start ?? today
        _category = State(initialValue: value.category)
        _largePurchasesOnly = State(initialValue: value.largePurchasesOnly)
        _useDateRange = State(initialValue: value.dateRange != nil)
        _startDate = State(initialValue: value.dateRange?.lowerBound.date() ?? monthStart)
        _endDate = State(initialValue: value.dateRange?.upperBound.date() ?? today)
    }

    var body: some View {
        NavigationStack {
            Form {
                Picker("Category", selection: $category) {
                    Text("All Categories").tag(nil as Category?)
                    ForEach(Category.allCases, id: \.self) { category in
                        Text(category.rawValue).tag(Optional(category))
                    }
                }
                .pickerStyle(.menu)
                .accessibilityIdentifier("filterCategory")
                Toggle("Large purchases only", isOn: $largePurchasesOnly)
                    .accessibilityIdentifier("filterLargePurchases")
                Toggle("Date Range", isOn: $useDateRange)
                    .accessibilityIdentifier("filterDateRange")
                if useDateRange {
                    DatePicker("From", selection: $startDate, displayedComponents: .date)
                        .accessibilityIdentifier("filterFromDate")
                        .onChange(of: startDate) { _, newValue in
                            if LedgerDay(newValue) > LedgerDay(endDate) { endDate = newValue }
                        }
                    DatePicker("Through", selection: $endDate, displayedComponents: .date)
                        .accessibilityIdentifier("filterThroughDate")
                        .onChange(of: endDate) { _, newValue in
                            if LedgerDay(newValue) < LedgerDay(startDate) { startDate = newValue }
                        }
                }
                Button("Clear All") {
                    filter = LedgerFilter()
                    dismiss()
                }
            }
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        filter.category = category
                        filter.largePurchasesOnly = largePurchasesOnly
                        let start = LedgerDay(startDate)
                        let end = LedgerDay(endDate)
                        filter.dateRange = useDateRange ? min(start, end)...max(start, end) : nil
                        dismiss()
                    }
                }
            }
        }
    }
}
