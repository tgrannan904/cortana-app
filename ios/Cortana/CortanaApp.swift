import SwiftUI

@main
struct CortanaApp: App {
    private let transport = MockAppTransport()
    private let credentialStore: KeychainCredentialStore
    private let recovery: FileRecoveryStore

    init() {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("--ui-testing") {
            // Isolate all automated UI secrets/metadata from owner-managed enrollment.
            let store = KeychainCredentialStore(service: "local.cortana.ui-tests")
            try? store.remove()
            credentialStore = store
            let directory = URL.applicationSupportDirectory.appendingPathComponent("CortanaUITests")
            if FileManager.default.fileExists(atPath: directory.path) { try? FileManager.default.removeItem(at: directory) }
            recovery = FileRecoveryStore(url: directory.appendingPathComponent("requests.json"))
            return
        }
        #endif
        credentialStore = KeychainCredentialStore()
        recovery = FileRecoveryStore()
    }

    var body: some Scene {
        WindowGroup {
            ShellView(transport: transport, recovery: recovery, credentialStore: credentialStore)
        }
    }
}
