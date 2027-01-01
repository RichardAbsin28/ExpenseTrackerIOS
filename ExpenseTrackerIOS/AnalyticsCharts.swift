import SwiftUI
import Charts

extension Category {
    var chartColor: Color {
        switch self {
        case .rentUtilities: .blue
        case .food: .orange
        case .shopping: .pink
        case .subscriptions: .purple
        case .travel: .teal
        case .credits: .gray
        }
    }
}

extension View {
    func analyticsCard() -> some View {
        self
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24))
    }
}

struct AnalyticsInclusionToggle: View {
    @Binding var includeExcluded: Bool
    var identifier = "includeExcludedExpenses"

    var body: some View {
        Toggle("Include excluded expenses", isOn: $includeExcluded)
            .accessibilityIdentifier(identifier)
    }
}

struct MonthNavigation: View {
    @Binding var selectedMonth: LedgerMonth
    let currentMonth: LedgerMonth
    var allowFuture = false

    var body: some View {
        HStack(spacing: 12) {
            Button {
                if let previous = selectedMonth.offset(by: -1) { selectedMonth = previous }
            } label: {
                Image(systemName: "chevron.left")
                    .frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel("Previous month")
            .accessibilityIdentifier("previousMonth")
            .disabled(selectedMonth.offset(by: -1) == nil)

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
                if let next = selectedMonth.offset(by: 1) { selectedMonth = next }
            } label: {
                Image(systemName: "chevron.right")
                    .frame(minWidth: 44, minHeight: 44)
            }
            .accessibilityLabel("Next month")
            .accessibilityIdentifier("nextMonth")
            .disabled((!allowFuture && selectedMonth >= currentMonth) || selectedMonth.offset(by: 1) == nil)
        }
        .buttonStyle(.plain)
    }
}

struct CategoryBreakdownCard: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body) private var chartHeight = 230.0
    let spending: SpendingSummary
    let onSelect: (Category) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Spending by Category")
                .font(.title3.bold())

            if spending.drawableCents > 0 {
                ZStack {
                    Chart(spending.positiveSlices) { slice in
                        SectorMark(angle: .value("Positive net spending", chartValue(slice.cents)),
                                   innerRadius: .ratio(0.68), angularInset: 1)
                            .cornerRadius(3)
                            .foregroundStyle(slice.category.chartColor)
                            .accessibilityLabel(slice.category.spendingTitle)
                            .accessibilityValue(Money.display(cents: slice.cents))
                    }
                    .chartLegend(.hidden)
                    .chartOverlay { proxy in
                        GeometryReader { geometry in
                            Rectangle()
                                .fill(.clear)
                                .contentShape(Rectangle())
                                .gesture(SpatialTapGesture().onEnded { event in
                                    guard let anchor = proxy.plotFrame else { return }
                                    let frame = geometry[anchor]
                                    let radius = min(frame.width, frame.height) / 2
                                    let distance = hypot(event.location.x - frame.midX, event.location.y - frame.midY)
                                    guard distance >= radius * 0.68, distance <= radius else { return }
                                    let location = CGPoint(x: event.location.x - frame.minX,
                                                           y: event.location.y - frame.minY)
                                    let angle = proxy.angle(at: location)
                                    guard let value = proxy.value(atAngle: angle, as: Double.self),
                                          let category = spending.slice(at: value * 100) else { return }
                                    onSelect(category)
                                })
                                .accessibilityHidden(true)
                        }
                    }
                    .accessibilityIdentifier("overviewDonutChart")

                    if !dynamicTypeSize.isAccessibilitySize {
                        VStack(spacing: 4) {
                            Text("Positive net")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(Money.display(cents: spending.drawableCents))
                                .font(.headline.monospacedDigit())
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                        }
                        .frame(maxWidth: chartHeight * 0.6)
                        .allowsHitTesting(false)
                    }
                }
                .frame(height: chartHeight)
                .accessibilityElement(children: .contain)
                if dynamicTypeSize.isAccessibilitySize {
                    Text("Positive net: \(Money.display(cents: spending.drawableCents))")
                        .font(.subheadline.weight(.semibold))
                }
                Text("Shares are based on positive net category totals.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "chart.pie")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                    Text("No positive category spending")
                        .font(.subheadline.weight(.medium))
                    if spending.categoryAmounts.isEmpty {
                        Text("No transactions this month.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
                .accessibilityIdentifier("overviewDonutEmpty")
            }

            CategoryAmountsList(spending: spending, showShares: true, onSelect: onSelect)

            Divider()
            HStack(alignment: .firstTextBaseline) {
                Text("Net Spending")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text(Money.display(cents: spending.netCents))
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .layoutPriority(1)
                    .accessibilityIdentifier("categoryNetTotal")
            }
        }
        .analyticsCard()
    }
}

struct CategoryAmountsList: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let spending: SpendingSummary
    var showShares = false
    var onSelect: ((Category) -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(spending.categoryAmounts) { amount in
                if let onSelect {
                    Button {
                        onSelect(amount.category)
                    } label: {
                        row(amount)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("categoryTotal-\(amount.category.spendingTitle)")
                } else {
                    row(amount)
                        .accessibilityIdentifier("categoryTotal-\(amount.category.spendingTitle)")
                }
            }
        }
    }

    private func row(_ amount: CategoryAmount) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))

        return layout {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Circle()
                    .fill(amount.category.chartColor)
                    .frame(width: 10, height: 10)
                    .accessibilityHidden(true)
                Text(amount.category.spendingTitle)
                    .foregroundStyle(.primary)
            }
            if !dynamicTypeSize.isAccessibilitySize { Spacer(minLength: 8) }
            VStack(alignment: .trailing, spacing: 2) {
                Text(Money.display(cents: amount.cents))
                    .foregroundStyle(.primary)
                    .fontWeight(.semibold)
                    .monospacedDigit()
                if showShares, let share = spending.donutShare(for: amount.category) {
                    Text(share.formatted(.percent.precision(.fractionLength(0...1))))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .layoutPriority(1)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

struct PeriodChartCard: View {
    let title: String
    let subtitle: String
    let buckets: [SpendingBucket]
    var stacked = false
    var color: Color = .blue
    let identifier: String
    var onSelect: ((SpendingBucket) -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title3.bold())
            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)

            PeriodBarsChart(buckets: buckets, stacked: stacked, color: color, onSelect: onSelect)
                .accessibilityIdentifier(identifier)

            if buckets.contains(where: { $0.period.isPartial }) {
                Text("* Partial period or clipped at the selected range.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            if stacked {
                legend
            }

            if let onSelect {
                Menu {
                    ForEach(buckets.reversed()) { bucket in
                        Button {
                            onSelect(bucket)
                        } label: {
                            Text("\(bucket.period.title) · \(Money.display(cents: bucket.summary.netCents))")
                        }
                    }
                } label: {
                    Label("View period transactions", systemImage: "list.bullet")
                        .font(.subheadline.weight(.medium))
                }
                .accessibilityIdentifier("\(identifier)Periods")
            }
        }
        .analyticsCard()
    }

    private var legend: some View {
        let represented = Category.allCases.filter { category in
            buckets.contains { $0.summary.amount(for: category) != 0 }
        }
        return LazyVGrid(columns: [GridItem(.adaptive(minimum: 125), alignment: .leading)], alignment: .leading, spacing: 8) {
            ForEach(represented, id: \.self) { category in
                HStack(spacing: 6) {
                    Circle().fill(category.chartColor).frame(width: 9, height: 9)
                        .accessibilityHidden(true)
                    Text(category.spendingTitle)
                        .font(.caption)
                }
            }
        }
    }
}

private struct PeriodBarsChart: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body) private var height = 200.0
    @ScaledMetric(relativeTo: .caption2) private var scaledAxisLabelWidth = 44.0
    let buckets: [SpendingBucket]
    let stacked: Bool
    let color: Color
    let onSelect: ((SpendingBucket) -> Void)?

    private var visibleCount: Int { min(buckets.count, dynamicTypeSize.isAccessibilitySize ? 3 : 5) }
    private var axisLabelWidth: CGFloat { min(scaledAxisLabelWidth, 68) }
    private var xDomain: ClosedRange<Double> { -0.5...max(0.5, Double(buckets.count) - 0.5) }

    private var yDomain: ClosedRange<Double> {
        var minimum: Decimal = 0
        var maximum: Decimal = 0
        for bucket in buckets {
            if stacked {
                let amounts = bucket.summary.categoryAmounts
                minimum = min(minimum, amounts.filter { $0.cents < 0 }.reduce(0) { $0 + $1.cents })
                maximum = max(maximum, amounts.filter { $0.cents > 0 }.reduce(0) { $0 + $1.cents })
            } else {
                minimum = min(minimum, bucket.summary.netCents)
                maximum = max(maximum, bucket.summary.netCents)
            }
        }
        if minimum == 0 && maximum == 0 { return 0...1 }
        return (chartValue(minimum) * 1.1)...(chartValue(maximum) * 1.1)
    }

    var body: some View {
        Chart {
            ForEach(Array(buckets.enumerated()), id: \.element.id) { index, bucket in
                if stacked {
                    ForEach(bucket.summary.categoryAmounts.filter { $0.cents != 0 }) { amount in
                        BarMark(x: .value("Period", Double(index)),
                                y: .value("Net spending", chartValue(amount.cents)),
                                width: .fixed(24), stacking: .standard)
                            .foregroundStyle(by: .value("Category", amount.category.spendingTitle))
                            .accessibilityLabel("\(bucket.period.title), \(amount.category.spendingTitle)")
                            .accessibilityValue(Money.display(cents: amount.cents))
                    }
                    if bucket.summary.categoryAmounts.allSatisfy({ $0.cents == 0 }) {
                        zeroMark(index: index, bucket: bucket)
                    }
                } else if bucket.summary.netCents == 0 {
                    zeroMark(index: index, bucket: bucket)
                } else {
                    BarMark(x: .value("Period", Double(index)),
                            y: .value("Net spending", chartValue(bucket.summary.netCents)),
                            width: .fixed(24))
                        .cornerRadius(3)
                        .foregroundStyle(color)
                        .accessibilityLabel(bucket.period.title)
                        .accessibilityValue(Money.display(cents: bucket.summary.netCents))
                }
            }
            RuleMark(y: .value("Zero", 0.0))
                .foregroundStyle(.secondary.opacity(0.5))
                .accessibilityHidden(true)
        }
        .chartForegroundStyleScale(domain: Category.allCases.map(\.spendingTitle),
                                   range: Category.allCases.map(\.chartColor))
        .chartLegend(.hidden)
        .chartXScale(domain: xDomain)
        .chartYScale(domain: yDomain)
        .chartScrollableAxes(buckets.count > visibleCount ? .horizontal : [])
        .chartXVisibleDomain(length: Double(max(visibleCount, 1)))
        .chartScrollPosition(initialX: max(-0.5, Double(buckets.count - visibleCount) - 0.5))
        .chartXAxis {
            AxisMarks(values: buckets.indices.map(Double.init)) { value in
                if let index = value.as(Double.self).map(Int.init), buckets.indices.contains(index) {
                    AxisTick()
                    AxisValueLabel(centered: false, anchor: .topLeading, collisionResolution: .disabled) {
                        Text(buckets[index].period.axisTitle)
                            .font(.caption2)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                            .frame(width: axisLabelWidth)
                    }
                    .offset(x: -axisLabelWidth / 2)
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisGridLine()
                AxisValueLabel {
                    if let dollars = value.as(Double.self) {
                        Text(dollars, format: .currency(code: "USD").precision(.fractionLength(0...2)))
                            .font(.caption2)
                    }
                }
            }
        }
        .chartOverlay { proxy in
            if let onSelect {
                GeometryReader { geometry in
                    Rectangle()
                        .fill(.clear)
                        .contentShape(Rectangle())
                        .gesture(SpatialTapGesture().onEnded { event in
                            guard let anchor = proxy.plotFrame else { return }
                            let frame = geometry[anchor]
                            let viewport = proxy.plotContainerFrame.map { geometry[$0] } ?? frame
                            guard viewport.contains(event.location),
                                  let position = proxy.value(atX: event.location.x - frame.minX, as: Double.self) else { return }
                            let index = Int(position.rounded())
                            guard buckets.indices.contains(index) else { return }
                            onSelect(buckets[index])
                        })
                        .accessibilityHidden(true)
                }
            }
        }
        .frame(height: height)
        .id(buckets.map(\.id))
    }

    private func zeroMark(index: Int, bucket: SpendingBucket) -> some ChartContent {
        PointMark(x: .value("Period", Double(index)), y: .value("Net spending", 0.0))
            .symbolSize(22)
            .foregroundStyle(.secondary)
            .accessibilityLabel(bucket.period.title)
            .accessibilityValue(Money.display(cents: 0))
    }
}

private func chartValue(_ cents: Decimal) -> Double {
    NSDecimalNumber(decimal: cents / 100).doubleValue
}
