import SwiftUI
import SwiftData

struct OverviewView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Query private var budgets: [MonthlyBudget]
    @Query(sort: [SortDescriptor(\LedgerTransaction.dayKey, order: .reverse),
                  SortDescriptor(\LedgerTransaction.name)]) private var transactions: [LedgerTransaction]
    @State private var currentMonth = LedgerDay(.now).month
    @State private var selectedMonth = LedgerDay(.now).month
    @State private var showingBudgetEditor = false
    @State private var budgetLoadFailed = false
    @State private var includeExcluded = false
    @State private var detail: AnalyticsDetailRequest?
    @State private var editing: LedgerTransaction?

    private var budget: MonthlyBudget? {
        budgets.first { $0.monthKey == selectedMonth.key }
    }

    var body: some View {
        let selection = SpendingSelection(dates: selectedMonth.days, includeExcluded: includeExcluded)
        let entries = transactions.map(\.entry)
        let spending = SpendingSummary.calculate(entries: entries, selection: selection)
        let budgetSpending = SpendingSummary.calculate(entries: entries, dates: selectedMonth.days)
        let summary = BudgetSummary(budgetCents: budget?.amountCents, netCents: budgetSpending.netCents)
        let weeks = SpendingSeries.buckets(entries: entries, selection: selection,
                                          interval: .weekly, today: LedgerDay(.now))
        let recent = transactions.filter { selection.dates.contains(LedgerDay(key: $0.dayKey)) }.prefix(5)

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                MonthNavigation(selectedMonth: $selectedMonth, currentMonth: currentMonth, allowFuture: true)
                BudgetCard(summary: summary) { showingBudgetEditor = true }
                AnalyticsInclusionToggle(includeExcluded: $includeExcluded)
                    .analyticsCard()
                CategoryBreakdownCard(spending: spending) { category in
                    detail = AnalyticsDetailRequest(title: category.spendingTitle,
                                                    selection: SpendingSelection(dates: selection.dates, category: category, includeExcluded: selection.includeExcluded),
                                                    showCategoryTrends: true)
                }
                PeriodChartCard(title: "Weekly Spending",
                                subtitle: "Sunday–Saturday · within \(selectedMonth.title)",
                                buckets: weeks, identifier: "overviewWeeklyChart") { bucket in
                    detail = AnalyticsDetailRequest(title: bucket.period.title,
                                                    selection: selection.replacingDates(with: bucket.period.dates))
                }
                AnalyticsTransactionsCard(title: "Recent Transactions", transactions: Array(recent)) {
                    editing = $0
                }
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
        .sheet(item: $detail) { request in
            AnalyticsDetailView(request: request)
        }
        .sheet(item: $editing) { transaction in
            TransactionEditor(transaction: transaction)
        }
        .alert("Unable to Load Budget History", isPresented: $budgetLoadFailed) {
            Button("Retry") { establishBudgets() }
            Button("Dismiss", role: .cancel) {}
        } message: {
            Text("Your saved budgets are still available. Try again to establish inherited months.")
        }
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
