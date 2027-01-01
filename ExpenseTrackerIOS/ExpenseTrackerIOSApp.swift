import SwiftUI
import SwiftData

@main
struct ExpenseTrackerIOSApp: App {
    private let store = Result {
#if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if let index = arguments.firstIndex(of: "--ui-test-session"),
           arguments.indices.contains(index + 1), let id = UUID(uuidString: arguments[index + 1]) {
            let url = FileManager.default.temporaryDirectory.appending(path: "LedgerUITest-\(id).store")
            let isNewStore = !FileManager.default.fileExists(atPath: url.path)
            let readOnly = arguments.contains("--ui-test-read-only")
            let container = try LedgerStore.makeContainer(storeURL: url, allowsSave: !readOnly)
            if isNewStore, arguments.contains("--ui-test-year") {
                try DebugLedgerFixture.seedRepresentativeYear(in: container)
            }
            if isNewStore, arguments.contains("--ui-test-analytics") {
                try DebugLedgerFixture.seedAnalytics(in: container)
            }
            return container
        }
        return try LedgerStore.makeContainer(inMemory: arguments.contains("--ui-test"))
#else
        return try LedgerStore.makeContainer()
#endif
    }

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
