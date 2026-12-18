import SwiftUI

struct PreviewSettings: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Settings").font(.title.bold())
                    Text("Your private assistant").font(.subheadline).foregroundStyle(PreviewTheme.secondary)
                }
                group("Connection") {
                    row("Server", "Not connected")
                    row("Tailscale", "Not checked in preview")
                    row("Credentials", "No credential stored")
                }
                Text("This native shell uses synthetic in-memory conversations. It does not connect to Lume or store a credential.")
                    .font(.caption).foregroundStyle(PreviewTheme.secondary)
                group("Preferences") {
                    row("Appearance", "System")
                    row("Preview history", "Memory only")
                    row("Proactive delivery", "Discord · unchanged")
                }
                group("About") {
                    row("Cortana", "V1 native shell")
                }
            }
            .padding(20)
        }
        .background(PreviewTheme.background)
    }

    private func group<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased()).font(.caption.weight(.semibold)).foregroundStyle(PreviewTheme.secondary)
            VStack(spacing: 1, content: content)
                .background(PreviewTheme.line)
                .clipShape(RoundedRectangle(cornerRadius: 13))
        }
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Text(label)
            Spacer(minLength: 8)
            Text(value).foregroundStyle(PreviewTheme.secondary).multilineTextAlignment(.trailing)
        }
        .font(.subheadline).padding(14).frame(maxWidth: .infinity)
        .background(PreviewTheme.panel)
    }
}
