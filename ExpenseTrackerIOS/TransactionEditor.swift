import SwiftUI
import SwiftData

struct TransactionEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: [SortDescriptor(\LedgerTransaction.dayKey, order: .reverse),
                  SortDescriptor(\LedgerTransaction.name)]) private var transactions: [LedgerTransaction]
    @FocusState private var focusedField: Field?
    @State private var draft: TransactionDraft
    @State private var errorMessage: String?
    @State private var savedMessage: String?
    @State private var suggestedCategory: CategorySuggestion?
    @State private var categoryWasChosenManually = false
    @State private var hasInitiallyFocused = false

    private let transaction: LedgerTransaction?

    private enum Field { case name, amount, notes }

    init(transaction: LedgerTransaction? = nil) {
        self.transaction = transaction
        if let transaction {
            _draft = State(initialValue: TransactionDraft(transaction: transaction))
        } else {
            _draft = State(initialValue: TransactionDraft())
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if transaction == nil {
                        Picker("Type", selection: Binding(
                            get: { draft.kind },
                            set: { changeKind(to: $0) }
                        )) {
                            Text("Purchase").tag(TransactionKind.purchase)
                            Text("Credit").tag(TransactionKind.credit)
                        }
                        .pickerStyle(.segmented)
                        .accessibilityIdentifier("transactionKind")
                    } else {
                        LabeledContent("Type", value: draft.kind == .credit ? "Credit" : "Purchase")
                    }
                }
                Section {
                    TextField("Name", text: $draft.name)
                        .focused($focusedField, equals: .name)
                        .submitLabel(.next)
                        .onSubmit { focusedField = .amount }
                        .accessibilityIdentifier("transactionName")
                    HStack {
                        Text("USD")
                            .foregroundStyle(.secondary)
                        TextField("Amount", text: $draft.amount)
                            .keyboardType(.decimalPad)
                            .focused($focusedField, equals: .amount)
                            .accessibilityIdentifier("transactionAmount")
                    }
                    DatePicker("Date", selection: $draft.date, displayedComponents: .date)
                        .accessibilityIdentifier("transactionDate")
                    if draft.kind == .credit {
                        LabeledContent("Category", value: Category.credits.rawValue)
                            .accessibilityElement(children: .combine)
                            .accessibilityIdentifier("creditCategory")
                    } else {
                        Picker("Category", selection: Binding(
                            get: { draft.category },
                            set: { category in
                                draft.category = category
                                categoryWasChosenManually = category != nil
                                suggestedCategory = nil
                            }
                        )) {
                            Text("Choose").tag(nil as Category?)
                            ForEach(Category.allCases.filter { $0 != .credits }, id: \.self) { category in
                                Text(category.rawValue).tag(Optional(category))
                            }
                        }
                        .pickerStyle(.menu)
                        .accessibilityIdentifier("transactionCategory")
                        .accessibilityValue(draft.category?.rawValue ?? "Choose")
                        if let suggestedCategory {
                            Text(suggestedCategory.source.label)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .accessibilityIdentifier("categorySuggestion")
                        }
                    }
                }
                if draft.kind == .credit {
                    creditAllocation
                } else if (Money.cents(from: draft.amount) ?? 0) > LargePurchasePolicy.thresholdCents || !draft.includedInBudget || draft.largePurchaseExemptionOverride != nil {
                    largePurchaseOptions
                }
                Section("Notes") {
                    TextField("Optional notes", text: $draft.notes, axis: .vertical)
                        .lineLimit(2...5)
                        .focused($focusedField, equals: .notes)
                        .accessibilityIdentifier("transactionNotes")
                }
                if let errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.circle")
                            .foregroundStyle(.red)
                            .accessibilityIdentifier("transactionError")
                    }
                }
                if let savedMessage {
                    Section {
                        Label(savedMessage, systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                            .accessibilityIdentifier("transactionSaved")
                    }
                }
                if transaction == nil {
                    Section {
                        Button("Save & Add Another") { save(addAnother: true) }
                            .frame(maxWidth: .infinity)
                            .accessibilityIdentifier("saveAndAddAnother")
                    }
                }
            }
            .onChange(of: draft.name) { _, _ in updateCategorySuggestion() }
            .onAppear {
                guard transaction == nil, !hasInitiallyFocused else { return }
                hasInitiallyFocused = true
                focusedField = .name
            }
            .navigationTitle(transaction == nil ? "Add Transaction" : "Edit Transaction")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save(addAnother: false) }
                        .fontWeight(.semibold)
                        .accessibilityIdentifier("saveTransaction")
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { focusedField = nil }
                }
            }
        }
    }

    private func changeKind(to kind: TransactionKind) {
        draft.changeKind(to: kind)
        categoryWasChosenManually = false
        suggestedCategory = nil
        updateCategorySuggestion()
    }

    private func updateCategorySuggestion() {
        guard transaction == nil, draft.kind == .purchase, !categoryWasChosenManually else { return }
        let history = transactions.compactMap(\.merchantConfirmation)
        suggestedCategory = CategorySuggestions.suggest(for: draft.name, history: history)
        draft.category = suggestedCategory?.category
    }

    private var linkedPurchase: LedgerTransaction? {
        transactions.first { $0.id == draft.linkedPurchaseID && $0.kind == .purchase }
    }

    private var largePurchaseOptions: some View {
        Section {
            Toggle("Exempt from large-purchase classification", isOn: Binding(
                get: { draft.largePurchaseExempt },
                set: { draft.largePurchaseExemptionOverride = $0 }
            ))
            .accessibilityIdentifier("largePurchaseExemption")
            if draft.isLargePurchase || !draft.includedInBudget {
                Toggle("Include in monthly budget", isOn: $draft.includedInBudget)
                    .accessibilityIdentifier("includeInBudget")
            }
        } header: {
            Text("Large Purchase")
        } footer: {
            Text("Purchases over $500 are large unless exempt. Excluded purchases and their linked credits remain in your ledger and all-spending totals.")
        }
    }

    private var creditAllocation: some View {
        Section {
            NavigationLink {
                PurchasePicker(
                    purchases: transactions.filter { $0.kind == .purchase },
                    selectedID: draft.linkedPurchaseID
                ) { purchase in
                    draft.link(to: purchase)
                }
            } label: {
                LabeledContent("Link Purchase", value: linkedPurchase?.name ?? "None")
            }
            .accessibilityIdentifier("creditPurchasePicker")

            if let purchase = linkedPurchase {
                LabeledContent("Offsets Category", value: purchase.category.rawValue)
            } else {
                Picker("Offset Category", selection: $draft.offsetCategory) {
                    Text("Unallocated").tag(nil as Category?)
                    ForEach(Category.allCases.filter { $0 != .credits }, id: \.self) { category in
                        Text(category.rawValue).tag(Optional(category))
                    }
                }
                .pickerStyle(.menu)
                .accessibilityIdentifier("creditOffsetCategory")
            }
        } header: {
            Text("Credit Allocation")
        } footer: {
            Text("Record refunds, reimbursements and card benefits. Link to the original purchase if its full amount was recorded. Credit card bill payments are transfers.")
        }
    }

    private func save(addAnother: Bool) {
        do {
            try TransactionLedger.save(draft, editing: transaction, in: context)
            errorMessage = nil
            if addAnother {
                draft = TransactionDraft()
                categoryWasChosenManually = false
                suggestedCategory = nil
                savedMessage = "Transaction saved."
                focusedField = .name
            } else {
                dismiss()
            }
        } catch let error as TransactionValidationError {
            focusedField = nil
            savedMessage = nil
            errorMessage = error.localizedDescription
        } catch {
            focusedField = nil
            savedMessage = nil
            errorMessage = "Unable to save. Your inputs are still here. Try again."
        }
    }
}


private struct PurchasePicker: View {
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    let purchases: [LedgerTransaction]
    let selectedID: UUID?
    let selection: (LedgerTransaction?) -> Void

    private var matchingPurchases: [LedgerTransaction] {
        let filter = LedgerFilter(search: search)
        return purchases.filter(filter.matches)
    }

    var body: some View {
        List {
            Button {
                select(nil)
            } label: {
                HStack {
                    Text("No linked purchase")
                    Spacer()
                    if selectedID == nil { Image(systemName: "checkmark") }
                }
            }
            .accessibilityIdentifier("unlinkCredit")

            if matchingPurchases.isEmpty {
                ContentUnavailableView("No Purchases", systemImage: "magnifyingglass")
                    .listRowBackground(Color.clear)
            } else {
                ForEach(matchingPurchases) { purchase in
                    Button {
                        select(purchase)
                    } label: {
                        HStack(alignment: .firstTextBaseline) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(purchase.name)
                                    .foregroundStyle(.primary)
                                Text(purchase.category.rawValue)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                if let date = LedgerDay(key: purchase.dayKey).date() {
                                    Text(date, format: .dateTime.year().month(.abbreviated).day())
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Spacer()
                            Text(Money.display(cents: purchase.entry.signedCents))
                                .foregroundStyle(.primary)
                                .monospacedDigit()
                            if purchase.id == selectedID { Image(systemName: "checkmark") }
                        }
                    }
                    .accessibilityIdentifier("linkPurchase-\(purchase.name)")
                }
            }
        }
        .navigationTitle("Link Purchase")
        .searchable(text: $search, prompt: "Search purchases")
    }

    private func select(_ purchase: LedgerTransaction?) {
        selection(purchase)
        dismiss()
    }
}
