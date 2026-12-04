import AppKit

@MainActor final class AppEnvironment {
    static let shared = AppEnvironment()
    var previousApp: NSRunningApplication?
    var suppressResignKey = false
}

/// Emulates the WindowServer temporarily clearing key status during a Space animation.
final class FocusPanel: NSPanel {
    var hasFocus = false
    var focusRequests = 0
    override var isVisible: Bool { true }
    override var isKeyWindow: Bool { hasFocus }
    override var isOnActiveSpace: Bool { true }
    override func makeKeyAndOrderFront(_ sender: Any?) {
        focusRequests += 1
        hasFocus = true
    }
}

@MainActor final class FocusChecks: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        Task { await runChecks() }
    }

    private func panel() -> FocusPanel {
        FocusPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    }

    private func spaceChanged() {
        NSWorkspace.shared.notificationCenter.post(name: NSWorkspace.activeSpaceDidChangeNotification, object: nil)
    }

    private func wait(_ seconds: Double) async {
        try? await Task.sleep(seconds: seconds)
    }

    private func runChecks() async {
        let focus = PanelFocusController.shared
        let normal = panel()
        var dismissals = 0
        focus.prepare(normal, canDismiss: { true }, dismiss: { dismissals += 1 })
        focus.handleFocusLoss(of: normal)
        precondition(dismissals == 1, "Ordinary focus loss must dismiss")
        focus.endPresentation(of: normal)

        let transitioning = panel()
        spaceChanged()
        focus.prepare(transitioning, canDismiss: { true }, dismiss: { dismissals += 1 })
        focus.handleFocusLoss(of: transitioning)
        await wait(0.15)
        precondition(dismissals == 1 && transitioning.focusRequests == 0, "Do not collapse during the Space animation")
        await wait(0.55)
        precondition(transitioning.hasFocus && transitioning.focusRequests == 1, "Restore focus after the transition")
        transitioning.hasFocus = false
        focus.handleFocusLoss(of: transitioning)
        precondition(dismissals == 2, "A later intentional focus loss must dismiss")
        focus.endPresentation(of: transitioning)
        print("PASS: transient focus loss, bounded recovery, normal dismissal")

        let closed = panel()
        let reopened = panel()
        spaceChanged()
        focus.prepare(closed, canDismiss: { true }, dismiss: {})
        focus.endPresentation(of: closed)
        focus.prepare(reopened, canDismiss: { true }, dismiss: {})
        await wait(0.7)
        precondition(closed.focusRequests == 0 && reopened.focusRequests == 1, "Stale recovery must not reopen a closed panel")
        focus.endPresentation(of: reopened)
        print("PASS: closing, rapid reopening and stale recovery cancellation")

        let interacted = panel()
        spaceChanged()
        focus.prepare(interacted, canDismiss: { true }, dismiss: {})
        if let event = NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: [],
            timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: 0, context: nil, characters: "a", charactersIgnoringModifiers: "a",
            isARepeat: false, keyCode: 0
        ) {
            NSApp.postEvent(event, atStart: false)
        } else {
            preconditionFailure("Could not create local input event")
        }
        await wait(0.7)
        precondition(interacted.focusRequests == 0, "User input must cancel focus recovery")
        focus.endPresentation(of: interacted)
        print("PASS: user input cancels pending focus recovery")

        let sheetParent = panel()
        spaceChanged()
        focus.prepare(sheetParent, canDismiss: { true }, dismiss: {})
        AppEnvironment.shared.suppressResignKey = true
        await wait(0.7)
        precondition(sheetParent.focusRequests == 0, "Do not steal focus from a confirmation or permission sheet")
        AppEnvironment.shared.suppressResignKey = false
        focus.endPresentation(of: sheetParent)
        print("PASS: sheets keep focus")
        NSApp.terminate(nil)
    }
}

@main struct PanelFocusChecks {
    @MainActor static func main() {
        let application = NSApplication.shared
        let delegate = FocusChecks()
        application.setActivationPolicy(.accessory)
        application.delegate = delegate
        withExtendedLifetime(delegate) { application.run() }
    }
}
