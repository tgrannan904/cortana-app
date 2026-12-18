import SwiftUI

struct SettingsView: View {
    @Bindable var model: CredentialsModel
    @FocusState private var credentialFocused: Bool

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
                    row("Credential", model.errorMessage != nil ? "Credential access needs attention" : model.hasCredential ? "Credential stored securely" : "No credential stored")
                }
                VStack(alignment: .leading, spacing: 12) {
                    Text("APPLICATION CREDENTIAL").font(.caption.weight(.semibold)).foregroundStyle(PreviewTheme.secondary)
                    SecureField("Paste dedicated app credential", text: $model.draft)
                        .focused($credentialFocused).submitLabel(.done)
                        .onSubmit { credentialFocused = false; model.save() }
                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                        .privacySensitive().accessibilityIdentifier("app-credential")
                        .padding(12).background(PreviewTheme.panel, in: RoundedRectangle(cornerRadius: 12))
                    Button("Store credential") { credentialFocused = false; model.save() }.buttonStyle(.borderedProminent)
                        .foregroundStyle(PreviewTheme.onAccent).disabled(model.draft.isEmpty)
                    if model.hasCredential {
                        Button("Remove local credential", role: .destructive) { credentialFocused = false; model.remove() }
                    }
                    if let error = model.errorMessage { Text(verbatim: error).font(.caption).foregroundStyle(.red) }
                    if !model.statusMessage.isEmpty { Text(verbatim: model.statusMessage).font(.caption) }
                    Text("Provision a new app credential out of band. Never use the alarm or gateway credential. Stored values are never displayed. Removing a local credential does not revoke it on the server.")
                        .font(.caption).foregroundStyle(PreviewTheme.secondary)
                }
                Text("This preview uses an in-memory mock server. Saving a credential does not connect to Lume, validate it with a server, or enable real calendar/knowledge writes.")
                    .font(.caption).foregroundStyle(PreviewTheme.secondary)
                group("Preferences") {
                    row("Appearance", "System")
                    row("Preview history", "Memory only")
                    row("Proactive delivery", "Discord · unchanged")
                }
                group("About") { row("Cortana", "V1 native preview") }
            }
            .padding(20)
        }
        .background(PreviewTheme.background)
        .onAppear { model.reload() }
        .onDisappear { credentialFocused = false; model.draft = "" }
    }

    private func group<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased()).font(.caption.weight(.semibold)).foregroundStyle(PreviewTheme.secondary)
            VStack(spacing: 1, content: content).background(PreviewTheme.line).clipShape(RoundedRectangle(cornerRadius: 13))
        }
    }
    private func row(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Text(label)
            Spacer(minLength: 8)
            Text(value).foregroundStyle(PreviewTheme.secondary).multilineTextAlignment(.trailing)
        }
        .font(.subheadline).padding(14).frame(maxWidth: .infinity).background(PreviewTheme.panel)
    }
}
