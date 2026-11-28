import AppKit
import Carbon.HIToolbox
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var statusItem: NSStatusItem!
    private let controller = HideController()
    private let settings = Settings.shared
    private var hotKey: HotKey?

    // ⌃⌥⌘H
    private let hotKeyCode = UInt32(kVK_ANSI_H)
    private let hotKeyModifiers = UInt32(controlKey | optionKey | cmdKey)

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        let menu = NSMenu()
        menu.delegate = self
        statusItem.menu = menu

        applyLaunchArguments()

        controller.onStateChange = { [weak self] in self?.updateIcon() }
        controller.start()
        updateHotKey()
        updateIcon()

        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(systemWillSleep),
            name: NSWorkspace.willSleepNotification, object: nil)
    }

    func applicationWillTerminate(_ notification: Notification) {
        controller.stop()
        hotKey?.unregister()
    }

    @objc private func systemWillSleep() {
        controller.reveal()
    }

    // MARK: - Status icon

    private func updateIcon() {
        let name = settings.enabled ? "cursorarrow" : "cursorarrow.slash"
        let image = NSImage(systemSymbolName: name, accessibilityDescription: "HideMyMacMouse")
        image?.isTemplate = true
        statusItem.button?.image = image
        statusItem.button?.appearsDisabled = !settings.enabled
    }

    // MARK: - Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        let status = NSMenuItem(title: settings.enabled
                                ? "HideMyMacMouse is On"
                                : "HideMyMacMouse is Off", action: nil, keyEquivalent: "")
        status.isEnabled = false
        menu.addItem(status)

        let toggle = item(settings.enabled ? "Turn Off" : "Turn On", #selector(toggleEnabled))
        menu.addItem(toggle)

        let hideNow = item("Hide Cursor Now", #selector(hideNow))
        if settings.hotKeyEnabled {
            hideNow.keyEquivalent = "h"
            hideNow.keyEquivalentModifierMask = [.control, .option, .command]
        }
        menu.addItem(hideNow)

        menu.addItem(.separator())

        let delayItem = NSMenuItem(title: "Hide After", action: nil, keyEquivalent: "")
        let delayMenu = NSMenu()
        for seconds in Settings.delayChoices {
            let choice = item(Self.format(seconds), #selector(setDelay(_:)))
            choice.representedObject = seconds
            choice.state = abs(settings.delay - seconds) < 0.01 ? .on : .off
            delayMenu.addItem(choice)
        }
        delayItem.submenu = delayMenu
        menu.addItem(delayItem)

        let typing = item("Hide While Typing", #selector(toggleTyping))
        typing.state = settings.hideWhileTyping ? .on : .off
        menu.addItem(typing)

        let shortcut = item("Global Shortcut ⌃⌥⌘H", #selector(toggleHotKey))
        shortcut.state = settings.hotKeyEnabled ? .on : .off
        menu.addItem(shortcut)

        let login = item("Launch at Login", #selector(toggleLaunchAtLogin))
        login.state = SMAppService.mainApp.status == .enabled ? .on : .off
        menu.addItem(login)

        if !controller.backgroundHidingAvailable {
            menu.addItem(.separator())
            let warn = NSMenuItem(title: "⚠︎ Background hiding unavailable on this macOS",
                                  action: nil, keyEquivalent: "")
            warn.isEnabled = false
            menu.addItem(warn)
        }

        menu.addItem(.separator())
        menu.addItem(item("About HideMyMacMouse", #selector(showAbout)))
        menu.addItem(item("Quit HideMyMacMouse", #selector(quit), key: "q"))
    }

    func menuWillOpen(_ menu: NSMenu) { controller.isPaused = true }
    func menuDidClose(_ menu: NSMenu) { controller.isPaused = false }

    private func item(_ title: String, _ action: Selector, key: String = "") -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        return item
    }

    private static func format(_ seconds: TimeInterval) -> String {
        if seconds >= 60 { return "\(Int(seconds / 60)) minute" + (seconds >= 120 ? "s" : "") }
        return "\(Int(seconds)) second" + (seconds == 1 ? "" : "s")
    }

    // MARK: - Actions

    @objc private func toggleEnabled() {
        settings.enabled.toggle()
        if !settings.enabled { controller.reveal() }
        updateIcon()
    }

    @objc private func hideNow() {
        // Let the menu finish closing (which un-pauses) before hiding.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
            self?.controller.hideNow()
        }
    }

    @objc private func setDelay(_ sender: NSMenuItem) {
        if let seconds = sender.representedObject as? TimeInterval {
            settings.delay = seconds
        }
    }

    @objc private func toggleTyping() {
        settings.hideWhileTyping.toggle()
    }

    @objc private func toggleHotKey() {
        settings.hotKeyEnabled.toggle()
        updateHotKey()
    }

    private func updateHotKey() {
        hotKey?.unregister()
        hotKey = nil
        guard settings.hotKeyEnabled else { return }
        hotKey = HotKey(keyCode: hotKeyCode, modifiers: hotKeyModifiers) { [weak self] in
            guard let self else { return }
            if self.controller.isCursorHidden {
                self.controller.reveal()
            } else {
                self.controller.hideNow()
            }
        }
        if hotKey == nil {
            NSLog("HideMyMacMouse: could not register ⌃⌥⌘H (already in use?)")
        }
    }

    /// `open -a "HideMyMacMouse" --args --launch-at-login on|off` sets the login item
    /// without using the menu.
    private func applyLaunchArguments() {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "--launch-at-login"), i + 1 < args.count else { return }
        do {
            switch args[i + 1] {
            case "on": try SMAppService.mainApp.register()
            case "off": try SMAppService.mainApp.unregister()
            default: return
            }
        } catch {
            NSLog("HideMyMacMouse: launch-at-login change failed: %@", error.localizedDescription)
        }
    }

    @objc private func toggleLaunchAtLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            let alert = NSAlert()
            alert.messageText = "Couldn't change Launch at Login"
            alert.informativeText = "\(error.localizedDescription)\n\nMove HideMyMacMouse to /Applications and try again."
            NSApp.activate(ignoringOtherApps: true)
            alert.runModal()
        }
    }

    @objc private func showAbout() {
        NSApp.activate(ignoringOtherApps: true)
        NSApp.orderFrontStandardAboutPanel(options: [
            .credits: NSAttributedString(
                string: "Hides the mouse cursor when you're not using it.\nMove the mouse to bring it back.",
                attributes: [.font: NSFont.systemFont(ofSize: 11)]),
        ])
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }
}
