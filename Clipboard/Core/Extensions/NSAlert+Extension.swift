//
//  NSAlert+Extension.swift
//  Clipboard
//

import AppKit

extension NSAlert {
    static func appAlert() -> NSAlert {
        let alert = NSAlert()
        alert.icon = NSImage(named: "AppIcon")
        return alert
    }

    private static var isConfirming = false

    /// Attaches confirmations to the active panel so they stay in its full-screen Space.
    static func confirm(title: String, message: String) async -> Bool {
        guard !isConfirming,
              let parent = NSApp.keyWindow?.sheetParent ?? NSApp.keyWindow ?? WindowManager.shared.window,
              parent.isVisible, parent.attachedSheet == nil else { return false }
        isConfirming = true
        let wasSuppressed = AppEnvironment.shared.suppressResignKey
        AppEnvironment.shared.suppressResignKey = true
        defer {
            AppEnvironment.shared.suppressResignKey = wasSuppressed
            isConfirming = false
        }
        let panel = ConfirmationPanel(title: title, message: message)
        panel.level = parent.level
        panel.collectionBehavior = parent.collectionBehavior
        defer { panel.orderOut(nil) }
        return await parent.beginSheet(panel) == .alertFirstButtonReturn
    }
}
