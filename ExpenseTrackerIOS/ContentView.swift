import SwiftUI
import SwiftData

struct ContentView: View {
    var body: some View {
        TabView {
            Tab("Overview", systemImage: "chart.pie") {
                NavigationStack {
                    ContentUnavailableView("No Budget Yet", systemImage: "dollarsign.circle",
                                           description: Text("Monthly budgets will appear here."))
                        .navigationTitle("Overview")
                }
            }
            Tab("Trends", systemImage: "chart.bar.xaxis") {
                NavigationStack {
                    ContentUnavailableView("No Spending Trends", systemImage: "chart.bar")
                        .navigationTitle("Trends")
                }
            }
            Tab("Transactions", systemImage: "list.bullet.rectangle") {
                NavigationStack {
                    ContentUnavailableView("No Transactions", systemImage: "list.bullet.rectangle")
                        .navigationTitle("Transactions")
                }
            }
            Tab("Big Buys", systemImage: "bag") {
                NavigationStack {
                    ContentUnavailableView("No Large Purchases", systemImage: "bag")
                        .navigationTitle("Large Purchases")
                }
            }
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [LedgerTransaction.self, MonthlyBudget.self], inMemory: true)
}
