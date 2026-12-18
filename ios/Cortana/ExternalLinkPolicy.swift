import Foundation

struct ExternalDestination: Equatable {
    let url: URL
    let hostname: String
}
enum ExternalLinkPolicy {
    static func destination(_ raw: String) -> ExternalDestination? {
        guard !raw.contains("\\"),
              !raw.unicodeScalars.contains(where: CharacterSet.whitespacesAndNewlines.contains),
              let decoded = raw.removingPercentEncoding,
              !decoded.unicodeScalars.contains(where: CharacterSet.controlCharacters.contains),
              let components = URLComponents(string: raw), components.scheme?.lowercased() == "https",
              components.user == nil, components.password == nil,
              let url = components.url, let host = url.host(percentEncoded: true), !host.isEmpty else { return nil }
        return ExternalDestination(url: url, hostname: host.lowercased())
    }
}
