import Foundation

final class CodexClient {

    static let shared = CodexClient()
    private init() {}

    private let authURL = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent(".codex/auth.json")

    // MARK: - Connection state

    var isConnected: Bool { readAccessToken() != nil }

    func disconnect() {
        guard var json = readJSON(),
              var tokens = json["tokens"] as? [String: Any]
        else { return }
        tokens.removeValue(forKey: "access_token")
        tokens.removeValue(forKey: "refresh_token")
        json["tokens"] = tokens
        if let data = try? JSONSerialization.data(withJSONObject: json, options: .prettyPrinted) {
            try? data.write(to: authURL)
        }
    }

    // MARK: - Fetch

    func fetchUsage() async -> CodexUsageData? {
        guard let token = readAccessToken() else { return nil }

        var req = URLRequest(url: URL(string: "https://chatgpt.com/backend-api/wham/usage")!)
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        req.timeoutInterval = 15

        guard let (data, response) = try? await URLSession.shared.data(for: req),
              let http = response as? HTTPURLResponse,
              http.statusCode == 200,
              let decoded = try? JSONDecoder().decode(CodexUsageResponse.self, from: data)
        else { return nil }

        let rl = decoded.rateLimit
        return CodexUsageData(
            primary: rl?.primaryWindow.map {
                UsageInfo(percentage: max(0, min(100, $0.usedPercent)),
                          resetsAt: Date(timeIntervalSince1970: TimeInterval($0.resetAt)),
                          windowSeconds: $0.limitWindowSeconds)
            } ?? nil,
            secondary: rl?.secondaryWindow.map {
                UsageInfo(percentage: max(0, min(100, $0.usedPercent)),
                          resetsAt: Date(timeIntervalSince1970: TimeInterval($0.resetAt)),
                          windowSeconds: $0.limitWindowSeconds)
            } ?? nil
        )
    }

    // MARK: - Helpers

    private func readAccessToken() -> String? {
        guard let tokens = readJSON()?["tokens"] as? [String: Any],
              let token = tokens["access_token"] as? String,
              !token.isEmpty
        else { return nil }
        return token
    }

    private func readJSON() -> [String: Any]? {
        guard let data = try? Data(contentsOf: authURL),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else { return nil }
        return json
    }
}
