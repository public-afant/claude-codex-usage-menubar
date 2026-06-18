import SwiftUI
import AppKit
import ServiceManagement

// MARK: - ViewModel

final class SettingsViewModel: ObservableObject {

    @Published var claudeEnabled: Bool = AppPreferences.claudeEnabled {
        didSet { AppPreferences.claudeEnabled = claudeEnabled; onChange?() }
    }
    @Published var codexEnabled: Bool = AppPreferences.codexEnabled {
        didSet { AppPreferences.codexEnabled = codexEnabled; onChange?() }
    }

    @Published var claudeFiveHourEnabled: Bool = AppPreferences.claudeFiveHourEnabled {
        didSet { AppPreferences.claudeFiveHourEnabled = claudeFiveHourEnabled; onChange?() }
    }
    @Published var claudeSevenDayEnabled: Bool = AppPreferences.claudeSevenDayEnabled {
        didSet { AppPreferences.claudeSevenDayEnabled = claudeSevenDayEnabled; onChange?() }
    }
    @Published var codexPrimaryEnabled: Bool = AppPreferences.codexPrimaryEnabled {
        didSet { AppPreferences.codexPrimaryEnabled = codexPrimaryEnabled; onChange?() }
    }
    @Published var codexSecondaryEnabled: Bool = AppPreferences.codexSecondaryEnabled {
        didSet { AppPreferences.codexSecondaryEnabled = codexSecondaryEnabled; onChange?() }
    }

    @Published var claudeBarColor: NSColor = AppPreferences.claudeBarColor {
        didSet { AppPreferences.claudeBarColor = claudeBarColor }
    }
    @Published var codexBarColor: NSColor = AppPreferences.codexBarColor {
        didSet { AppPreferences.codexBarColor = codexBarColor }
    }

    @Published var claudeConnected = false
    @Published var codexConnected  = false

    @Published var launchAtLogin: Bool = (SMAppService.mainApp.status == .enabled) {
        didSet {
            do {
                if launchAtLogin { try SMAppService.mainApp.register() }
                else             { try SMAppService.mainApp.unregister() }
            } catch {
                launchAtLogin = (SMAppService.mainApp.status == .enabled)
            }
        }
    }

    @Published var automaticUpdateChecks: Bool = AppPreferences.automaticUpdateChecks {
        didSet { AppPreferences.automaticUpdateChecks = automaticUpdateChecks }
    }

    @Published var isCheckingForUpdates = false
    @Published var updateStatusText = "현재 버전 \(UpdateChecker.shared.currentVersion)"
    @Published var latestUpdateInfo: UpdateInfo?

    var onChange:           (() -> Void)?
    var onClaudeConnect:    (() -> Void)?
    var onClaudeDisconnect: (() -> Void)?
    var onCodexDisconnect:  (() -> Void)?

    func refreshCodexStatus() {
        codexConnected = CodexClient.shared.isConnected
    }

    @MainActor
    func checkForUpdates() {
        guard !isCheckingForUpdates else { return }
        isCheckingForUpdates = true
        updateStatusText = "업데이트 확인 중..."
        latestUpdateInfo = nil

        Task { @MainActor in
            do {
                let info = try await UpdateChecker.shared.check()
                AppPreferences.lastUpdateCheckAt = Date()
                latestUpdateInfo = info.isNewer ? info : nil
                updateStatusText = info.isNewer
                    ? "새 버전 \(info.latestVersion)을 사용할 수 있습니다."
                    : "최신 버전입니다. (\(info.currentVersion))"
            } catch {
                updateStatusText = "업데이트 확인 실패"
                latestUpdateInfo = nil
            }
            isCheckingForUpdates = false
        }
    }

    @MainActor
    func openLatestRelease() {
        guard let latestUpdateInfo else { return }
        UpdateChecker.shared.openRelease(latestUpdateInfo)
    }
}

// MARK: - View

struct SettingsView: View {

    @ObservedObject var vm: SettingsViewModel

    @State private var claudeColor: Color
    @State private var codexColor:  Color

    init(vm: SettingsViewModel) {
        self.vm = vm
        _claudeColor = State(initialValue: Color(vm.claudeBarColor))
        _codexColor  = State(initialValue: Color(vm.codexBarColor))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                generalSection
                Divider()
                claudeSection
                Divider()
                codexSection
            }
        }
        .frame(width: 340)
        .onAppear { vm.refreshCodexStatus() }
    }

    // MARK: - General

    private var generalSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "gearshape").foregroundColor(.secondary)
                Text("일반").font(.system(size: 13, weight: .semibold))
            }
            VStack(alignment: .leading, spacing: 3) {
                Toggle("Mac 재부팅 후 자동 실행", isOn: $vm.launchAtLogin)
                    .toggleStyle(.switch)
                    .font(.system(size: 12))
                Text("Mac을 재부팅하거나 다시 로그인하면 메뉴바 앱을 자동으로 시작합니다.")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }

            Toggle("자동 업데이트 확인", isOn: $vm.automaticUpdateChecks)
                .toggleStyle(.switch)
                .font(.system(size: 12))

            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("업데이트")
                        .font(.system(size: 12))
                    Text(vm.updateStatusText)
                        .font(.system(size: 10))
                        .foregroundColor(.secondary)
                }
                Spacer()
                if vm.isCheckingForUpdates {
                    ProgressView()
                        .controlSize(.small)
                } else if vm.latestUpdateInfo != nil {
                    Button("릴리즈 열기") { vm.openLatestRelease() }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                }
                Button("확인") { vm.checkForUpdates() }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(vm.isCheckingForUpdates)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    // MARK: - Claude

    private var claudeSection: some View {
        ServiceSection(title: "Claude / Claude Code", accentColor: .orange, enabled: $vm.claudeEnabled, connected: vm.claudeConnected) {
            connectionRow(
                connected: vm.claudeConnected,
                connectedLabel: "claude.ai 연결됨",
                disconnectedLabel: "연결되지 않음",
                connectAction:    { vm.onClaudeConnect?() },
                disconnectAction: { vm.onClaudeDisconnect?() }
            )

            Text("Claude와 Claude Code는 같은 플랜 한도를 공유합니다.")
                .font(.system(size: 11))
                .foregroundColor(.secondary)

            Divider().padding(.vertical, 6)

            colorRow(label: "막대 색상", color: $claudeColor,
                     defaultNSColor: NSColor(red: 0.96, green: 0.77, blue: 0.0, alpha: 1)) {
                vm.claudeBarColor = NSColor(claudeColor)
            }
            .disabled(!vm.claudeEnabled)
            .opacity(vm.claudeEnabled ? 1 : 0.4)

            Divider().padding(.vertical, 6)

            barToggles(items: [
                ("5시간 한도", $vm.claudeFiveHourEnabled),
                ("주간 한도",  $vm.claudeSevenDayEnabled),
            ])
            .disabled(!vm.claudeEnabled)
            .opacity(vm.claudeEnabled ? 1 : 0.4)
        }
    }

    // MARK: - Codex

    private var codexSection: some View {
        ServiceSection(title: "Codex", accentColor: .blue, enabled: $vm.codexEnabled, connected: vm.codexConnected) {
            connectionRow(
                connected: vm.codexConnected,
                connectedLabel: "Codex CLI 연결됨",
                disconnectedLabel: "연결되지 않음",
                connectAction:    { openTerminalWithCodexLogin() },
                disconnectAction: {
                    vm.onCodexDisconnect?()
                    vm.codexConnected = false
                }
            )

            if !vm.codexConnected {
                Text("터미널에서 codex login을 실행한 뒤 새로고침하세요.")
                    .font(.system(size: 11))
                    .foregroundColor(.secondary)
                    .padding(.top, 2)
            }

            Divider().padding(.vertical, 6)

            colorRow(label: "막대 색상", color: $codexColor, defaultNSColor: .systemBlue) {
                vm.codexBarColor = NSColor(codexColor)
            }
            .disabled(!vm.codexEnabled)
            .opacity(vm.codexEnabled ? 1 : 0.4)

            Divider().padding(.vertical, 6)

            barToggles(items: [
                ("주요 한도", $vm.codexPrimaryEnabled),
                ("보조 한도", $vm.codexSecondaryEnabled),
            ])
            .disabled(!vm.codexEnabled)
            .opacity(vm.codexEnabled ? 1 : 0.4)
        }
    }

    // MARK: - Reusable sub-views

    private func connectionRow(
        connected: Bool,
        connectedLabel: String,
        disconnectedLabel: String,
        connectAction: @escaping () -> Void,
        disconnectAction: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 8) {
            Circle()
                .fill(connected ? Color.green : Color.secondary.opacity(0.35))
                .frame(width: 7, height: 7)
            Text(connected ? connectedLabel : disconnectedLabel)
                .font(.system(size: 12))
                .foregroundColor(connected ? .primary : .secondary)
            Spacer()
            if connected {
                Button("연결 해제", action: disconnectAction)
                    .buttonStyle(.bordered).controlSize(.small)
            } else {
                Button("연결", action: connectAction)
                    .buttonStyle(.borderedProminent).controlSize(.small)
            }
        }
    }

    private func colorRow(label: String, color: Binding<Color>, defaultNSColor: NSColor, onChange: @escaping () -> Void) -> some View {
        HStack {
            Text(label).font(.system(size: 12))
            Spacer()
            ColorPicker("", selection: color, supportsOpacity: false)
                .labelsHidden()
                .frame(width: 44, height: 24)
                .onChange(of: color.wrappedValue) { _ in onChange() }
            Button("기본값") {
                color.wrappedValue = Color(defaultNSColor)
                onChange()
            }
            .buttonStyle(.bordered).controlSize(.small)
        }
    }

    private func barToggles(items: [(String, Binding<Bool>)]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("표시할 항목")
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.secondary)
            ForEach(items, id: \.0) { label, binding in
                Toggle(label, isOn: binding)
                    .toggleStyle(.checkbox)
                    .font(.system(size: 12))
            }
        }
    }

    private func openTerminalWithCodexLogin() {
        // 임시 스크립트 파일 생성 후 Terminal로 열기
        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent("codex_login.command")
        let script = "#!/bin/sh\ncodex login\n"
        guard (try? script.write(to: tmp, atomically: true, encoding: .utf8)) != nil else { return }
        try? FileManager.default.setAttributes([.posixPermissions: 0o755],
                                               ofItemAtPath: tmp.path)
        NSWorkspace.shared.open(tmp)
    }
}

// MARK: - ServiceSection

private struct ServiceSection<Content: View>: View {
    let title: String
    let accentColor: Color
    @Binding var enabled: Bool
    let connected: Bool
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Circle().fill(accentColor).frame(width: 8, height: 8)
                Text(title).font(.system(size: 13, weight: .semibold))
                Spacer()
                Toggle("", isOn: $enabled)
                    .toggleStyle(.switch)
                    .labelsHidden()
                    .disabled(!connected)
                    .help(connected ? "\(title) 표시 켜기/끄기" : "연결 후 사용 가능합니다")
            }
            content()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }
}
