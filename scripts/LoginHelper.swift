import AppKit

@MainActor
final class LoginHelperDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        guard NSRunningApplication.runningApplications(withBundleIdentifier: "com.crown.clipboard").isEmpty else {
            NSApp.terminate(nil)
            return
        }
        Task { @MainActor in
            let application = Bundle.main.bundleURL
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .deletingLastPathComponent()
                .deletingLastPathComponent()
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.activates = false
            _ = try? await NSWorkspace.shared.openApplication(at: application, configuration: configuration)
            NSApp.terminate(nil)
        }
    }
}

@main
struct LoginHelper {
    @MainActor static func main() {
        let application = NSApplication.shared
        let delegate = LoginHelperDelegate()
        application.setActivationPolicy(.prohibited)
        application.delegate = delegate
        withExtendedLifetime(delegate) { application.run() }
    }
}
