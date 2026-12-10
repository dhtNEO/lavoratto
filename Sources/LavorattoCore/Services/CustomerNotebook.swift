import Foundation

public struct CustomerProfile: Identifiable, Sendable, Equatable {
    public let id: String
    public let displayName: String
    public let ordersCount: Int
    public let totalSpent: Double
    public let lastOrderDate: Date
    public let favoriteAroma: String
    public let favoriteSummaryLine: String
    public let preferredChannel: SalesChannel
    public let lastOrderId: UUID
    public let lastProductName: String
    public let lastCustomizationSummary: String

    public init(
        id: String,
        displayName: String,
        ordersCount: Int,
        totalSpent: Double,
        lastOrderDate: Date,
        favoriteAroma: String,
        favoriteSummaryLine: String,
        preferredChannel: SalesChannel,
        lastOrderId: UUID,
        lastProductName: String,
        lastCustomizationSummary: String
    ) {
        self.id = id
        self.displayName = displayName
        self.ordersCount = ordersCount
        self.totalSpent = totalSpent
        self.lastOrderDate = lastOrderDate
        self.favoriteAroma = favoriteAroma
        self.favoriteSummaryLine = favoriteSummaryLine
        self.preferredChannel = preferredChannel
        self.lastOrderId = lastOrderId
        self.lastProductName = lastProductName
        self.lastCustomizationSummary = lastCustomizationSummary
    }
}

public enum CustomerNotebook: Sendable {
    public static func buildProfiles(from orders: [OrderSnapshot]) -> [CustomerProfile] {
        var grouped: [String: [OrderSnapshot]] = [:]

        for order in orders {
            let trimmed = order.customerName.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }
            let key = trimmed.lowercased()
            guard key != "cliente lavoratto" && key != "cliente do ateliê" && key != "cliente" else { continue }
            grouped[key, default: []].append(order)
        }

        var profiles: [CustomerProfile] = []
        for (key, group) in grouped {
            let sortedByDate = group.sorted { $0.effectiveDate > $1.effectiveDate }
            guard let latest = sortedByDate.first else { continue }

            let totalSpent = sortedByDate.reduce(0.0) { $0 + $1.grossAmount }

            // Extract aroma from customizationSummary's first segment, falling back to productName
            var aromaCounts: [String: Int] = [:]
            var aromaLatestDate: [String: Date] = [:]
            var channelCounts: [SalesChannel: Int] = [:]

            for order in sortedByDate {
                channelCounts[order.channel, default: 0] += 1
                let aroma = extractAroma(from: order)
                aromaCounts[aroma, default: 0] += max(1, order.quantity)
                if let existingDate = aromaLatestDate[aroma] {
                    if order.effectiveDate > existingDate {
                        aromaLatestDate[aroma] = order.effectiveDate
                    }
                } else {
                    aromaLatestDate[aroma] = order.effectiveDate
                }
            }

            let favoriteAroma = aromaCounts.max { lhs, rhs in
                if lhs.value != rhs.value { return lhs.value < rhs.value }
                return (aromaLatestDate[lhs.key] ?? .distantPast) < (aromaLatestDate[rhs.key] ?? .distantPast)
            }?.key ?? latest.productName

            let preferredChannel = channelCounts.max { $0.value < $1.value }?.key ?? latest.channel

            profiles.append(
                CustomerProfile(
                    id: key,
                    displayName: latest.customerName.trimmingCharacters(in: .whitespacesAndNewlines),
                    ordersCount: sortedByDate.count,
                    totalSpent: totalSpent,
                    lastOrderDate: latest.effectiveDate,
                    favoriteAroma: favoriteAroma,
                    favoriteSummaryLine: "Gosta de \(favoriteAroma)",
                    preferredChannel: preferredChannel,
                    lastOrderId: latest.id,
                    lastProductName: latest.productName,
                    lastCustomizationSummary: latest.customizationSummary
                )
            )
        }

        return profiles.sorted { $0.lastOrderDate > $1.lastOrderDate }
    }

    private static func extractAroma(from order: OrderSnapshot) -> String {
        let raw = order.customizationSummary.trimmingCharacters(in: .whitespacesAndNewlines)
        if !raw.isEmpty {
            let parts = raw
                .replacingOccurrences(of: "•", with: "·")
                .split(separator: "·")
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            if let first = parts.first {
                return first
                    .replacingOccurrences(of: "Essência ", with: "")
                    .trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        return order.productName
    }
}
