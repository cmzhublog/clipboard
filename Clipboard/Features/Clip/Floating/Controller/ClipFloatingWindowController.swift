//
//  ClipFloatingWindowController.swift
//  Clipboard
//
//  Created by crown on 2025/1/14.
//

import AppKit
import Combine

final class ClipFloatingWindowController: NSWindowController {
    static let shared = ClipFloatingWindowController()
    private var targetVisible = false
    private var presentationGeneration = 0
    private var isPresentingWindow = false

    var isVisible: Bool { targetVisible }

    var isPinned = false

    private let clipVC = ClipFloatingViewController()
    private let db = PasteDataStore.main

    init() {
        let panel = ClipWindowView(
            contentRect: NSRect(
                x: 0,
                y: 0,
                width: FloatConst.floatWindowWidth,
                height: FloatConst.floatWindowHeight
            ),
            styleMask: [
                .nonactivatingPanel, .resizable, .closable,
                .fullSizeContentView,
            ],
            backing: .buffered,
            defer: false
        )
        panel.contentViewController = clipVC
        super.init(window: panel)
        let displayMode = FloatingDisplayMode(
            rawValue: UserDefaults.standard.integer(forKey: PrefKey.floatMode.rawValue)
        ) ?? .standard
        clipVC.floatingContentView.setDisplayMode(displayMode)
        setupWindow()
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupWindow() {
        guard let win = window as? ClipWindowView else { return }

        win.configureCommonSettings()

        win.hasShadow = true

        win.contentView?.wantsLayer = true
        win.contentView?.layer?.cornerRadius = clipVC.floatingContentView.displayMode.windowRadius
        win.contentView?.layer?.cornerCurve = .continuous
        win.contentView?.layer?.masksToBounds = true

        win.delegate = self
    }

    func resetState() {
        clipVC.floatingContentView.resetState()
    }

    func configureWindowSharing() {
        guard let win = window as? ClipWindowView else { return }
        win.configureWindowSharing(
            showDuringScreenShare: PasteUserDefaults.showDuringScreenShare
        )
    }

    private func calculateWindowPosition(windowSize: NSSize, on targetScreen: NSScreen? = nil) -> NSPoint {
        let windowPositionMode =
            WindowPositionMode(
                rawValue: UserDefaults.standard.integer(
                    forKey: PrefKey.windowPosition.rawValue
                )
            ) ?? .center

        switch windowPositionMode {
        case .center:
            guard let screen = targetScreen ?? NSScreen.screenWithMouse else {
                return NSPoint(x: 0, y: 0)
            }
            return calculateCenterPosition(
                visibleFrame: screen.visibleFrame,
                windowSize: windowSize
            )

        case .mouse:
            return calculateMousePosition(windowSize: windowSize)

        case .lastPosition:
            guard let screen = targetScreen ?? NSScreen.main ?? NSScreen.screens.first else {
                return NSPoint(x: 0, y: 0)
            }
            return calculateLastPosition(
                visibleFrame: screen.visibleFrame,
                windowSize: windowSize
            )
        }
    }

    private func calculateCenterPosition(
        visibleFrame: NSRect,
        windowSize: NSSize
    ) -> NSPoint {
        let x = visibleFrame.midX - windowSize.width / 2
        let y = visibleFrame.midY - windowSize.height / 2
        return NSPoint(x: x, y: y)
    }

    private func calculateMousePosition(windowSize: NSSize) -> NSPoint {
        let mouseLocation = NSEvent.mouseLocation

        guard let screen = NSScreen.screenWithMouse else {
            return mouseLocation
        }

        let visibleFrame = screen.visibleFrame

        let gap: CGFloat = 16

        // 计算鼠标在屏幕中的相对位置，决定窗口放置方向
        let mouseRelativeX =
            (mouseLocation.x - visibleFrame.minX) / visibleFrame.width
        let mouseRelativeY =
            (mouseLocation.y - visibleFrame.minY) / visibleFrame.height

        var x: CGFloat
        var y: CGFloat

        // 水平方向：鼠标在屏幕左半边则窗口放右边，反之放左边
        if mouseRelativeX < 0.5 {
            // 鼠标在左半边，窗口放鼠标右侧
            x = mouseLocation.x + gap
        } else {
            // 鼠标在右半边，窗口放鼠标左侧
            x = mouseLocation.x - windowSize.width - gap
        }

        // 垂直方向：鼠标在屏幕下半边则窗口放上边，反之放下边
        if mouseRelativeY < 0.5 {
            // 鼠标在下半边，窗口放鼠标上方
            y = mouseLocation.y + gap
        } else {
            // 鼠标在上半边，窗口放鼠标下方
            y = mouseLocation.y - windowSize.height - gap
        }

        x = max(visibleFrame.minX, min(x, visibleFrame.maxX - windowSize.width))
        y = max(
            visibleFrame.minY,
            min(y, visibleFrame.maxY - windowSize.height)
        )

        return NSPoint(x: x, y: y)
    }

    private func calculateLastPosition(visibleFrame: NSRect, windowSize: NSSize)
        -> NSPoint
    {
        guard let frameString = UserDefaults.standard.string(
            forKey: PrefKey.lastWindowFrame.rawValue
        )
        else {
            return calculateCenterPosition(
                visibleFrame: visibleFrame,
                windowSize: windowSize
            )
        }

        let savedFrame = NSRectFromString(frameString)

        let isValid = NSScreen.screens.contains { screen in
            screen.visibleFrame.intersects(savedFrame)
        }

        if isValid {
            return savedFrame.origin
        } else {
            // 屏幕配置改变，回退到中心模式
            return calculateCenterPosition(
                visibleFrame: visibleFrame,
                windowSize: windowSize
            )
        }
    }

    private func positionWindow(on screenFrame: NSRect? = nil) {
        guard let win = window else { return }

        let size = win.frame.size

        let finalSize: NSSize =
            if size.width < 100 || size.height < 100 {
                NSSize(
                    width: FloatConst.floatWindowWidth,
                    height: FloatConst.floatWindowHeight
                )
            } else {
                size
            }

        let screen = screenFrame.flatMap { frame in NSScreen.screens.first { $0.frame == frame } }
        var origin = calculateWindowPosition(windowSize: finalSize, on: screen)
        if let screen {
            let bounds = screen.visibleFrame
            origin.x = max(bounds.minX, min(origin.x, bounds.maxX - finalSize.width))
            origin.y = max(bounds.minY, min(origin.y, bounds.maxY - finalSize.height))
        }
        let frame = NSRect(origin: origin, size: finalSize)
        if win.frame != frame { win.setFrame(frame, display: false) }
    }

    func toggleWindow(
        frame: NSRect? = nil,
        _ completionHandler: (@MainActor @Sendable () -> Void)? = nil
    ) {
        if targetVisible, let frame, window?.screen?.frame != frame {
            show(frame: frame, completionHandler)
        } else if targetVisible {
            dismiss(completionHandler)
        } else {
            show(frame: frame, completionHandler)
        }
    }

    func show(
        frame: NSRect? = nil,
        _ completionHandler: (@MainActor @Sendable () -> Void)? = nil
    ) {
        guard let win = window else { return }
        isPresentingWindow = true
        defer { isPresentingWindow = false }
        targetVisible = true
        presentationGeneration += 1
        let generation = presentationGeneration
        if !win.isVisible {
            clipVC.env.previousApp = NSWorkspace.shared.frontmostApplication
            win.alphaValue = 0
        }
        positionWindow(on: frame)
        PanelFocusController.shared.prepare(win, canDismiss: { [weak self] in
            self?.targetVisible == true && self?.isPinned == false && !AppEnvironment.shared.suppressResignKey
        }, dismiss: { [weak self] in self?.dismiss() })
        win.makeKeyAndOrderFront(nil)

        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = Const.showDuration
            win.animator().alphaValue = 1
        }) { [weak self] in
            Task { @MainActor in
                guard let self, generation == self.presentationGeneration else { return }
                completionHandler?()
            }
        }
    }

    func dismiss(_ completionHandler: (@MainActor @Sendable () -> Void)? = nil) {
        guard targetVisible, let win = window else {
            completionHandler?()
            return
        }
        targetVisible = false
        PanelFocusController.shared.endPresentation(of: win)
        presentationGeneration += 1
        let generation = presentationGeneration
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = Const.hideDuration
            win.animator().alphaValue = 0
        }) { [weak self] in
            Task { @MainActor in
                guard let self, generation == self.presentationGeneration else { return }
                win.orderOut(nil)
                win.alphaValue = 1
                completionHandler?()
            }
        }
    }

    private func saveWindowFrame() {
        guard let win = window else { return }
        let frame = win.frame
        UserDefaults.standard.set(
            NSStringFromRect(frame),
            forKey: PrefKey.lastWindowFrame.rawValue
        )
    }
}

extension ClipFloatingWindowController: NSWindowDelegate {
    func windowDidResignKey(_: Notification) {
        guard !isPresentingWindow else { return }
        guard let window else { return }
        if NSApplication.shared.modalWindow != nil {
            window.level = .normal
            return
        } else {
            if isPinned || AppEnvironment.shared.suppressResignKey {
                return
            }
        }
        let generation = presentationGeneration
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(80))
            guard let self,
                  generation == self.presentationGeneration,
                  !self.isPresentingWindow,
                  !self.isPinned,
                  self.window?.isKeyWindow == false,
                  !AppEnvironment.shared.suppressResignKey else { return }
            if let window = self.window { PanelFocusController.shared.handleFocusLoss(of: window) }
        }
    }

    func windowDidBecomeKey(_: Notification) {
        window?.level = .statusBar
    }

    func windowDidMove(_: Notification) {
        saveWindowFrame()
    }

    func windowDidResize(_: Notification) {
        saveWindowFrame()
    }

    func windowWillClose(_: Notification) {
        if let window { PanelFocusController.shared.endPresentation(of: window) }
        targetVisible = false
        presentationGeneration += 1
        saveWindowFrame()
    }
}
