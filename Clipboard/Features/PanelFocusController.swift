import AppKit
import Combine

/// Separates focus changes caused by a Space transition from an intentional dismissal.
final class PanelFocusController {
    static let shared = PanelFocusController()

    private static let settlingDuration: TimeInterval = 0.6
    private static let openingDuration: TimeInterval = 1

    private var spaceChangedAt = -TimeInterval.infinity
    private var openedAt = -TimeInterval.infinity
    private var keyDownCount: UInt32 = 0
    private var generation = 0
    private var didRecover = false
    private weak var window: NSWindow?
    private var canDismiss: (() -> Bool)?
    private var dismiss: (() -> Void)?
    private var recoveryTask: Task<Void, Never>?
    private var spaceSubscription: AnyCancellable?
    private var localMonitor: Any?
    private var globalMonitor: Any?

    private init() {
        spaceSubscription = NSWorkspace.shared.notificationCenter
            .publisher(for: NSWorkspace.activeSpaceDidChangeNotification)
            .sink { [weak self] _ in self?.spaceDidChange() }
    }

    func prepare(_ window: NSWindow, canDismiss: @escaping () -> Bool, dismiss: @escaping () -> Void) {
        cancelRecovery()
        generation += 1
        self.window = window
        self.canDismiss = canDismiss
        self.dismiss = dismiss
        openedAt = ProcessInfo.processInfo.systemUptime
        keyDownCount = CGEventSource.counterForEventType(.combinedSessionState, eventType: .keyDown)
        didRecover = false
        if isTransitioning { recoverAfterTransition() }
    }

    func endPresentation(of window: NSWindow) {
        guard self.window === window else { return }
        cancelRecovery()
        generation += 1
        self.window = nil
        canDismiss = nil
        dismiss = nil
    }

    func handleFocusLoss(of window: NSWindow) {
        guard self.window === window, window.isVisible, !window.isKeyWindow,
              canDismiss?() == true, window.attachedSheet == nil else { return }
        // Settings, editors and other windows opened by the user take priority.
        if let keyWindow = NSApp.keyWindow, keyWindow !== window {
            finishSettling()
            dismiss?()
        } else if recoveryTask != nil {
            return
        } else if isTransitioning && !didRecover {
            recoverAfterTransition()
        } else {
            dismiss?()
        }
    }

    private var isTransitioning: Bool {
        let now = ProcessInfo.processInfo.systemUptime
        return now - spaceChangedAt < Self.settlingDuration && now - openedAt < Self.openingDuration
    }

    private func spaceDidChange() {
        spaceChangedAt = ProcessInfo.processInfo.systemUptime
        guard window != nil, spaceChangedAt - openedAt < Self.openingDuration, !didRecover else { return }
        recoverAfterTransition()
    }

    private func recoverAfterTransition() {
        cancelRecovery()
        installInputMonitors()
        let generation = generation
        let deadline = min(spaceChangedAt + Self.settlingDuration, openedAt + Self.openingDuration)
        let delay = max(0, deadline - ProcessInfo.processInfo.systemUptime)
        recoveryTask = Task { @MainActor [weak self] in
            do { try await Task.sleep(for: .seconds(delay)) } catch { return }
            guard let self, self.generation == generation, let window = self.window else { return }
            self.recoveryTask = nil
            self.removeInputMonitors()
            self.didRecover = true
            guard window.isVisible, !window.isKeyWindow,
                  window.attachedSheet == nil, NSApp.modalWindow == nil,
                  !AppEnvironment.shared.suppressResignKey else { return }
            // A new key press means the user has continued interacting elsewhere.
            guard self.keyDownCount == CGEventSource.counterForEventType(.combinedSessionState, eventType: .keyDown) else {
                self.dismissIfAllowed()
                return
            }
            guard NSApp.keyWindow == nil, window.isOnActiveSpace else {
                self.dismissIfAllowed()
                return
            }
            if let source = NSWorkspace.shared.frontmostApplication,
               source.processIdentifier != ProcessInfo.processInfo.processIdentifier {
                AppEnvironment.shared.previousApp = source
            }
            window.makeKeyAndOrderFront(nil)
        }
    }

    private func installInputMonitors() {
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown, .keyDown]) { [weak self] event in
            self?.finishSettling()
            return event
        }
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .otherMouseDown]) { [weak self] _ in
            // Global mouse monitors run on the main thread; no Accessibility permission is needed.
            MainActor.assumeIsolated {
                guard let self else { return }
                self.finishSettling()
                self.dismissIfAllowed()
            }
        }
    }

    private func dismissIfAllowed() {
        guard canDismiss?() == true, window?.attachedSheet == nil, NSApp.modalWindow == nil else { return }
        dismiss?()
    }

    private func finishSettling() {
        cancelRecovery()
        didRecover = true
    }

    private func cancelRecovery() {
        recoveryTask?.cancel()
        recoveryTask = nil
        removeInputMonitors()
    }

    private func removeInputMonitors() {
        if let localMonitor { NSEvent.removeMonitor(localMonitor) }
        if let globalMonitor { NSEvent.removeMonitor(globalMonitor) }
        localMonitor = nil
        globalMonitor = nil
    }
}
