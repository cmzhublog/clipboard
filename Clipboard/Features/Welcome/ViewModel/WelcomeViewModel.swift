//
//  WelcomeViewModel.swift
//  Clipboard
//

import AppKit
import ApplicationServices
import Combine

@MainActor
final class WelcomeViewModel: ObservableObject {
    @Published private(set) var currentPage: WelcomePage = .introduction
    @Published private(set) var isMovingForward = true
    @Published private(set) var hasAccessibilityPermission = AXIsProcessTrusted()

    init(currentPage: WelcomePage = .introduction) {
        self.currentPage = currentPage
    }

    func select(_ page: WelcomePage) {
        isMovingForward = page.rawValue >= currentPage.rawValue
        currentPage = page
    }

    func goToNextPage() {
        guard let nextPage = currentPage.next else { return }
        select(nextPage)
    }

    func goToPreviousPage() {
        guard let previousPage = currentPage.previous else { return }
        select(previousPage)
    }

    func refreshAccessibilityPermission() {
        hasAccessibilityPermission = AXIsProcessTrusted()
    }

    func openAccessibilitySettings() {
        guard let url = URL(
            string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
        ) else {
            return
        }
        NSWorkspace.shared.open(url)
    }
}
