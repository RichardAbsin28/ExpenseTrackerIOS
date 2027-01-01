import SwiftUI

struct SpendingInsightsView: View {
    let insights: SpendingInsights

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Average Monthly Spending")
                    .font(.title3.bold())
                Text("Across \(insights.monthCount) selected months, including months with zero spending." +
                     (insights.hasPartialMonth ? " Includes a partial month." : ""))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ForEach(insights.categoryAverages) { average in
                    InsightAmountRow(title: average.category.spendingTitle, cents: average.cents)
                        .accessibilityIdentifier("averageCategory-\(average.category.spendingTitle)")
                }
                Divider()
                InsightAmountRow(title: "Average net spending", cents: insights.monthlyAverageCents)
                    .accessibilityIdentifier("averageNetSpending")
            }
            .analyticsCard()

            VStack(alignment: .leading, spacing: 8) {
                Text("Year to Date")
                    .font(.title3.bold())
                Text(insights.yearToDateDates.spendingTitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(Money.display(cents: insights.yearToDateCents))
                    .font(.title2.bold().monospacedDigit())
                    .accessibilityIdentifier("yearToDateSpending")
            }
            .analyticsCard()

            comparisonCard(title: "Compared with Prior Month", comparison: insights.priorMonth,
                           identifier: "priorMonthComparison")
            comparisonCard(title: "Same Elapsed Period", comparison: insights.sameElapsedPeriod,
                           identifier: "sameElapsedComparison")
        }
    }

    private func comparisonCard(title: String, comparison: SpendingComparison?,
                                identifier: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title3.bold())
            if let comparison {
                if let change = comparison.change {
                    Text((change > 0 ? "+" : "") + change.formatted(.percent.precision(.fractionLength(0...2))))
                        .font(.title2.bold().monospacedDigit())
                        .accessibilityIdentifier(identifier + "Change")
                    if comparison.priorCents < 0 {
                        Text("Change relative to the magnitude of prior net spending.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Text("Percentage unavailable · prior net spending was $0.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier(identifier + "Change")
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text("Reference period")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(comparison.currentDates.spendingTitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(Money.display(cents: comparison.currentCents))
                        .font(.headline.monospacedDigit())
                        .accessibilityIdentifier(identifier + "Current")
                }
                Divider()
                VStack(alignment: .leading, spacing: 4) {
                    Text("Previous period")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(comparison.priorDates.spendingTitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(Money.display(cents: comparison.priorCents))
                        .font(.headline.monospacedDigit())
                        .accessibilityIdentifier(identifier + "Prior")
                }
            } else {
                Text("No earlier month available.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .analyticsCard()
        .accessibilityIdentifier(identifier)
    }
}

private struct InsightAmountRow: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let title: String
    let cents: Decimal

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
        layout {
            Text(title)
            if !dynamicTypeSize.isAccessibilitySize { Spacer(minLength: 8) }
            Text(Money.display(cents: cents))
                .fontWeight(.semibold)
                .monospacedDigit()
                .layoutPriority(1)
        }
        .font(.subheadline)
        .accessibilityElement(children: .combine)
    }
}
