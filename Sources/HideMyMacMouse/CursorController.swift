import AppKit
import CoreGraphics

/// Hides and shows the system cursor, even while this app is in the background.
///
/// `CGDisplayHideCursor` normally only works for the frontmost app. Setting the
/// (private) "SetsCursorInBackground" property on our WindowServer connection
/// lets a background agent hide the cursor system-wide. The symbols are looked
/// up at runtime so a missing symbol degrades gracefully instead of crashing.
final class CursorController {
    private typealias DefaultConnectionFn = @convention(c) () -> Int32
    private typealias SetConnectionPropertyFn = @convention(c) (Int32, Int32, CFString, CFTypeRef) -> Int32

    private(set) var isHidden = false
    private(set) var backgroundHidingAvailable = false

    init() {
        enableBackgroundCursorControl()
    }

    private func enableBackgroundCursorControl() {
        let handle = dlopen(nil, RTLD_NOW)
        let connSym = dlsym(handle, "_CGSDefaultConnection") ?? dlsym(handle, "CGSMainConnectionID")
        guard let connSym, let setSym = dlsym(handle, "CGSSetConnectionProperty") else {
            NSLog("HideMyMacMouse: private cursor API unavailable; hiding only works while frontmost")
            return
        }
        let defaultConnection = unsafeBitCast(connSym, to: DefaultConnectionFn.self)
        let setProperty = unsafeBitCast(setSym, to: SetConnectionPropertyFn.self)
        let cid = defaultConnection()
        let result = setProperty(cid, cid, "SetsCursorInBackground" as CFString, kCFBooleanTrue)
        backgroundHidingAvailable = (result == 0)
        if result != 0 {
            NSLog("HideMyMacMouse: CGSSetConnectionProperty failed (%d)", result)
        }
    }

    func hide() {
        guard !isHidden else { return }
        CGDisplayHideCursor(CGMainDisplayID())
        isHidden = true
    }

    func show() {
        guard isHidden else { return }
        CGDisplayShowCursor(CGMainDisplayID())
        isHidden = false
    }
}
