import AppKit
@preconcurrency import AVFoundation
import IOKit.pwr_mgt
import SwiftUI

@MainActor final class Presenter: NSObject {
    private let speech = AVSpeechSynthesizer()
    var screen: () -> NSScreen? = { NSScreen.main }
    private var panel: NSPanel?
    private var assertion = IOPMAssertionID(0)

    func dismiss() {
        speech.stopSpeaking(at: .immediate)
        panel?.orderOut(nil)
        panel = nil
    }

    func show(_ character: Avatar, _ message: String) {
        dismiss()
        _ = IOPMAssertionDeclareUserActivity("PeerPal incoming message" as CFString, kIOPMUserActiveLocal, &assertion)
        let bubble = Bubble(character: character, text: message) { [weak self] in self?.dismiss() }
        let view = NSHostingView(rootView: bubble)
        let rect = NSRect(origin: .zero, size: view.fittingSize)
        let window = NSPanel(contentRect: rect, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        window.contentView = view
        window.isFloatingPanel = true
        window.hidesOnDeactivate = false
        window.level = .statusBar
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        if let frame = screen()?.visibleFrame {
            window.setFrameOrigin(NSPoint(x: frame.midX - rect.width / 2, y: frame.midY - rect.height / 2))
        }
        panel = window
        window.orderFrontRegardless()
        speech.speak(AVSpeechUtterance(string: message))
    }
}
