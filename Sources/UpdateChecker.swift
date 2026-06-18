import AppKit
import Foundation

struct UpdateInfo {
    let currentVersion: String
    let latestVersion: String
    let releaseURL: URL
    let downloadURL: URL?

    var isNewer: Bool {
        Self.compareVersions(latestVersion, currentVersion) == .orderedDescending
    }

    private static func compareVersions(_ lhs: String, _ rhs: String) -> ComparisonResult {
        let l = versionComponents(lhs)
        let r = versionComponents(rhs)
        let count = max(l.count, r.count)
        for i in 0..<count {
            let a = i < l.count ? l[i] : 0
            let b = i < r.count ? r[i] : 0
            if a < b { return .orderedAscending }
            if a > b { return .orderedDescending }
        }
        return .orderedSame
    }

    private static func versionComponents(_ version: String) -> [Int] {
        version
            .trimmingCharacters(in: CharacterSet(charactersIn: "vV"))
            .split { !$0.isNumber }
            .map { Int($0) ?? 0 }
    }
}

enum UpdateCheckError: Error {
    case invalidURL
    case invalidResponse
    case missingReleaseURL
}

final class UpdateChecker {

    static let shared = UpdateChecker()

    private let latestReleaseURL =
        URL(string: "https://api.github.com/repos/public-afant/claude-codex-usage-menubar/releases/latest")

    private init() {}

    var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0.0.0"
    }

    func check() async throws -> UpdateInfo {
        guard let url = latestReleaseURL else { throw UpdateCheckError.invalidURL }

        var request = URLRequest(url: url)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("ClaudeCodexUsage/\(currentVersion)", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 15

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse,
              (200..<300).contains(http.statusCode)
        else { throw UpdateCheckError.invalidResponse }

        let release = try JSONDecoder().decode(GitHubRelease.self, from: data)
        guard let releaseURL = URL(string: release.htmlURL) else {
            throw UpdateCheckError.missingReleaseURL
        }

        let downloadURL = release.assets
            .first { $0.name.hasSuffix(".dmg") }
            .flatMap { URL(string: $0.browserDownloadURL) }

        return UpdateInfo(
            currentVersion: currentVersion,
            latestVersion: release.tagName.trimmingCharacters(in: CharacterSet(charactersIn: "vV")),
            releaseURL: releaseURL,
            downloadURL: downloadURL
        )
    }

    @MainActor
    func openRelease(_ info: UpdateInfo) {
        NSWorkspace.shared.open(info.releaseURL)
    }
}

private struct GitHubRelease: Codable {
    let tagName: String
    let htmlURL: String
    let assets: [GitHubReleaseAsset]

    enum CodingKeys: String, CodingKey {
        case tagName = "tag_name"
        case htmlURL = "html_url"
        case assets
    }
}

private struct GitHubReleaseAsset: Codable {
    let name: String
    let browserDownloadURL: String

    enum CodingKeys: String, CodingKey {
        case name
        case browserDownloadURL = "browser_download_url"
    }
}
