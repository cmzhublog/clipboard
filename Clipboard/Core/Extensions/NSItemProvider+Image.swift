import AppKit
import UniformTypeIdentifiers

extension NSItemProvider {
    func previewImage() async -> NSImage? {
        if #available(macOS 13.0, *) {
            return await withCheckedContinuation { continuation in
                loadObject(ofClass: NSImage.self) { image, _ in
                    continuation.resume(returning: image as? NSImage)
                }
            }
        }
        guard let identifier = registeredTypeIdentifiers.first(where: {
            UTType($0)?.conforms(to: .image) == true
        }) else { return nil }
        return await withCheckedContinuation { continuation in
            loadDataRepresentation(forTypeIdentifier: identifier) { data, _ in
                continuation.resume(returning: data.flatMap(NSImage.init(data:)))
            }
        }
    }
}
