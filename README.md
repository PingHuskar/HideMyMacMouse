# HideMyMacMouse

A tiny menu bar app for macOS 13+ that hides the mouse cursor when you stop using it. Move the mouse or click to bring it back.

## Features

- Hides the cursor after 1 s – 1 min of no mouse movement (default 3 s)
- Scrolling doesn't bring the cursor back, so it stays out of the way while you read
- **Hide While Typing**: hides the cursor as soon as you start typing
- **Global shortcut ⌃⌥⌘H**: hides or shows the cursor right away
- Launch at Login, no Dock icon, and no permissions needed

## Download

Get `HideMyMacMouse.zip` from the [latest release](https://github.com/PingHuskar/HideMyMacMouse/releases/latest), unzip it, and move `HideMyMacMouse.app` to /Applications. The app has an ad-hoc signature, not a notarized one, so the first time you open it, right-click it and choose Open.

## Build

```bash
./build.sh            # creates build/HideMyMacMouse.app
./build.sh --install  # also copies it to /Applications
```

You only need the Xcode Command Line Tools. The app gets an ad-hoc signature, so the first time you open a copy from another Mac, right-click it and choose Open.

## How it works

`CGDisplayHideCursor` normally works only for the frontmost app. HideMyMacMouse sets the private WindowServer connection property `SetsCursorInBackground`, which lets it hide the cursor from the background. That's also why it can't go on the Mac App Store as is. It checks for mouse activity with `CGEventSource.secondsSinceLastEventType` and a global `NSEvent` mouse monitor, and the shortcut uses Carbon `RegisterEventHotKey`. None of these need Accessibility or Input Monitoring permission.
