import Foundation
import SwiftUI

/// Typed catalog text without the macOS 13 LocalizedStringResource requirement.
nonisolated struct LocalizedText: Sendable {
    let value: String

    init(_ value: String) {
        self.value = value
    }
}

extension String {
    nonisolated init(localized text: LocalizedText) {
        self = text.value
    }
}

extension Text {
    nonisolated init(_ text: LocalizedText) {
        self.init(verbatim: text.value)
    }
}

extension Button where Label == Text {
    init(_ title: LocalizedText, role: ButtonRole? = nil, action: @escaping () -> Void) {
        self.init(role: role, action: action) { Text(title) }
    }
}

extension Label where Title == Text, Icon == Image {
    init(_ title: LocalizedText, systemImage: String) {
        self.init { Text(title) } icon: { Image(systemName: systemImage) }
    }
}
