import AppKit

/// Image preview on systems that do not provide VisionKit Live Text overlays.
final class StaticImagePreviewView: NSImageView, PreviewResettable {
    init(imageData: Data) {
        super.init(frame: .zero)
        image = NSImage(data: imageData)
        imageScaling = .scaleProportionallyUpOrDown
        imageAlignment = .alignCenter
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func resetPreview() { image = nil }
}
