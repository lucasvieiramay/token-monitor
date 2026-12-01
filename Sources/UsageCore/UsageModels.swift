import Foundation

public struct UsageWindow: Equatable, Sendable {
    public let utilization: Double
    public let resetsAt: Date?
    public init(utilization: Double, resetsAt: Date?) {
        self.utilization = utilization
        self.resetsAt = resetsAt
    }
}

public struct ModelLimit: Equatable, Sendable, Identifiable {
    public let name: String
    public let window: UsageWindow
    public var id: String { name }
    public init(name: String, window: UsageWindow) { self.name = name; self.window = window }
}

public struct UsageSnapshot: Equatable, Sendable {
    public let fiveHour: UsageWindow?
    public let sevenDay: UsageWindow?
    public let perModel: [ModelLimit]
    public let fetchedAt: Date
    public init(fiveHour: UsageWindow?, sevenDay: UsageWindow?, perModel: [ModelLimit], fetchedAt: Date) {
        self.fiveHour = fiveHour; self.sevenDay = sevenDay; self.perModel = perModel; self.fetchedAt = fetchedAt
    }
}

public struct InvalidUsageResponse: Error {}

public enum UsageParser {
    public static func parse(_ data: Data, fetchedAt: Date = Date()) throws -> UsageSnapshot {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw InvalidUsageResponse()
        }
        let prefix = "seven_day_"
        let perModel = root.keys
            .filter { $0.hasPrefix(prefix) }
            .sorted()
            .compactMap { key -> ModelLimit? in
                guard let w = window(root[key]) else { return nil }
                let raw = key.dropFirst(prefix.count).replacingOccurrences(of: "_", with: " ")
                return ModelLimit(name: raw.prefix(1).uppercased() + raw.dropFirst(), window: w)
            }
        return UsageSnapshot(fiveHour: window(root["five_hour"]), sevenDay: window(root["seven_day"]),
                             perModel: perModel, fetchedAt: fetchedAt)
    }

    static func window(_ value: Any?) -> UsageWindow? {
        guard let dict = value as? [String: Any],
              let util = (dict["utilization"] as? NSNumber)?.doubleValue else { return nil }
        return UsageWindow(utilization: util, resetsAt: (dict["resets_at"] as? String).flatMap(parseDate))
    }

    public static func parseDate(_ s: String) -> Date? {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = f.date(from: s) { return d }
        f.formatOptions = [.withInternetDateTime]
        return f.date(from: s)
    }
}
