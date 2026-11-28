import AppKit
import CoreGraphics

/// Watches mouse/keyboard activity and decides when the cursor should hide.
final class HideController {
    private let cursor = CursorController()
    private let settings = Settings.shared
    private var timer: Timer?
    private var revealMonitor: Any?
    /// Uptime at which we last hid the cursor; mouse activity after this reveals it.
    private var hiddenAt: TimeInterval = 0

    /// Set while our own menu is open so the cursor never vanishes mid-click.
    var isPaused = false {
        didSet { if isPaused { cursor.show() } }
    }

    var onStateChange: (() -> Void)?

    var isCursorHidden: Bool { cursor.isHidden }
    var backgroundHidingAvailable: Bool { cursor.backgroundHidingAvailable }

    /// Mouse events that count as "the user is using the mouse". Scrolling is
    /// deliberately excluded so the cursor stays hidden while you read and scroll.
    private static let mouseEventTypes: [CGEventType] = [
        .mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged,
        .leftMouseDown, .rightMouseDown, .otherMouseDown,
    ]

    func start() {
        timer?.invalidate()
        let t = Timer(timeInterval: 0.2, repeats: true) { [weak self] _ in self?.tick() }
        t.tolerance = 0.05
        RunLoop.main.add(t, forMode: .common)
        timer = t

        // Global monitors for mouse events need no special permission.
        revealMonitor = NSEvent.addGlobalMonitorForEvents(matching: [
            .mouseMoved, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged,
            .leftMouseDown, .rightMouseDown, .otherMouseDown,
        ]) { [weak self] _ in
            self?.reveal()
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        if let revealMonitor { NSEvent.removeMonitor(revealMonitor) }
        revealMonitor = nil
        reveal()
    }

    /// Hide immediately (hotkey / menu). Stays hidden until the mouse moves.
    func hideNow() {
        guard !isPaused else { return }
        hide()
    }

    func reveal() {
        guard cursor.isHidden else { return }
        cursor.show()
        onStateChange?()
    }

    private func hide() {
        guard !cursor.isHidden else { return }
        cursor.hide()
        hiddenAt = ProcessInfo.processInfo.systemUptime
        onStateChange?()
    }

    private func secondsSinceMouseActivity() -> TimeInterval {
        Self.mouseEventTypes
            .map { CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: $0) }
            .min() ?? .infinity
    }

    private func anyMouseButtonDown() -> Bool {
        [CGMouseButton.left, .right, .center].contains {
            CGEventSource.buttonState(.combinedSessionState, button: $0)
        }
    }

    private func tick() {
        let mouseIdle = secondsSinceMouseActivity()

        if cursor.isHidden {
            // Fallback reveal in case the global monitor missed an event.
            let now = ProcessInfo.processInfo.systemUptime
            if now - mouseIdle > hiddenAt + 0.05 { reveal() }
            return
        }

        guard settings.enabled, !isPaused, !anyMouseButtonDown() else { return }

        if mouseIdle >= settings.delay {
            hide()
            return
        }

        if settings.hideWhileTyping {
            let keyIdle = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: .keyDown)
            if keyIdle < 0.5 && keyIdle < mouseIdle {
                hide()
            }
        }
    }
}
