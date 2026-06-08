import SwiftUI

struct PopoverView: View {

    @ObservedObject var vm: UsageViewModel
    let onRefresh:  () -> Void
    let onSettings: () -> Void
    let onQuit:     () -> Void

    private var claudeConnected: Bool { vm.claudeEnabled && vm.claudeAvailable }
    private var codexConnected:  Bool { vm.codexEnabled  && vm.codexAvailable }

    var body: some View {
        let _ = vm.displayDate
        VStack(alignment: .leading, spacing: 0) {
            header
            Divider()
            content
            Divider()
            if let ts = vm.lastUpdate { timestamp(ts); Divider() }
            buttons
        }
        .frame(width: 280)
    }

    // MARK: - Header

    private var header: some View {
        let title: String = {
            if claudeConnected && codexConnected { return "Claude · Codex 사용량" }
            if claudeConnected { return "Claude 사용량" }
            if codexConnected  { return "Codex 사용량" }
            return "사용량"
        }()
        return Text(title)
            .font(.system(size: 13, weight: .semibold))
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 10)
    }

    // MARK: - Content

    @ViewBuilder
    private var content: some View {
        switch vm.state {
        case .loading:
            HStack { Spacer(); ProgressView().controlSize(.small); Spacer() }
                .padding(16)
        case .noToken:
            Label("연결된 서비스가 없습니다.\n설정에서 연결해 주세요.", systemImage: "xmark.circle.fill")
                .foregroundColor(.secondary)
                .font(.system(size: 11))
                .padding(16)
        case .error:
            Label("사용량을 불러오지 못했습니다.", systemImage: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
                .font(.system(size: 12))
                .padding(16)
        case .loaded:
            loadedContent
                .padding(.vertical, 12)
                .padding(.horizontal, 16)
        }
    }

    @ViewBuilder
    private var loadedContent: some View {
        let showDivider = claudeConnected && codexConnected

        VStack(alignment: .leading, spacing: 0) {
            if claudeConnected {
                sectionLabel("Claude / Claude Code", color: .orange)
                VStack(alignment: .leading, spacing: 14) {
                    if AppPreferences.claudeFiveHourEnabled {
                        usageRow(label: "5시간 한도",
                                 info: vm.fiveHour ?? UsageInfo(percentage: 0, resetsAt: nil))
                    }
                    if AppPreferences.claudeSevenDayEnabled {
                        usageRow(label: "주간 한도",
                                 info: vm.sevenDay ?? UsageInfo(percentage: 0, resetsAt: nil))
                    }
                }
                .padding(.bottom, showDivider ? 14 : 0)

                if showDivider { Divider().padding(.bottom, 12) }
            }

            if codexConnected {
                sectionLabel("Codex", color: .blue)
                VStack(alignment: .leading, spacing: 14) {
                    if AppPreferences.codexPrimaryEnabled {
                        let info = vm.codexPrimary ?? UsageInfo(percentage: 0, resetsAt: nil)
                        usageRow(label: codexWindowLabel(info, fallback: "주요 한도"),
                                 info: info,
                                 accentColor: Color(AppPreferences.codexBarColor))
                    }
                    if AppPreferences.codexSecondaryEnabled {
                        let info = vm.codexSecondary ?? UsageInfo(percentage: 0, resetsAt: nil)
                        usageRow(label: codexWindowLabel(info, fallback: "보조 한도"),
                                 info: info,
                                 accentColor: Color(AppPreferences.codexBarColor))
                    }
                }
            }
        }
    }

    private func sectionLabel(_ title: String, color: Color) -> some View {
        Text(title)
            .font(.system(size: 10, weight: .semibold))
            .foregroundColor(color)
            .padding(.bottom, 8)
    }

    // MARK: - Usage Row

    private func usageRow(label: String, info: UsageInfo, accentColor: Color? = nil) -> some View {
        let color = rowColor(info.percentage, accent: accentColor ?? Color(AppPreferences.claudeBarColor))
        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label).font(.system(size: 12, weight: .medium))
                Spacer()
                Text("\(info.percentage)%")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(color)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3).fill(Color.primary.opacity(0.08))
                    if info.percentage > 0 {
                        RoundedRectangle(cornerRadius: 3)
                            .fill(color)
                            .frame(width: max(geo.size.width * CGFloat(info.percentage) / 100, 2))
                    }
                }
            }
            .frame(height: 5)
            HStack(spacing: 4) {
                Text("초기화:")
                Text(info.resetsAt.map(formatTimeUntil) ?? "시작 전")
            }
            .font(.system(size: 10, design: .monospaced))
            .foregroundColor(.secondary)
        }
    }

    // MARK: - Footer

    private func timestamp(_ date: Date) -> some View {
        let fmt = DateFormatter()
        fmt.dateFormat = "HH:mm:ss"
        return Text("갱신: \(fmt.string(from: date))")
            .font(.system(size: 10, design: .monospaced))
            .foregroundColor(.secondary)
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
    }

    private var buttons: some View {
        HStack(spacing: 0) {
            popoverButton("새로고침", action: onRefresh)
            Divider().frame(height: 16)
            popoverButton("설정", action: onSettings)
            Divider().frame(height: 16)
            popoverButton("종료", action: onQuit)
        }
        .padding(.vertical, 8)
    }

    private func popoverButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12))
                .frame(maxWidth: .infinity)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Helpers

    private func rowColor(_ pct: Int, accent: Color = .green) -> Color {
        if pct >= 90 { return .red }
        if pct >= 70 { return .orange }
        return accent
    }

    private func formatTimeUntil(_ date: Date) -> String {
        let diff = Int(date.timeIntervalSinceNow)
        if diff <= 0 { return "곧 초기화" }
        let h = diff / 3600
        let m = (diff % 3600) / 60
        if h > 0 { return "\(h)시간 \(m)분 후" }
        return "\(m)분 후"
    }

    private func codexWindowLabel(_ info: UsageInfo, fallback: String) -> String {
        guard let seconds = info.windowSeconds, seconds > 0 else { return fallback }
        return "\(formatWindow(seconds)) 한도"
    }

    private func formatWindow(_ seconds: Int) -> String {
        let days = seconds / 86_400
        if days >= 7, days % 7 == 0 { return "\(days / 7)주" }
        if days > 0 { return "\(days)일" }
        let hours = seconds / 3_600
        if hours > 0 { return "\(hours)시간" }
        let minutes = max(1, seconds / 60)
        return "\(minutes)분"
    }
}
