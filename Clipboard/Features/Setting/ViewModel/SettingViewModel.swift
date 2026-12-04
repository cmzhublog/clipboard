//
//  SettingViewModel.swift
//  Clipboard
//
//  Created by crown on 2026/4/18.
//

import AppKit
import Foundation
import Combine
import SwiftUI

@MainActor
final class SettingViewModel: ObservableObject {
    @Published var selectedPage: SettingPage = .general
    @Published private(set) var hasAccessibilityPermission = AXIsProcessTrusted()

    func navigateTo(_ page: SettingPage) {
        selectedPage = page
    }

    func refreshAccessibilityPermission() {
        hasAccessibilityPermission = AXIsProcessTrusted()
    }

    func openAccessibilitySettings() {
        guard let url = URL(
            string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        ) else { return }

        NSWorkspace.shared.open(url)
    }
}
