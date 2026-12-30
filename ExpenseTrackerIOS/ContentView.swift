import SwiftUI
import SwiftData

struct ContentView: View {
    @State private var showingAddTransaction = false

    var body: some View {
        TabView {
            Tab("Overview", systemImage: "chart.pie") {
                NavigationStack {
                    ContentUnavailableView("No Budget Yet", systemImage: "dollarsign.circle",
                                           description: Text("Monthly budgets will appear here."))
                        .navigationTitle("Overview")
                        .toolbar { addToolbar }
                }
            }
            Tab("Trends", systemImage: "chart.bar.xaxis") {
                NavigationStack {
                    ContentUnavailableView("No Spending Trends", systemImage: "chart.bar")
                        .navigationTitle("Trends")
                        .toolbar { addToolbar }
                }
            }
            Tab("Transactions", systemImage: "list.bullet.rectangle") {
                NavigationStack {
                    TransactionsView { showingAddTransaction = true }
                }
            }
            Tab("Big Buys", systemImage: "bag") {
                NavigationStack {
                    ContentUnavailableView("No Large Purchases", systemImage: "bag")
                        .navigationTitle("Large Purchases")
                        .toolbar { addToolbar }
                }
            }
        }
        .sheet(isPresented: $showingAddTransaction) {
            TransactionEditor()
        }
    }

    @ToolbarContentBuilder
    private var addToolbar: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            Button {
                showingAddTransaction = true
            } label: {
                Label("Add Transaction", systemImage: "plus")
            }
            .accessibilityIdentifier("addTransaction")
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [LedgerTransaction.self, MonthlyBudget.self], inMemory: true)
}
