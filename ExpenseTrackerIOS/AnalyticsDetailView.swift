import SwiftUI
import SwiftData

struct AnalyticsDetailRequest: Identifiable {
    let id = UUID()
    let title: String
    let selection: SpendingSelection
    var showCategoryTrends = false
}

struct AnalyticsDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(sort: [SortDescriptor(\LedgerTransaction.dayKey, order: .reverse),
                  SortDescriptor(\LedgerTransaction.name)]) private var transactions: [LedgerTransaction]
    @State private var editing: LedgerTransaction?
    @State private var periodDetail: AnalyticsDetailRequest?
    let request: AnalyticsDetailRequest

    private var matchingTransactions: [LedgerTransaction] {
        transactions.filter { request.selection.matches($0.entry) }
    }

    var body: some View {
        let entries = transactions.map(\.entry)
        let spending = SpendingSummary.calculate(entries: entries, selection: request.selection)
        let today = LedgerDay(.now)

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(request.selection.dates.spendingTitle)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text("Net Spending")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(Money.display(cents: spending.netCents))
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                            .monospacedDigit()
                            .accessibilityIdentifier("detailNetSpending")
                        Text("\(matchingTransactions.count) transactions")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .analyticsCard()

                    if request.selection.category == nil, !spending.categoryAmounts.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Spending by Category")
                                .font(.title3.bold())
                            CategoryAmountsList(spending: spending)
                        }
                        .analyticsCard()
                    }

                    if request.showCategoryTrends {
                        let color = request.selection.category?.chartColor ?? .blue
                        let weekly = SpendingSeries.buckets(entries: entries, selection: request.selection,
                                                            interval: .weekly, today: today)
                        PeriodChartCard(title: "Weekly Trend", subtitle: request.selection.dates.spendingTitle,
                                        buckets: weekly, color: color, identifier: "detailWeeklyChart",
                                        onSelect: selectPeriod)

                        let reference = request.selection.dates.upperBound.month
                        let firstMonth = reference.offset(by: -5) ?? LedgerMonth(key: 101)
                        let history = request.selection.replacingDates(with: firstMonth.firstDay...request.selection.dates.upperBound)
                        let monthly = SpendingSeries.buckets(entries: entries, selection: history,
                                                             interval: .monthly, today: today)
                        PeriodChartCard(title: "Monthly Trend", subtitle: history.dates.spendingTitle,
                                        buckets: monthly, color: color, identifier: "detailMonthlyChart",
                                        onSelect: selectPeriod)
                    }

                    AnalyticsTransactionsCard(title: "Transactions", transactions: matchingTransactions) {
                        editing = $0
                    }
                }
                .padding()
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle(request.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(item: $editing) { transaction in
                TransactionEditor(transaction: transaction)
            }
            .sheet(item: $periodDetail) { detail in
                AnalyticsDetailView(request: detail)
            }
        }
    }

    private func selectPeriod(_ bucket: SpendingBucket) {
        periodDetail = AnalyticsDetailRequest(
            title: bucket.period.title,
            selection: request.selection.replacingDates(with: bucket.period.dates)
        )
    }
}

struct AnalyticsTransactionsCard: View {
    let title: String
    let transactions: [LedgerTransaction]
    let edit: (LedgerTransaction) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title3.bold())
            if transactions.isEmpty {
                Text("No transactions in this period.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                LazyVStack(alignment: .leading, spacing: 8) {
                    ForEach(transactions) { transaction in
                        Button {
                            edit(transaction)
                        } label: {
                            HStack(spacing: 8) {
                                TransactionRow(transaction: transaction)
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.secondary)
                                    .accessibilityHidden(true)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("analyticsTransaction-\(transaction.name)")
                        if transaction.id != transactions.last?.id { Divider() }
                    }
                }
            }
        }
        .analyticsCard()
    }
}
