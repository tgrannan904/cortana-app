import SwiftUI

struct SettingsView: View {
    @Bindable var model: CredentialsModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Server", value: "Local preview")
                    NavigationLink {
                        CredentialManagementView(model: model)
                    } label: {
                        HStack {
                            Text("Credentials")
                            Spacer()
                            Text("Manage").foregroundStyle(PreviewTheme.accent)
                        }
                    }
                    .accessibilityIdentifier("manage-credentials")
                } header: { sectionHeader("Connection") }
                .listRowBackground(PreviewTheme.panel)
                Section {
                    LabeledContent("Appearance", value: "System")
                } header: { sectionHeader("Preferences") }
                .listRowBackground(PreviewTheme.panel)
                Section {
                    LabeledContent("Chat display", value: "In memory")
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel("Chat display")
                        .accessibilityValue("In memory")
                        .accessibilityIdentifier("chat-display-policy")
                } header: {
                    sectionHeader("Privacy")
                } footer: {
                    Text("Displayed messages stay in memory. This preview is offline; no native session is connected. OpenClaw may retain native records when connected.")
                }
                .listRowBackground(PreviewTheme.panel)
                Section {
                    LabeledContent("Cortana", value: versionLabel)
                } header: { sectionHeader("About") }
                .listRowBackground(PreviewTheme.panel)
            }
            .scrollContentBackground(.hidden)
            .background(PreviewTheme.background)
            .foregroundStyle(PreviewTheme.ink)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }.accessibilityIdentifier("settings-done")
                }
            }
        }
        .tint(PreviewTheme.accent)
        .onAppear { model.reload() }
        .onDisappear { model.draft = "" }
    }

    private var versionLabel: String {
        guard let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String,
              !version.isEmpty else { return "Development preview" }
        return "Version \(version)"
    }

    private func sectionHeader(_ title: String) -> some View {
        Text(title.uppercased()).font(.caption.weight(.semibold))
            .foregroundStyle(PreviewTheme.secondary)
    }
}

private struct CredentialManagementView: View {
    @Bindable var model: CredentialsModel
    @FocusState private var credentialFocused: Bool

    var body: some View {
        Form {
            Section("Connection") {
                LabeledContent("Server", value: "Not connected")
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Server")
                    .accessibilityValue("Not connected")
                    .accessibilityIdentifier("credential-server-status")
                Text(model.errorMessage != nil ? "Credential access needs attention" : model.hasCredential ? "Credential stored securely" : "No credential stored")
                    .foregroundStyle(PreviewTheme.secondary)
            }
            .listRowBackground(PreviewTheme.panel)
            Section {
                SecureField("Paste dedicated app credential", text: $model.draft)
                    .focused($credentialFocused).submitLabel(.done)
                    .onSubmit { credentialFocused = false; model.save() }
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                    .privacySensitive().accessibilityIdentifier("app-credential")
                Button("Store credential") { credentialFocused = false; model.save() }
                    .disabled(model.draft.isEmpty)
                if model.hasCredential {
                    Button("Remove local credential", role: .destructive) { credentialFocused = false; model.remove() }
                }
                if let error = model.errorMessage { Text(verbatim: error).foregroundStyle(.red) }
                if !model.statusMessage.isEmpty { Text(verbatim: model.statusMessage).font(.footnote) }
            } header: {
                Text("Application credential")
            } footer: {
                Text("Use only the dedicated app credential provisioned out of band. Never use the alarm or Gateway credential. Stored values are not displayed. Local removal does not revoke a server credential.")
            }
            .listRowBackground(PreviewTheme.panel)
            Section {
                Text("This preview is offline. Saving a credential does not connect to Lume, validate it with a server, or enable calendar or knowledge writes.")
                    .font(.footnote).foregroundStyle(PreviewTheme.secondary)
            }
            .listRowBackground(PreviewTheme.panel)
        }
        .scrollContentBackground(.hidden)
        .background(PreviewTheme.background)
        .navigationTitle("Credentials")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { credentialFocused = false; model.draft = "" }
    }
}
