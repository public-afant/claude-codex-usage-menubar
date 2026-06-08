import AppKit
import WebKit

@MainActor
final class LoginWindowController: NSWindowController {

    private let webViewProvider: () -> WKWebView
    private let loginAction:     () -> Void

    init(title: String, notice: String? = nil,
         webViewProvider: @escaping () -> WKWebView,
         loginAction: @escaping () -> Void) {

        self.webViewProvider = webViewProvider
        self.loginAction     = loginAction

        let win = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 520, height: 740),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered,
            defer: false
        )
        win.title = title
        win.center()
        win.isReleasedWhenClosed = false
        super.init(window: win)

        buildUI(notice: notice)
    }

    required init?(coder: NSCoder) { fatalError() }

    private func buildUI(notice: String?) {
        guard let content = window?.contentView else { return }

        var webTop: CGFloat = 0

        if let notice {
            let bar = NSTextField(labelWithString: notice)
            bar.frame = NSRect(x: 0, y: content.bounds.height - 36,
                               width: content.bounds.width, height: 36)
            bar.autoresizingMask = [.width, .minYMargin]
            bar.alignment = .center
            bar.font = .systemFont(ofSize: 12)
            bar.textColor = .white
            bar.backgroundColor = NSColor(red: 0.8, green: 0.4, blue: 0.0, alpha: 1)
            bar.drawsBackground = true
            bar.isBezeled = false
            content.addSubview(bar)
            webTop = 36
        }

        let wv = webViewProvider()
        wv.frame = NSRect(x: 0, y: 0,
                          width: content.bounds.width,
                          height: content.bounds.height - webTop)
        wv.autoresizingMask = [.width, .height]
        content.addSubview(wv)
    }

    func startLogin() {
        loginAction()
        showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
