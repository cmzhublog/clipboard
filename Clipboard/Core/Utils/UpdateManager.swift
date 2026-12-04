//
//  UpdateManager.swift
//  Clipboard
//
//  Created by crown on 2025/12/30.
//

import Foundation
import Combine

@MainActor
final class UpdateManager: ObservableObject {
    static let shared = UpdateManager()

    @Published private(set) var hasUpdate: Bool = false

    @Published private(set) var availableVersion: String?

    private init() {}

    func setUpdateAvailable(version: String) {
        hasUpdate = true
        availableVersion = version
    }

    func clearUpdate() {
        hasUpdate = false
        availableVersion = nil
    }
}
