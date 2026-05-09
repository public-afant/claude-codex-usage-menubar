import Foundation
import WebKit

@MainActor
final class ClaudeWebClient: NSObject, WKNavigationDelegate, WKScriptMessageHandler {

    static let shared = ClaudeWebClient()

    private let webView: WKWebView
    private var pendingFetch:    CheckedContinuation<UsageData?, Never>?
    private var pendingOrgId:    CheckedContinuation<String?, Never>?
    private var navContinuation: CheckedContinuation<Void, Never>?
    private var isLoginPending = false

    private var orgId: String? {
        get { UserDefaults.standard.string(forKey: "claudeOrgId") }
        set { UserDefaults.standard.set(newValue, forKey: "claudeOrgId") }
    }

    var onLoginRequired: (() -> Void)?
    var onLoginSuccess:  (() -> Void)?

    private var loginPollTimer: Timer?

    private override init() {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = WKWebsiteDataStore.default()

        let script = WKUserScript(source: """
            Object.defineProperty(navigator, 'webdriver', { get: () => undefined });
            window.chrome = { runtime: {} };
        """, injectionTime: .atDocumentStart, forMainFrameOnly: false)

        let ucc = WKUserContentController()
        ucc.addUserScript(script)
        config.userContentController = ucc

        webView = WKWebView(frame: .zero, configuration: config)
        super.init()

        webView.navigationDelegate = self
        webView.customUserAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.6 Safari/605.1.15"

        ucc.add(self, name: "usageResult")
        ucc.add(self, name: "orgResult")
    }

    var webViewForLogin: WKWebView { webView }

    // MARK: - Public

    func fetchUsage() async -> UsageData? {
        if webView.url?.host != "claude.ai" {
            await navigateToRoot()
        }

        let url = webView.url?.absoluteString ?? ""
        guard webView.url?.host == "claude.ai", !url.contains("/login") else {
            onLoginRequired?()
            return nil
        }

        if orgId == nil {
            orgId = await fetchOrgId()
        }

        guard let orgId else {
            onLoginRequired?()
            return nil
        }

        return await callUsageAPI(orgId: orgId)
    }

    func login() {
        isLoginPending = true
        orgId = nil
        webView.load(URLRequest(url: URL(string: "https://claude.ai/login")!))
        startLoginPolling()
    }

    private func startLoginPolling() {
        loginPollTimer?.invalidate()
        loginPollTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.isLoginPending else {
                    self?.loginPollTimer?.invalidate()
                    return
                }
                let url  = self.webView.url?.absoluteString ?? ""
                let host = self.webView.url?.host ?? ""
                guard host == "claude.ai", !url.contains("/login") else { return }

                self.isLoginPending = false
                self.loginPollTimer?.invalidate()
                self.loginPollTimer = nil
                self.orgId = await self.fetchOrgId()
                self.onLoginSuccess?()
            }
        }
    }

    func logout() async {
        orgId = nil
        let store = WKWebsiteDataStore.default()
        let types = WKWebsiteDataStore.allWebsiteDataTypes()
        let records = await store.dataRecords(ofTypes: types)
        await store.removeData(ofTypes: types, for: records)
    }

    // MARK: - Navigation

    private func navigateToRoot() async {
        await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
            navContinuation = cont
            webView.load(URLRequest(url: URL(string: "https://claude.ai/")!))
        }
    }

    nonisolated func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        Task { @MainActor in
            let url  = webView.url?.absoluteString ?? ""
            let host = webView.url?.host ?? ""

            navContinuation?.resume()
            navContinuation = nil

            if isLoginPending && host == "claude.ai" && !url.contains("/login") {
                isLoginPending = false
                orgId = await fetchOrgId()
                onLoginSuccess?()
            }
        }
    }

    nonisolated func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        Task { @MainActor in
            navContinuation?.resume(); navContinuation = nil
            pendingFetch?.resume(returning: nil); pendingFetch = nil
        }
    }

    nonisolated func webView(_ webView: WKWebView,
                             didFailProvisionalNavigation navigation: WKNavigation!,
                             withError error: Error) {
        Task { @MainActor in
            navContinuation?.resume(); navContinuation = nil
            pendingFetch?.resume(returning: nil); pendingFetch = nil
        }
    }

    // MARK: - JS message handler

    nonisolated func userContentController(_ ucc: WKUserContentController,
                                           didReceive message: WKScriptMessage) {
        Task { @MainActor in
            switch message.name {
            case "usageResult": handleUsageResult(message)
            case "orgResult":   handleOrgResult(message)
            default: break
            }
        }
    }

    private func handleUsageResult(_ message: WKScriptMessage) {
        guard let body = message.body as? String,
              let data = body.data(using: .utf8)
        else {
            pendingFetch?.resume(returning: nil); pendingFetch = nil
            return
        }
        if let decoded = try? JSONDecoder().decode(UsageResponse.self, from: data) {
            pendingFetch?.resume(returning: UsageData(
                fiveHour:     decoded.fiveHour.flatMap(Self.parseBlock),
                sevenDay:     decoded.sevenDay.flatMap(Self.parseBlock),
                sevenDayOpus: decoded.sevenDayOpus.flatMap(Self.parseBlock)
            ))
        } else {
            pendingFetch?.resume(returning: nil)
        }
        pendingFetch = nil
    }

    private func handleOrgResult(_ message: WKScriptMessage) {
        guard let body = message.body as? String,
              let data = body.data(using: .utf8),
              let arr  = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]],
              let uuid = arr.first?["uuid"] as? String
        else {
            pendingOrgId?.resume(returning: nil); pendingOrgId = nil
            return
        }
        pendingOrgId?.resume(returning: uuid)
        pendingOrgId = nil
    }

    // MARK: - Org ID

    private func fetchOrgId() async -> String? {
        return await withCheckedContinuation { cont in
            pendingOrgId = cont
            Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: 10_000_000_000)
                guard let self, self.pendingOrgId != nil else { return }
                self.pendingOrgId?.resume(returning: nil)
                self.pendingOrgId = nil
            }
            let js = """
            fetch('/api/organizations',{credentials:'include',headers:{'Accept':'application/json'}})
            .then(r=>r.text())
            .then(t=>webkit.messageHandlers.orgResult.postMessage(t))
            .catch(()=>webkit.messageHandlers.orgResult.postMessage('[]'));
            """
            webView.evaluateJavaScript(js, completionHandler: nil)
        }
    }

    // MARK: - Usage API

    private func callUsageAPI(orgId: String) async -> UsageData? {
        return await withCheckedContinuation { cont in
            pendingFetch = cont
            Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: 15_000_000_000)
                guard let self, self.pendingFetch != nil else { return }
                self.pendingFetch?.resume(returning: nil)
                self.pendingFetch = nil
            }
            let js = """
            fetch('/api/organizations/\(orgId)/usage',{credentials:'include',headers:{'Accept':'application/json'}})
            .then(r=>r.text())
            .then(t=>webkit.messageHandlers.usageResult.postMessage(t))
            .catch(()=>webkit.messageHandlers.usageResult.postMessage('{}'));
            """
            webView.evaluateJavaScript(js, completionHandler: nil)
        }
    }

    // MARK: - Usage block parser

    static func parseBlock(_ block: UsageBlock) -> UsageInfo? {
        guard let raw = block.effectiveUtilization else { return nil }
        var date: Date?
        if let rawDate = block.resetsAt ?? block.resetAt {
            let f1 = ISO8601DateFormatter()
            f1.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            let f2 = ISO8601DateFormatter()
            f2.formatOptions = [.withInternetDateTime]
            date = f1.date(from: rawDate) ?? f2.date(from: rawDate)
        }
        return UsageInfo(percentage: max(0, min(100, Int(raw))), resetsAt: date)
    }
}
