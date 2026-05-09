import Foundation

class UsageViewModel: ObservableObject {

    enum State {
        case loading, noToken, error, loaded
    }

    @Published var state: State = .loading
    @Published var fiveHour: UsageInfo?
    @Published var sevenDay: UsageInfo?
    @Published var sevenDayOpus: UsageInfo?
    @Published var lastUpdate: Date?

    @Published var claudeAvailable = false
    @Published var claudeEnabled = AppPreferences.claudeEnabled

    @Published var codexPrimary: UsageInfo?
    @Published var codexSecondary: UsageInfo?
    @Published var codexAvailable = false
    @Published var codexEnabled = AppPreferences.codexEnabled

    // Toggled on popover open to force fresh reset-time rendering
    @Published var displayDate = Date()
}
