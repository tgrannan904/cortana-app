import SwiftUI

@main
struct CortanaApp: App {
    var body: some Scene {
        WindowGroup {
            ShellView(transport: MockAppTransport())
        }
    }
}
