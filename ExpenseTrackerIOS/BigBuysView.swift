import SwiftUI
import SwiftData

struct BigBuysView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Query(sort: [SortDescriptor(\LedgerTransaction.dayKey, order: .reverse),
                  SortDescriptor(\LedgerTransaction.name)]) private var transactions: [LedgerTransaction]
    @State private var month = LedgerDay(.now).month
    @State private var category: Category?
    @State private var editing: LedgerTransaction?
    @State private var combinedDetail: AnalyticsDetailRequest?

    var body: some View {
        let selection = SpendingSelection(dates: month.days, category: category, includeExcluded: true)
        let purchases = transactions.filter(\.isLargePurchase)
        let purchaseIDs = Set(purchases.map(\.id))
        let largeRecords = transactions.filter { transaction in
            transaction.isLargePurchase ||
                (transaction.kind == .credit && transaction.linkedPurchaseID.map(purchaseIDs.contains) == true)
        }
        let visiblePurchases = purchases.filter { selection.matches($0.entry) }
        let visibleCredits = largeRecords.filter { $0.kind == .credit && selection.matches($0.entry) }
        let largeSummary = SpendingSummary.calculate(entries: largeRecords.map(\.entry), selection: selection)
        let allSummary = SpendingSummary.calculate(entries: transactions.map(\.entry), selection: selection)
        let budgetSelection = SpendingSelection(dates: month.days, category: category)
        let budgetSummary = SpendingSummary.calculate(entries: transactions.map(\.entry), selection: budgetSelection)

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                MonthNavigation(selectedMonth: $month, currentMonth: LedgerDay(.now).month, allowFuture: true)
                Picker("Category", selection: $category) {
                    Text("All Categories").tag(nil as Category?)
                    ForEach(Category.allCases.filter { $0 != .credits }, id: \.self) { item in
                        Text(item.rawValue).tag(Optional(item))
                    }
                }
                .pickerStyle(.menu)
                .accessibilityIdentifier("largePurchaseCategory")
                .analyticsCard()

                VStack(alignment: .leading, spacing: 12) {
                    Text("Large Purchases")
                        .font(.title3.bold())
                    Text("Net spending from purchases over $500 and their linked credits, including excluded amounts.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(Money.display(cents: largeSummary.netCents))
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .monospacedDigit()
                        .accessibilityIdentifier("largePurchaseNet")
                    if !largeSummary.categoryAmounts.isEmpty {
                        CategoryAmountsList(spending: largeSummary)
                    }
                }
                .analyticsCard()

                AnalyticsTransactionsCard(title: "Purchases", transactions: visiblePurchases, identifierPrefix: "bigBuyTransaction") { editing = $0 }
                if !visibleCredits.isEmpty {
                    AnalyticsTransactionsCard(title: "Linked Credits", transactions: visibleCredits, identifierPrefix: "bigBuyCredit") { editing = $0 }
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Combined Spending")
                        .font(.title3.bold())
                    amountRow("Budget-counted net", cents: budgetSummary.netCents, identifier: "combinedBudgetNet")
                    amountRow("Excluded net", cents: allSummary.netCents - budgetSummary.netCents, identifier: "combinedExcludedNet")
                    Divider()
                    amountRow("All-spending net", cents: allSummary.netCents, identifier: "combinedAllNet")
                    Button {
                        combinedDetail = AnalyticsDetailRequest(title: "Combined Spending", selection: selection)
                    } label: {
                        Label("View all spending", systemImage: "list.bullet")
                    }
                    .accessibilityIdentifier("combinedSpendingDetail")
                }
                .analyticsCard()
            }
            .padding()
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Large Purchases")
        .sheet(item: $editing) { TransactionEditor(transaction: $0) }
        .sheet(item: $combinedDetail) { AnalyticsDetailView(request: $0) }
    }

    private func amountRow(_ title: String, cents: Decimal, identifier: String) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
        return layout {
            Text(title)
                .foregroundStyle(.secondary)
            if !dynamicTypeSize.isAccessibilitySize { Spacer(minLength: 8) }
            Text(Money.display(cents: cents))
                .fontWeight(.semibold)
                .monospacedDigit()
                .accessibilityIdentifier(identifier)
                .layoutPriority(1)
        }
    }
}
