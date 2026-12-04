//
//  WelcomePage.swift
//  Clipboard
//

import SwiftUI

enum WelcomePage: Int, CaseIterable, Identifiable {
    case introduction
    case shortcut
    case permission

    var id: Int {
        rawValue
    }

    var accessibilityLabel: LocalizedText {
        switch self {
        case .introduction:
            .introTitle
        case .shortcut:
            .shortcutTitle
        case .permission:
            .permissionTitle
        }
    }

    var next: WelcomePage? {
        WelcomePage(rawValue: rawValue + 1)
    }

    var previous: WelcomePage? {
        WelcomePage(rawValue: rawValue - 1)
    }
}
