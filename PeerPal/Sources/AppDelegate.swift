import SwiftUI

private final class ComposerPanel: NSPanel {
    override var canBecomeKey: Bool { true }
}

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = MessengerModel()
    var item: NSStatusItem!
    var window: NSWindow!
    func applicationDidFinishLaunching(_ notification: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "bubble.left.fill", accessibilityDescription: "PeerPal")
        item.button?.toolTip = "PeerPal"
        let menu = NSMenu()
        for (title, action) in [("Open PeerPal…", #selector(show)), ("New Client", #selector(newClient)), ("Preview incoming message", #selector(preview)), ("Quit PeerPal", #selector(quit))] {
            menu.addItem(withTitle: title, action: action, keyEquivalent: "").target = self
        }
        item.menu = menu
        // Accessory apps still need the standard Edit menu for text-field shortcuts.
        let main = NSMenu()
        let edit = NSMenu(title: "Edit")
        for (title, key) in [("Cut","x"), ("Copy","c"), ("Paste","v"), ("Select All","a")] {
            edit.addItem(withTitle: title, action: NSSelectorFromString(key == "a" ? "selectAll:" : title.lowercased() + ":"), keyEquivalent: key)
        }
        let editItem = main.addItem(withTitle: "Edit", action: nil, keyEquivalent: "")
        editItem.submenu = edit
        NSApp.mainMenu = main
        let host = NSHostingView(rootView: MessengerView(model: model))
        host.sizingOptions = [.minSize, .maxSize, .intrinsicContentSize]
        let composer = ComposerPanel(contentRect: NSRect(origin: .zero, size: host.fittingSize),
                                     styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        composer.contentView = host
        composer.isFloatingPanel = true
        composer.hidesOnDeactivate = false
        composer.level = .floating
        composer.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        composer.isOpaque = false
        composer.backgroundColor = .clear
        composer.isMovableByWindowBackground = true
        composer.isReleasedWhenClosed = false
        window = composer
        model.presenter.screen = { [weak composer] in composer?.screen ?? NSScreen.main }
        if let screen = NSScreen.main?.visibleFrame {
            let current = NSRunningApplication.current
            let earlierClients = current.bundleIdentifier.map { identifier in
                NSRunningApplication.runningApplications(withBundleIdentifier: identifier)
                    .filter { !$0.isTerminated && $0.processIdentifier < current.processIdentifier }.count
            } ?? 0
            let offset = CGFloat(earlierClients % 5) * 32
            composer.setFrameTopLeftPoint(NSPoint(
                x: min(screen.midX - composer.frame.width / 2 + offset, screen.maxX - composer.frame.width),
                y: max(screen.midY - 104 - offset, screen.minY + composer.frame.height)
            ))
        }
        if UserDefaults.standard.string(forKey: "code") != nil { model.connect() }
        composer.orderFrontRegardless()
    }
    @objc func newClient() {
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.createsNewApplicationInstance = true
        NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: configuration) { _, error in
            if let error { DispatchQueue.main.async { NSApp.presentError(error) } }
        }
    }
    @objc func show() { window.makeKeyAndOrderFront(nil) }
    @objc func preview() { model.presenter.show(.fern, "Hello! This is how a message from your peer will sound.") }
    @objc func quit() { NSApp.terminate(nil) }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}
