//
//  LaunchAtLoginHelper.swift
//  Clipboard
//
//  Created on crown 2025/10/28.
//

import Foundation
import ServiceManagement

final class LaunchAtLoginHelper {
    static let shared = LaunchAtLoginHelper()

    private init() {}

    @discardableResult
    func setEnabled(_ enabled: Bool) -> Bool {
        guard #available(macOS 13.0, *) else {
            return SMLoginItemSetEnabled("com.crown.clipboard.LoginHelper" as CFString, enabled)
        }
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            return true
        } catch {
            log.error("设置开机自启动失败: \(error.localizedDescription)")
            return false
        }
    }

    var isEnabled: Bool {
        if #available(macOS 13.0, *) {
            SMAppService.mainApp.status == .enabled
        } else {
            PasteUserDefaults.onStart
        }
    }
}
