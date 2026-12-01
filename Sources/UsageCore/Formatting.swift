import Foundation

public enum UsageLevel: Equatable, Sendable {
    case normal, warning, critical
    public init(percent: Double) {
        if percent >= 95 { self = .critical }
        else if percent >= 80 { self = .warning }
        else { self = .normal }
    }
}

public enum ResetFormatter {
    public static func relative(until date: Date, now: Date) -> String {
        let seconds = date.timeIntervalSince(now)
        guard seconds > 0 else { return "agora" }
        let minutes = Int((seconds / 60).rounded(.up))
        if minutes < 60 { return "\(minutes) min" }
        let hours = minutes / 60
        if hours < 24 { return "\(hours)h" + String(format: "%02d", minutes % 60) }
        return "\(hours / 24)d \(hours % 24)h"
    }

    public static func absolute(_ date: Date, now: Date, calendar: Calendar = .current) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "pt_BR")
        f.timeZone = calendar.timeZone
        f.dateFormat = calendar.isDate(date, inSameDayAs: now) ? "'às' HH:mm" : "EEE 'às' HH:mm"
        return f.string(from: date)
    }

    public static func describe(_ date: Date?, now: Date, calendar: Calendar = .current) -> String? {
        guard let date else { return nil }
        return "reseta em \(relative(until: date, now: now)) (\(absolute(date, now: now, calendar: calendar)))"
    }
}

public enum AgeFormatter {
    public static func describe(since date: Date, now: Date) -> String {
        let minutes = Int(now.timeIntervalSince(date) / 60)
        if minutes < 1 { return "agora há pouco" }
        if minutes < 60 { return "há \(minutes) min" }
        return "há \(minutes / 60)h"
    }

    public static func untilDescription(_ date: Date, now: Date = Date()) -> String {
        "em " + ResetFormatter.relative(until: date, now: now)
    }
}
