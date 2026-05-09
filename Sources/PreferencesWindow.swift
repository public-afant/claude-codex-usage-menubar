import AppKit
import SwiftUI

final class SettingsWindowController: NSWindowController {

    let settingsVM = SettingsViewModel()

    convenience init() {
        let win = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 340, height: 100),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        win.title = "설정"
        win.center()
        win.isReleasedWhenClosed = false
        self.init(window: win)
    }

    func configure(
        onClaudeConnect:    @escaping () -> Void,
        onClaudeDisconnect: @escaping () -> Void,
        onCodexDisconnect:  @escaping () -> Void,
        onChange:           @escaping () -> Void
    ) {
        settingsVM.onClaudeConnect    = onClaudeConnect
        settingsVM.onClaudeDisconnect = { [weak self] in
            onClaudeDisconnect()
            self?.settingsVM.claudeConnected = false
        }
        settingsVM.onCodexDisconnect  = onCodexDisconnect
        settingsVM.onChange           = onChange

        let view = SettingsView(vm: settingsVM)
        let host = NSHostingController(rootView: view)
        host.sizingOptions = .preferredContentSize
        window?.contentViewController = host
    }

    func updateClaudeConnected(_ connected: Bool) {
        settingsVM.claudeConnected = connected
    }

    func updateCodexConnected(_ connected: Bool) {
        settingsVM.codexConnected = connected
    }
}
