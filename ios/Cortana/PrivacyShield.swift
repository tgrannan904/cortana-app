import SwiftUI
import UIKit

// A synchronous opaque window cover protects snapshots before SwiftUI scene updates.
@MainActor
final class PrivacyShieldCoordinator {
    let cover = UIView()
    private weak var window: UIWindow?
    private var tokens: [NSObjectProtocol] = []
    var isCovering: Bool { cover.superview != nil }

    init() {
        cover.backgroundColor = .systemBackground
        cover.isOpaque = true
        cover.accessibilityViewIsModal = true
        cover.isAccessibilityElement = true
        cover.accessibilityLabel = "Cortana privacy cover"
        let label = UILabel()
        label.text = "Cortana"
        label.font = .preferredFont(forTextStyle: .title2)
        label.adjustsFontForContentSizeCategory = true
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        cover.addSubview(label)
        NSLayoutConstraint.activate([label.centerXAnchor.constraint(equalTo: cover.centerXAnchor), label.centerYAnchor.constraint(equalTo: cover.centerYAnchor)])
        tokens.append(NotificationCenter.default.addObserver(forName: UIApplication.willResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.conceal() }
        })
        tokens.append(NotificationCenter.default.addObserver(forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.cover.removeFromSuperview() }
        })
    }
    func attach(to window: UIWindow) {
        self.window = window
        if UIApplication.shared.applicationState != .active { conceal() }
    }
    private func conceal() {
        guard let window else { return }
        cover.frame = window.bounds
        cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        window.addSubview(cover)
        window.bringSubviewToFront(cover)
    }
    func stop() {
        tokens.forEach(NotificationCenter.default.removeObserver)
        tokens = []
        cover.removeFromSuperview()
        window = nil
    }
}

struct PrivacyShield: UIViewRepresentable {
    func makeCoordinator() -> PrivacyShieldCoordinator { PrivacyShieldCoordinator() }
    func makeUIView(context: Context) -> WindowObserverView {
        let view = WindowObserverView()
        view.isUserInteractionEnabled = false
        view.onWindow = { context.coordinator.attach(to: $0) }
        return view
    }
    func updateUIView(_ uiView: WindowObserverView, context: Context) {}
    static func dismantleUIView(_ uiView: WindowObserverView, coordinator: PrivacyShieldCoordinator) {
        uiView.onWindow = nil
        coordinator.stop()
    }
}

final class WindowObserverView: UIView {
    var onWindow: ((UIWindow) -> Void)?
    override func didMoveToWindow() {
        super.didMoveToWindow()
        if let window { onWindow?(window) }
    }
}
