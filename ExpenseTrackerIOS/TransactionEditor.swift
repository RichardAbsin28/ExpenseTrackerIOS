import SwiftUI
import SwiftData

struct TransactionEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: Field?
    @State private var draft: TransactionDraft
    @State private var errorMessage: String?
    @State private var savedMessage: String?

    private let transaction: LedgerTransaction?

    private enum Field { case name, amount, notes }

    init(transaction: LedgerTransaction? = nil) {
        self.transaction = transaction
        _draft = State(initialValue: transaction.map(TransactionDraft.init(transaction:)) ?? TransactionDraft())
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Name", text: $draft.name)
                        .focused($focusedField, equals: .name)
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
                    } else {
                        Picker("Category", selection: $draft.category) {
                            Text("Choose").tag(nil as Category?)
                            ForEach(Category.allCases.filter { $0 != .credits }, id: \.self) { category in
                                Text(category.rawValue).tag(Optional(category))
                            }
                        }
                        .pickerStyle(.menu)
                        .accessibilityIdentifier("transactionCategory")
                    }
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

    private func save(addAnother: Bool) {
        do {
            try TransactionLedger.save(draft, editing: transaction, in: context)
            errorMessage = nil
            if addAnother {
                draft = TransactionDraft()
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
