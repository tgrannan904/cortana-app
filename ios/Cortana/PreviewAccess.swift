import Observation

@MainActor
protocol PrivateDisplayClearing: AnyObject { func clearPrivateDisplay() }

@MainActor @Observable
final class PreviewAccess {
    private(set) var blocked = false
    private(set) var generation = 0
    @ObservationIgnored private var clients: [WeakDisplay] = []

    func register(_ client: any PrivateDisplayClearing) {
        clients.removeAll { $0.value == nil }
        clients.append(WeakDisplay(value: client))
        if blocked { client.clearPrivateDisplay() }
    }
    func block() {
        blocked = true
        generation &+= 1
        for client in clients { client.value?.clearPrivateDisplay() }
    }
    func allow() { blocked = false; generation &+= 1 }

    private final class WeakDisplay {
        weak var value: (any PrivateDisplayClearing)?
        init(value: any PrivateDisplayClearing) { self.value = value }
    }
}
