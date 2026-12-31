import Foundation

enum MerchantName {
    private static let statementPrefixes = [
        ["debit", "card", "purchase"], ["pos", "debit", "purchase"],
        ["pos", "purchase"], ["card", "purchase"], ["purchase", "at"],
        ["checkcard"], ["purchase"], ["tst"], ["sq"], ["sp"], ["paypal"], ["pp"]
    ]

    static func normalize(_ name: String) -> String {
        let folded = name.folding(options: [.caseInsensitive, .diacriticInsensitive],
                                  locale: Locale(identifier: "en_US_POSIX"))
            .replacingOccurrences(of: "'", with: "")
            .replacingOccurrences(of: "’", with: "")
            .replacingOccurrences(of: "+", with: " plus ")
            .lowercased()
        var words = folded.split { !$0.isLetter && !$0.isNumber }.map(String.init)
        while let prefix = statementPrefixes.first(where: {
            words.count > $0.count && words.starts(with: $0)
        }) {
            words.removeFirst(prefix.count)
        }
        return words.joined(separator: " ")
    }
}

struct MerchantConfirmation {
    let name: String
    let category: Category
    let confirmedAt: Date?
    let dayKey: Int

    fileprivate var recency: ConfirmationRecency {
        ConfirmationRecency(confirmedAt: confirmedAt, dayKey: dayKey)
    }
}

private struct ConfirmationRecency: Comparable {
    let confirmedAt: Date?
    let dayKey: Int

    static func < (lhs: Self, rhs: Self) -> Bool {
        switch (lhs.confirmedAt, rhs.confirmedAt) {
        case let (left?, right?) where left != right: return left < right
        case (nil, .some): return true
        case (.some, nil): return false
        default: return lhs.dayKey < rhs.dayKey
        }
    }
}

struct CategorySuggestion: Equatable {
    enum Source: Equatable {
        case history, merchant, keyword

        var label: String {
            switch self {
            case .history: "Suggested from your history"
            case .merchant, .keyword: "Suggested category"
            }
        }
    }

    let category: Category
    let source: Source
}

enum CategorySuggestions {
    private struct Rule {
        let phrase: String
        let category: Category
    }

    private static let merchantRules: [Rule] = {
        MerchantCatalog.workbook.merging(MerchantCatalog.common) { $0 + $1 }
            .flatMap { category, names in
                names.map { Rule(phrase: MerchantName.normalize($0), category: category) }
            }
            .sorted {
                if $0.phrase.count != $1.phrase.count { return $0.phrase.count > $1.phrase.count }
                if $0.phrase != $1.phrase { return $0.phrase < $1.phrase }
                return $0.category.rawValue < $1.category.rawValue
            }
    }()

    /// More specific purchase and subscription phrases precede general food, travel, and retail terms.
    private static let keywords: [(Category, [String])] = [
        (.shopping, ["coffee table", "coffee maker", "tea kettle", "tea set"]),
        (.rentUtilities, ["base rent", "rent", "electricity", "water heating", "water bill",
                          "sewer", "internet", "utilities", "utility", "trash pick up", "valet trash", "gas bill"]),
        (.subscriptions, ["subscription", "membership", "monthly plan", "annual plan",
                          "piano lessons", "iphone installment"]),
        (.food, ["coffee", "cafe", "tea", "boba", "pizza", "burger", "burgers", "sushi",
                 "ramen", "dinner", "lunch", "breakfast", "bakery", "restaurant", "groceries", "grocery"]),
        (.travel, ["flight", "airfare", "hotel", "ride share", "rideshare", "transit", "train",
                   "airport", "tickets", "uber", "lyft"]),
        (.shopping, ["clothing", "apparel", "shoes", "sneakers", "electronics", "shirt",
                     "pants", "guitar strings", "gift"])
    ]

    static func suggest(for name: String, history: [MerchantConfirmation]) -> CategorySuggestion? {
        let normalized = MerchantName.normalize(name)
        guard !normalized.isEmpty else { return nil }

        let confirmed = history.filter {
            $0.category != .credits && MerchantName.normalize($0.name) == normalized
        }
        if let category = mostFrequentlyConfirmed(confirmed) {
            return CategorySuggestion(category: category, source: .history)
        }

        if let rule = merchantRules.first(where: {
            normalized == $0.phrase || normalized.hasPrefix($0.phrase + " ")
        }) {
            return CategorySuggestion(category: rule.category, source: .merchant)
        }

        let padded = " " + normalized + " "
        for (category, phrases) in keywords {
            if phrases.contains(where: { padded.contains(" " + $0 + " ") }) {
                return CategorySuggestion(category: category, source: .keyword)
            }
        }
        return nil
    }

    private static func mostFrequentlyConfirmed(_ confirmations: [MerchantConfirmation]) -> Category? {
        let groups = Dictionary(grouping: confirmations, by: \.category)
        let votes = groups.map { category, values in
            (category: category, count: values.count, latest: values.map(\.recency).max()!)
        }
        return votes.max { left, right in
            if left.count != right.count { return left.count < right.count }
            if left.latest != right.latest { return left.latest < right.latest }
            return left.category.rawValue > right.category.rawValue
        }?.category
    }
}
