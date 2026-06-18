import AppKit
import Foundation

// MARK: - API Response

struct UsageBlock: Codable {
    let utilization:    Double?
    let utilizationPct: Double?
    let resetsAt:       String?
    let resetAt:        String?

    enum CodingKeys: String, CodingKey {
        case utilization
        case utilizationPct = "utilization_pct"
        case resetsAt = "resets_at"
        case resetAt  = "reset_at"
    }

    var effectiveUtilization: Double? { utilization ?? utilizationPct }
}

struct UsageResponse: Codable {
    let fiveHour:    UsageBlock?
    let sevenDay:    UsageBlock?

    enum CodingKeys: String, CodingKey {
        case fiveHour     = "five_hour"
        case sevenDay     = "seven_day"
    }
}

// MARK: - Domain Models

struct UsageInfo {
    let percentage: Int
    let resetsAt:   Date?
    let windowSeconds: Int?

    init(percentage: Int, resetsAt: Date?, windowSeconds: Int? = nil) {
        self.percentage = percentage
        self.resetsAt = resetsAt
        self.windowSeconds = windowSeconds
    }
}

struct UsageData {
    let fiveHour:    UsageInfo?
    let sevenDay:    UsageInfo?
}

// MARK: - Codex API Response

struct CodexRateLimitWindow: Codable {
    let usedPercent: Int
    let limitWindowSeconds: Int
    let resetAt: Int

    enum CodingKeys: String, CodingKey {
        case usedPercent = "used_percent"
        case limitWindowSeconds = "limit_window_seconds"
        case resetAt = "reset_at"
    }
}

struct CodexRateLimit: Codable {
    let primaryWindow: CodexRateLimitWindow?
    let secondaryWindow: CodexRateLimitWindow?

    enum CodingKeys: String, CodingKey {
        case primaryWindow = "primary_window"
        case secondaryWindow = "secondary_window"
    }
}

struct CodexUsageResponse: Codable {
    let rateLimit: CodexRateLimit?

    enum CodingKeys: String, CodingKey {
        case rateLimit = "rate_limit"
    }
}

struct CodexUsageData {
    let primary: UsageInfo?
    let secondary: UsageInfo?
}

// MARK: - Preferences

struct AppPreferences {

    // MARK: Service toggles

    static var claudeEnabled: Bool {
        get { UserDefaults.standard.object(forKey: "pref_claude_enabled") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "pref_claude_enabled") }
    }
    static var codexEnabled: Bool {
        get { UserDefaults.standard.object(forKey: "pref_codex_enabled") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "pref_codex_enabled") }
    }

    // MARK: Updates

    static var automaticUpdateChecks: Bool {
        get { UserDefaults.standard.object(forKey: "pref_auto_update_checks") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "pref_auto_update_checks") }
    }

    static var lastUpdateCheckAt: Date? {
        get { UserDefaults.standard.object(forKey: "pref_last_update_check_at") as? Date }
        set { UserDefaults.standard.set(newValue, forKey: "pref_last_update_check_at") }
    }

    // MARK: Claude bar toggles

    static var claudeFiveHourEnabled: Bool {
        get { UserDefaults.standard.object(forKey: "pref_claude_5h") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "pref_claude_5h") }
    }
    static var claudeSevenDayEnabled: Bool {
        get { UserDefaults.standard.object(forKey: "pref_claude_7d") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "pref_claude_7d") }
    }

    // MARK: Codex bar toggles

    static var codexPrimaryEnabled: Bool {
        get { UserDefaults.standard.object(forKey: "pref_codex_primary") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "pref_codex_primary") }
    }
    static var codexSecondaryEnabled: Bool {
        get { UserDefaults.standard.object(forKey: "pref_codex_secondary") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "pref_codex_secondary") }
    }

    // MARK: Colors

    static var claudeBarColor: NSColor {
        get { color(forKey: "pref_claude_bar_color") ?? NSColor(red: 0.96, green: 0.77, blue: 0.0, alpha: 1) }
        set { save(color: newValue, forKey: "pref_claude_bar_color"); NotificationCenter.default.post(name: .prefsChanged, object: nil) }
    }
    static var codexBarColor: NSColor {
        get { color(forKey: "pref_codex_bar_color") ?? .systemBlue }
        set { save(color: newValue, forKey: "pref_codex_bar_color"); NotificationCenter.default.post(name: .prefsChanged, object: nil) }
    }

    // Legacy alias used by UsageBarView
    static var barColor: NSColor {
        get { claudeBarColor }
        set { claudeBarColor = newValue }
    }

    // MARK: Private helpers

    private static func color(forKey key: String) -> NSColor? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? NSKeyedUnarchiver.unarchivedObject(ofClass: NSColor.self, from: data)
    }

    private static func save(color: NSColor, forKey key: String) {
        let data = try? NSKeyedArchiver.archivedData(withRootObject: color, requiringSecureCoding: false)
        UserDefaults.standard.set(data, forKey: key)
    }
}
