import SwiftUI
import SwiftData

struct TrendsView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Query private var transactions: [LedgerTransaction]
    @State private var today = LedgerDay(.now)
    @State private var referenceMonth = LedgerDay(.now).month
    @State private var range = TrendRange.sixMonths
    @State private var customMonths = 6
    @State private var category: Category?
    @State private var includeExcluded = false
    @State private var interval = AnalyticsInterval.monthly
    @State private var editingCustomRange = false
    @State private var detail: AnalyticsDetailRequest?

    var body: some View {
        let selection = SpendingSelection(
            dates: range.dates(ending: referenceMonth, today: today, customMonths: customMonths),
            category: category, includeExcluded: includeExcluded
        )
        let entries = transactions.map(\.entry)
        let monthly = SpendingSeries.buckets(entries: entries, selection: selection,
                                             interval: .monthly, today: today)
        let trend = interval == .monthly ? monthly :
            SpendingSeries.buckets(entries: entries, selection: selection, interval: .weekly, today: today)
        let insights = SpendingInsights.calculate(entries: entries, selection: selection,
                                                 reference: referenceMonth, monthly: monthly)

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                MonthNavigation(selectedMonth: $referenceMonth, currentMonth: today.month)
                filters(selection: selection)
                PeriodChartCard(
                    title: "Monthly Spending Composition",
                    subtitle: "Net category spending, including allocated and unallocated credits.",
                    buckets: monthly, stacked: true, identifier: "monthlyCompositionChart"
                ) { bucket in
                    open(bucket, selection: selection)
                }

                PeriodChartCard(
                    title: "Spending Trend",
                    subtitle: "\(category?.spendingTitle ?? "All Categories") · \(interval.rawValue) net spending",
                    buckets: trend, color: category?.chartColor ?? .blue, identifier: "spendingTrendChart"
                ) { bucket in
                    open(bucket, selection: selection)
                }

                SpendingInsightsView(insights: insights)
            }
            .padding()
        }
        .background(Color(uiColor: .systemGroupedBackground))
        .navigationTitle("Trends")
        .onAppear { refreshCalendar() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { refreshCalendar() }
        }
        .onChange(of: referenceMonth) { _, month in
            customMonths = min(customMonths, month.monthOrdinal + 1)
        }
        .sheet(isPresented: $editingCustomRange) {
            CustomRangeEditor(months: $customMonths, maximum: referenceMonth.monthOrdinal + 1)
        }
        .sheet(item: $detail) { request in
            AnalyticsDetailView(request: request)
        }
    }

    private var filterLayout: AnyLayout {
        if dynamicTypeSize.isAccessibilitySize {
            AnyLayout(VStackLayout(alignment: .leading, spacing: 6))
        } else {
            AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
        }
    }

    private func filters(selection: SpendingSelection) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            filterLayout {
                Text("Time Range")
                    .font(.subheadline.weight(.medium))
                if !dynamicTypeSize.isAccessibilitySize { Spacer() }
                Picker("Time Range", selection: $range) {
                    ForEach(TrendRange.allCases) { preset in
                        Text(preset == .custom ? "Custom (\(customMonths) months)" : preset.rawValue)
                            .tag(preset)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .accessibilityIdentifier("trendRange")
            }
            if range == .custom {
                Button("Edit custom range") { editingCustomRange = true }
                    .font(.subheadline)
                    .accessibilityIdentifier("editCustomRange")
            }

            Divider()
            filterLayout {
                Text("Category")
                    .font(.subheadline.weight(.medium))
                if !dynamicTypeSize.isAccessibilitySize { Spacer() }
                Picker("Category", selection: $category) {
                    Text("All Categories").tag(nil as Category?)
                    ForEach(Category.allCases, id: \.self) { category in
                        Text(category.spendingTitle).tag(Optional(category))
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .accessibilityIdentifier("trendCategory")
            }
            Divider()
            Text("Trend Interval")
                .font(.subheadline.weight(.medium))
            Picker("Trend Interval", selection: $interval) {
                ForEach(AnalyticsInterval.allCases) { interval in
                    Text(interval.rawValue).tag(interval)
                }
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("trendInterval")

            Divider()
            AnalyticsInclusionToggle(includeExcluded: $includeExcluded, identifier: "trendIncludeExcludedExpenses")
            Text(selection.dates.spendingTitle)
                .font(.caption)
                .foregroundStyle(.secondary)
                .accessibilityIdentifier("trendDateRange")
            if referenceMonth == today.month && today < referenceMonth.days.upperBound {
                Text("Current month in progress · through today")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .analyticsCard()
        .onChange(of: range) { _, newValue in
            if newValue == .custom { editingCustomRange = true }
        }
    }

    private func open(_ bucket: SpendingBucket, selection: SpendingSelection) {
        detail = AnalyticsDetailRequest(
            title: bucket.period.title,
            selection: selection.replacingDates(with: bucket.period.dates),
            showCategoryTrends: selection.category != nil
        )
    }

    private func refreshCalendar() {
        let now = LedgerDay(.now)
        if referenceMonth == today.month || referenceMonth > now.month { referenceMonth = now.month }
        today = now
    }
}

private struct CustomRangeEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Binding private var months: Int
    @State private var input: String
    @State private var errorMessage: String?
    let maximum: Int

    init(months: Binding<Int>, maximum: Int) {
        _months = months
        _input = State(initialValue: String(months.wrappedValue))
        self.maximum = maximum
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Number of months", text: $input)
                    .keyboardType(.numberPad)
                    .accessibilityIdentifier("customMonthCount")
                if let errorMessage {
                    Label(errorMessage, systemImage: "exclamationmark.circle")
                        .foregroundStyle(.red)
                }
            }
            .navigationTitle("Custom Range")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") {
                        guard let count = Int(input.trimmingCharacters(in: .whitespacesAndNewlines)),
                              (1...maximum).contains(count) else {
                            errorMessage = "Enter a positive number of months within the calendar range."
                            return
                        }
                        months = count
                        dismiss()
                    }
                    .accessibilityIdentifier("applyCustomRange")
                }
            }
        }
    }
}
