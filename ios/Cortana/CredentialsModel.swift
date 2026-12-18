import Observation

@MainActor @Observable
final class CredentialsModel {
    var draft = ""
    private(set) var hasCredential = false
    private(set) var errorMessage: String?
    private(set) var statusMessage = ""
    private let store: any CredentialStoring
    private let onSaved: () -> Void
    private let onRemoved: () -> Void

    init(store: any CredentialStoring, onSaved: @escaping () -> Void = {}, onRemoved: @escaping () -> Void = {}) {
        self.store = store
        self.onSaved = onSaved
        self.onRemoved = onRemoved
        reload()
    }
    func reload() {
        do { hasCredential = try store.read() != nil; errorMessage = nil }
        catch { errorMessage = "Credential access is unavailable. Unlock the device and try again." }
    }
    func save() {
        statusMessage = ""
        guard !draft.isEmpty, draft.utf8.count <= 4096,
              draft.unicodeScalars.allSatisfy({ (33...126).contains($0.value) }) else {
            errorMessage = "Use your out-of-band app credential without spaces or control characters (maximum 4,096 bytes)."
            return
        }
        do {
            try store.save(draft)
            draft = ""
            hasCredential = true
            errorMessage = nil
            statusMessage = "Stored in device-only Keychain. The preview remains offline."
            onSaved()
        } catch { errorMessage = "Credential storage failed. Unlock the device and try again." }
    }
    func remove() {
        statusMessage = ""
        do {
            try store.remove()
            draft = ""
            hasCredential = false
            errorMessage = nil
            statusMessage = "Removed from this device only. Server revocation remains manual."
            onRemoved()
        } catch { errorMessage = "The local credential could not be removed. Try again." }
    }
}
