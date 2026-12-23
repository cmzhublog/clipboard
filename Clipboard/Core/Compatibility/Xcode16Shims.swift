import AppKit
import SwiftUI

#if compiler(<6.2)
    /// Compile-time stand-in for the macOS 26 glass view. Swift guards every
    /// use with `#available(macOS 26.0, *)`, so this fallback is never shown.
    final class NSGlassEffectView: NSView {
        var cornerRadius: CGFloat = 0
        var contentView: NSView?
    }

    /// Compile-time stand-in for the macOS 26 scroll-edge effect.
    struct ScrollEdgeEffectStyle {
        static let soft = ScrollEdgeEffectStyle()
    }

    extension View {
        func scrollEdgeEffectStyle(
            _: ScrollEdgeEffectStyle,
            for _: Edge.Set
        ) -> some View {
            self
        }
    }

    extension ButtonRole {
        static var confirm: ButtonRole {
            .destructive
        }
    }
#endif
