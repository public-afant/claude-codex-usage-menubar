import AppKit
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate {

    private var statusItem: NSStatusItem!
    private var barView: UsageBarView!
    private var popover: NSPopover!
    private var settingsWindowController: SettingsWindowController?
    private var claudeLoginWindow: LoginWindowController?
    private var refreshTimer: Timer?
    private var codexFileSource: DispatchSourceFileSystemObject?
    private let vm = UsageViewModel()

    private static let viewH: CGFloat = 22

    // MARK: - Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        setupStatusItem()
        setupPopover()
        setupWebClient()
        setupSettings()
        fetchAndUpdate()
        checkForUpdatesIfNeeded()

        refreshTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.fetchAndUpdate() }
        }

        setupCodexFileWatcher()
    }

    private func setupCodexFileWatcher() {
        let authURL = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".codex/auth.json")

        // 파일이 없으면 디렉토리 감시
        let watchPath = FileManager.default.fileExists(atPath: authURL.path)
            ? authURL.path
            : authURL.deletingLastPathComponent().path

        let fd = open(watchPath, O_EVTONLY)
        guard fd >= 0 else { return }

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: [.write, .rename, .attrib],
            queue: .main
        )
        source.setEventHandler { [weak self] in
            self?.fetchAndUpdate()
            // auth.json이 새로 생겼으면 파일 자체를 감시하도록 재설정
            if !FileManager.default.fileExists(atPath: authURL.path) { return }
            self?.setupCodexFileWatcher()
        }
        source.setCancelHandler { close(fd) }
        source.resume()
        codexFileSource?.cancel()
        codexFileSource = source
    }

    // MARK: - Status Item

    private func setupStatusItem() {
        let w = barWidth()
        statusItem = NSStatusBar.system.statusItem(withLength: w)
        barView = UsageBarView(frame: NSRect(x: 0, y: 0, width: w, height: Self.viewH))
        barView.isLoading = true

        if let button = statusItem.button {
            button.frame = NSRect(x: 0, y: 0, width: w, height: Self.viewH)
            button.addSubview(barView)
            button.action = #selector(togglePopover)
            button.target = self
        }
    }

    private func barWidth() -> CGFloat {
        var n = 0
        if AppPreferences.claudeEnabled {
            if AppPreferences.claudeFiveHourEnabled { n += 1 }
            if AppPreferences.claudeSevenDayEnabled { n += 1 }
        }
        if AppPreferences.codexEnabled {
            if AppPreferences.codexPrimaryEnabled   { n += 1 }
            if AppPreferences.codexSecondaryEnabled { n += 1 }
        }
        return n > 0 ? UsageBarView.preferredWidth(barCount: n) : 16
    }

    private func resizeStatusItem() {
        let w = barWidth()
        statusItem.length = w
        barView.frame.size.width = w
        if let button = statusItem.button {
            button.frame.size.width = w
        }
    }

    // MARK: - WebClient callbacks

    @MainActor
    private func setupWebClient() {
        Task { @MainActor in
            ClaudeWebClient.shared.onLoginRequired = { [weak self] in
                Task { @MainActor in
                    self?.vm.state           = .noToken
                    self?.vm.claudeAvailable = false
                    self?.barView.hasError   = true
                    self?.barView.isLoading  = false
                    self?.settingsWindowController?.updateClaudeConnected(false)
                }
            }
            ClaudeWebClient.shared.onLoginSuccess = { [weak self] in
                Task { @MainActor in
                    self?.claudeLoginWindow?.close()
                    AppPreferences.claudeEnabled = true
                    self?.vm.claudeEnabled = true
                    self?.settingsWindowController?.settingsVM.claudeEnabled = true
                    self?.settingsWindowController?.updateClaudeConnected(true)
                    self?.fetchAndUpdate()
                }
            }
        }
    }

    // MARK: - Settings

    private func setupSettings() {
        settingsWindowController = SettingsWindowController()
        settingsWindowController?.configure(
            onClaudeConnect:    { [weak self] in Task { @MainActor in self?.openClaudeLogin() } },
            onClaudeDisconnect: { [weak self] in self?.disconnectClaude() },
            onCodexDisconnect:  { [weak self] in self?.disconnectCodex() },
            onChange: { [weak self] in
                self?.resizeStatusItem()
                self?.fetchAndUpdate()
            }
        )
    }

    // MARK: - Updates

    private func checkForUpdatesIfNeeded() {
        guard AppPreferences.automaticUpdateChecks else { return }
        if let last = AppPreferences.lastUpdateCheckAt,
           Date().timeIntervalSince(last) < 24 * 60 * 60 {
            return
        }

        Task { @MainActor in
            do {
                let info = try await UpdateChecker.shared.check()
                AppPreferences.lastUpdateCheckAt = Date()
                guard info.isNewer else { return }
                showUpdateAlert(info)
            } catch {
                AppPreferences.lastUpdateCheckAt = Date()
            }
        }
    }

    @MainActor
    private func showUpdateAlert(_ info: UpdateInfo) {
        let alert = NSAlert()
        alert.messageText = "새 버전 \(info.latestVersion)을 사용할 수 있습니다."
        alert.informativeText = "현재 버전은 \(info.currentVersion)입니다. GitHub Releases에서 업데이트 파일을 받을 수 있습니다."
        alert.addButton(withTitle: "릴리즈 열기")
        alert.addButton(withTitle: "나중에")

        if #available(macOS 14, *) { NSApp.activate() }
        else { NSApp.activate(ignoringOtherApps: true) }

        if alert.runModal() == .alertFirstButtonReturn {
            UpdateChecker.shared.openRelease(info)
        }
    }

    // MARK: - Popover

    private func setupPopover() {
        let view = PopoverView(vm: vm, onRefresh: refresh, onSettings: openSettings, onQuit: quit)
        let host = NSHostingController(rootView: view)
        host.sizingOptions = .preferredContentSize

        popover = NSPopover()
        popover.behavior = .transient
        popover.contentViewController = host
    }

    @objc private func togglePopover() {
        guard let button = statusItem.button else { return }
        if barView.hasError {
            openSettings()
            return
        }
        if popover.isShown {
            popover.performClose(nil)
        } else {
            vm.displayDate = Date()
            if #available(macOS 14, *) { NSApp.activate() }
            else { NSApp.activate(ignoringOtherApps: true) }
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    // MARK: - Data Fetch

    private func resetState() {
        vm.fiveHour        = nil
        vm.sevenDay        = nil
        vm.claudeAvailable = false
        vm.codexPrimary    = nil
        vm.codexSecondary  = nil
        vm.codexAvailable  = false
        vm.state           = .loading
        barView.bars       = []
        barView.hasError   = false
        barView.isLoading  = true
        settingsWindowController?.updateClaudeConnected(false)
        settingsWindowController?.updateCodexConnected(false)
    }

    private func fetchAndUpdate(reset: Bool = false) {
        Task { @MainActor in
            if reset { resetState() }
            barView.isLoading = true
            barView.hasError  = false
            vm.claudeEnabled = AppPreferences.claudeEnabled
            vm.codexEnabled  = AppPreferences.codexEnabled
            if !AppPreferences.codexEnabled { vm.codexAvailable = false }

            // Claude는 enabled 여부와 무관하게 항상 연결 상태를 확인
            async let claudeFetch: UsageData? = ClaudeWebClient.shared.fetchUsage()
            async let codexFetch: CodexUsageData? = AppPreferences.codexEnabled
                ? CodexClient.shared.fetchUsage()
                : nil
            let (usage, codex) = await (claudeFetch, codexFetch)

            let claudeHasData = usage != nil &&
                (usage?.fiveHour != nil || usage?.sevenDay != nil)

            if AppPreferences.claudeEnabled {
                if claudeHasData, let usage {
                    vm.fiveHour        = usage.fiveHour
                    vm.sevenDay        = usage.sevenDay
                    vm.lastUpdate      = Date()
                    vm.claudeAvailable = true
                    settingsWindowController?.updateClaudeConnected(true)
                } else {
                    vm.fiveHour        = nil
                    vm.sevenDay        = nil
                    vm.claudeAvailable = false
                }
            } else {
                vm.claudeAvailable = false
            }

            vm.codexPrimary   = codex?.primary
            vm.codexSecondary = codex?.secondary
            vm.codexAvailable = codex != nil
            settingsWindowController?.updateCodexConnected(CodexClient.shared.isConnected)

            let anyOk = (AppPreferences.claudeEnabled && claudeHasData)
                     || (AppPreferences.codexEnabled  && codex != nil)


            vm.state          = anyOk ? .loaded : .noToken
            barView.hasError  = !anyOk
            barView.isLoading = false
            updateBarView(claude: usage, codex: codex)
        }
    }

    private func updateBarView(claude: UsageData?, codex: CodexUsageData?) {
        var bars: [UsageBarView.Bar] = []
        if AppPreferences.claudeEnabled {
            if AppPreferences.claudeFiveHourEnabled {
                bars.append(.init(label: "5HR", pct: claude?.fiveHour?.percentage))
            }
            if AppPreferences.claudeSevenDayEnabled {
                bars.append(.init(label: "WEK", pct: claude?.sevenDay?.percentage))
            }
        }
        if AppPreferences.codexEnabled {
            if AppPreferences.codexPrimaryEnabled {
                bars.append(.init(label: "C5H", pct: codex?.primary?.percentage,   isCodex: true))
            }
            if AppPreferences.codexSecondaryEnabled {
                bars.append(.init(label: "CWK", pct: codex?.secondary?.percentage, isCodex: true))
            }
        }
        barView.isLoading = false
        barView.bars      = bars
    }

    // MARK: - Actions

    private func refresh() { fetchAndUpdate(reset: true) }

    private func openSettings() {
        popover.performClose(nil)
        settingsWindowController?.settingsVM.refreshCodexStatus()
        settingsWindowController?.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @MainActor
    private func openClaudeLogin() {
        settingsWindowController?.window?.orderOut(nil)
        if claudeLoginWindow == nil {
            claudeLoginWindow = LoginWindowController(
                title: "Claude 연결",
                notice: "⚠️  Google 로그인은 지원되지 않습니다. 이메일로 로그인해 주세요.",
                webViewProvider: { ClaudeWebClient.shared.webViewForLogin },
                loginAction: { ClaudeWebClient.shared.login() }
            )
        }
        claudeLoginWindow?.startLogin()
    }

    private func disconnectClaude() {
        Task { @MainActor in
            await ClaudeWebClient.shared.logout()
            vm.state              = .noToken
            vm.fiveHour           = nil
            vm.sevenDay           = nil
            vm.claudeAvailable    = false
            vm.claudeEnabled      = false
            AppPreferences.claudeEnabled = false
            settingsWindowController?.settingsVM.claudeEnabled = false
            barView.hasError  = true
            barView.isLoading = false
            settingsWindowController?.updateClaudeConnected(false)
        }
    }

    private func disconnectCodex() {
        CodexClient.shared.disconnect()
        vm.codexPrimary             = nil
        vm.codexSecondary           = nil
        vm.codexAvailable           = false
        vm.codexEnabled             = false
        AppPreferences.codexEnabled = false
        settingsWindowController?.settingsVM.codexEnabled = false
        settingsWindowController?.updateCodexConnected(false)
        updateBarView(claude: nil, codex: nil)
    }

    private func quit() {
        refreshTimer?.invalidate()
        NSApp.terminate(nil)
    }
}
