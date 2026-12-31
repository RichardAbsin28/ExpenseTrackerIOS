import SwiftUI
import SwiftData

struct OverviewView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Query private var budgets: [MonthlyBudget]
    @Query private var transactions: [LedgerTransaction]
    @State private var currentMonth = LedgerDay(.now).month
    @State private var selectedMonth = LedgerDay(.now).month
    @State private var showingBudgetEditor = false
    @State private var budgetLoadFailed = false

    private var budget: MonthlyBudget? {
        budgets.first { $0.monthKey == selectedMonth.key }
    }

    private var spending: SpendingSummary {
        SpendingSummary.calculate(entries: transactions.map(\.entry), dates: selectedMonth.days)
    }

    var body: some View {
        let spending = spending
        let summary = BudgetSummary(budgetCents: budget?.amountCents, netCents: spending.netCents)

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                monthSelector
                BudgetCard(summary: summary) { showingBudgetEditor = true }
                CategoryTotalsView(spending: spending)
            }
            .padding()
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Overview")
        .onAppear { refreshCalendar() }
        .onChange(of: selectedMonth) { _, _ in establishBudgets() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { refreshCalendar() }
        }
        .sheet(isPresented: $showingBudgetEditor) {
            BudgetEditor(month: selectedMonth, amountCents: budget?.amountCents)
        }
        .alert("Unable to Load Budget History", isPresented: $budgetLoadFailed) {
            Button("Retry") { establishBudgets() }
            Button("Dismiss", role: .cancel) {}
        } message: {
            Text("Your saved budgets are still available. Try again to establish inherited months.")
        }
    }

    private var monthSelector: some View {
        HStack(spacing: 12) {
            Button {
                selectedMonth = selectedMonth.previous
            } label: {
                Image(systemName: "chevron.left")
                    .frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel("Previous month")
            .accessibilityIdentifier("previousMonth")

            Spacer()
            Button {
                selectedMonth = currentMonth
            } label: {
                Text(selectedMonth.title)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.primary)
            }
            .accessibilityIdentifier("selectedMonth")
            .accessibilityHint("Return to the current month")
            Spacer()

            Button {
                selectedMonth = selectedMonth.next
            } label: {
                Image(systemName: "chevron.right")
                    .frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel("Next month")
            .accessibilityIdentifier("nextMonth")
        }
        .buttonStyle(.plain)
    }

    private func refreshCalendar() {
        let month = LedgerDay(.now).month
        if selectedMonth == currentMonth { selectedMonth = month }
        currentMonth = month
        establishBudgets()
    }

    private func establishBudgets() {
        do {
            try BudgetLedger.establish(through: max(currentMonth, selectedMonth), in: context)
        } catch {
            budgetLoadFailed = true
        }
    }
}

private struct BudgetCard: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let summary: BudgetSummary
    let editBudget: () -> Void

    private var accent: Color {
        switch summary.state {
        case .unconfigured: .secondary
        case .healthy: .green
        case .warning: .orange
        case .exceeded: .red
        }
    }

    private var status: String {
        switch summary.state {
        case .unconfigured: "No budget set"
        case .healthy: "On track"
        case .warning: "Near budget limit"
        case .exceeded: "Over budget"
        }
    }

    private var rowLayout: AnyLayout {
        if dynamicTypeSize.isAccessibilitySize {
            AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
        } else {
            AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            rowLayout {
                Text("Monthly Budget")
                    .font(.headline)
                if !dynamicTypeSize.isAccessibilitySize { Spacer() }
                Button(summary.state == .unconfigured ? "Set Budget" : "Edit", action: editBudget)
                    .font(.subheadline.weight(.semibold))
                    .accessibilityIdentifier("editBudget")
            }

            if let remaining = summary.remainingCents, let budgetCents = summary.budgetCents,
               let utilization = summary.utilization {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Remaining")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(Money.display(cents: remaining))
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .monospacedDigit()
                        .foregroundStyle(summary.state == .exceeded ? Color.red : .primary)
                        .accessibilityIdentifier("budgetRemaining")
                }

                VStack(alignment: .leading, spacing: 8) {
                    rowLayout {
                        Label {
                            Text(status)
                                .foregroundStyle(.primary)
                        } icon: {
                            Image(systemName: summary.state == .exceeded ? "exclamationmark.circle.fill" : "circle.fill")
                                .foregroundStyle(accent)
                        }
                        .font(.subheadline.weight(.medium))
                        .accessibilityIdentifier("budgetStatus")
                        if !dynamicTypeSize.isAccessibilitySize { Spacer() }
                        Text(utilization.formatted(.percent.precision(.fractionLength(0...6))))
                            .font(.subheadline.weight(.semibold).monospacedDigit())
                            .accessibilityIdentifier("budgetUtilization")
                    }
                    ProgressView(value: summary.progress)
                        .tint(accent)
                        .accessibilityLabel("Budget utilization")
                }

                Divider()
                amountRow("Budget", cents: Decimal(budgetCents), id: "budgetAmount")
                amountRow("Net Spending", cents: summary.netCents, id: "budgetNetSpending")
            } else {
                Text("Set a monthly budget to track how much you have left.")
                    .foregroundStyle(.secondary)
                    .font(.subheadline)
                amountRow("Net Spending", cents: summary.netCents, id: "budgetNetSpending")
            }
        }
        .padding(20)
        .background {
            RoundedRectangle(cornerRadius: 24)
                .fill(Color(uiColor: .secondarySystemGroupedBackground))
                .overlay {
                    if summary.state == .exceeded {
                        RoundedRectangle(cornerRadius: 24)
                            .fill(Color.red.opacity(0.10))
                    }
                }
        }
    }

    private func amountRow(_ title: String, cents: Decimal, id: String) -> some View {
        rowLayout {
            Text(title)
                .foregroundStyle(.secondary)
            if !dynamicTypeSize.isAccessibilitySize { Spacer() }
            Text(Money.display(cents: cents))
                .fontWeight(.semibold)
                .monospacedDigit()
                .layoutPriority(1)
                .accessibilityIdentifier(id)
        }
        .font(.subheadline)
    }
}

private struct CategoryTotalsView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let spending: SpendingSummary

    private var categories: [Category] {
        Category.allCases.filter { spending.categoryCents[$0] != nil }
            .sorted { spending.categoryCents[$0, default: 0] > spending.categoryCents[$1, default: 0] }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Spending by Category")
                .font(.title3.bold())
            if categories.isEmpty && spending.unallocatedCreditCents == 0 {
                Text("No transactions this month.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            ForEach(categories, id: \.self) { category in
                categoryRow(category.rawValue, cents: spending.categoryCents[category, default: 0])
            }
            if spending.unallocatedCreditCents != 0 {
                categoryRow("Unallocated Credits", cents: spending.unallocatedCreditCents)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24))
    }

    private func categoryRow(_ title: String, cents: Decimal) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
        return layout {
            Text(title)
            if !dynamicTypeSize.isAccessibilitySize { Spacer() }
            Text(Money.display(cents: cents))
                .fontWeight(.semibold)
                .monospacedDigit()
                .layoutPriority(1)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("categoryTotal-\(title)")
    }
}

private struct BudgetEditor: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var amount: String
    @State private var errorMessage: String?
    let month: LedgerMonth

    init(month: LedgerMonth, amountCents: Int64?) {
        self.month = month
        if let amountCents {
            _amount = State(initialValue: Money.inputText(cents: amountCents))
        } else {
            _amount = State(initialValue: "")
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(month.title) {
                    HStack {
                        Text("USD")
                            .foregroundStyle(.secondary)
                        TextField("Budget amount", text: $amount)
                            .keyboardType(.decimalPad)
                            .accessibilityIdentifier("budgetInput")
                    }
                }
                if let errorMessage {
                    Section {
                        Label(errorMessage, systemImage: "exclamationmark.circle")
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Monthly Budget")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                        .fontWeight(.semibold)
                        .accessibilityIdentifier("saveBudget")
                }
            }
        }
    }

    private func save() {
        guard let cents = Money.cents(from: amount) else {
            errorMessage = BudgetLedgerError.invalidAmount.localizedDescription
            return
        }
        do {
            try BudgetLedger.setBudget(amountCents: cents, for: month,
                                       currentMonth: LedgerDay(.now).month, in: context)
            dismiss()
        } catch {
            errorMessage = "Unable to save. Your amount is still here. Try again."
        }
    }
}
