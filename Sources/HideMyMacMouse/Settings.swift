import Foundation

/// User preferences, persisted in UserDefaults.
final class Settings {
    static let shared = Settings()

    private let defaults = UserDefaults.standard

    private enum Key {
        static let enabled = "enabled"
        static let delay = "hideDelay"
        static let hideWhileTyping = "hideWhileTyping"
        static let hotKeyEnabled = "hotKeyEnabled"
    }

    /// Choices offered in the "Hide After" menu, in seconds.
    static let delayChoices: [TimeInterval] = [1, 2, 3, 5, 10, 15, 30, 60]

    private init() {
        defaults.register(defaults: [
            Key.enabled: true,
            Key.delay: 3.0,
            Key.hideWhileTyping: false,
            Key.hotKeyEnabled: true,
        ])
    }

    var enabled: Bool {
        get { defaults.bool(forKey: Key.enabled) }
        set { defaults.set(newValue, forKey: Key.enabled) }
    }

    var delay: TimeInterval {
        get { max(0.5, defaults.double(forKey: Key.delay)) }
        set { defaults.set(newValue, forKey: Key.delay) }
    }

    var hideWhileTyping: Bool {
        get { defaults.bool(forKey: Key.hideWhileTyping) }
        set { defaults.set(newValue, forKey: Key.hideWhileTyping) }
    }

    var hotKeyEnabled: Bool {
        get { defaults.bool(forKey: Key.hotKeyEnabled) }
        set { defaults.set(newValue, forKey: Key.hotKeyEnabled) }
    }
}
