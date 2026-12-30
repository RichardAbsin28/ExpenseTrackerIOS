import SwiftUI
import SwiftData

@main
struct ExpenseTrackerIOSApp: App {
    private let store = Result { try LedgerStore.makeContainer() }

    var body: some Scene {
        WindowGroup {
            switch store {
            case .success(let container):
                ContentView()
                    .modelContainer(container)
            case .failure:
                ContentUnavailableView(
                    "Unable to Open Ledger",
                    systemImage: "externaldrive.badge.exclamationmark",
                    description: Text("Your ledger could not be opened. Close the app and try again.")
                )
            }
        }
    }
}
