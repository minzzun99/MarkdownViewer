import SwiftUI

@main
struct MarkpadApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        DocumentGroup(newDocument: MarkdownDocument()) { file in
            ContentView(document: file.$document)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    // Open a blank document on launch (and on Dock click with no windows)
    // so the app is usable without picking a file first.
    func applicationShouldOpenUntitledFile(_ sender: NSApplication) -> Bool { true }
}
