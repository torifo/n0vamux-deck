# N0vaMux Deck Design

## Product Shape

N0vaMux Deck is a macOS-only live wallpaper app. The local folder is `n0vamux`; the repository name is `n0vamux-deck`; the public-facing product name is `N0vaMux Deck`.

The first product promise is reliable multi-monitor behavior across irregular display topologies:

- portrait displays
- ultrawide displays
- Retina and non-Retina mixes
- monitors placed left of the main display with negative coordinates
- runtime rotation, resolution, arrangement, attach, and detach changes

## Placement

This is an app, not a developer utility, so it belongs under:

```text
~/dev/app/n0vamux
```

A future top-level `wallpaper/` category can wait until there are multiple wallpaper-related products.

## Native Engine

The wallpaper engine uses Swift, AppKit, and AVFoundation.

Responsibilities:

- `ScreenTopologyMonitor`: subscribes to `NSApplication.didChangeScreenParametersNotification`.
- `WallpaperWindowManager`: owns the current `NSScreen` to wallpaper-window mapping.
- `WallpaperWindowController`: creates and configures one borderless `NSWindow` per screen.
- `VideoWallpaperView`: hosts `AVPlayerLayer` and applies aspect-fill video scaling.

## Screen Model

Window geometry must be derived from `NSScreen.frame`, not hard-coded dimensions.

`visibleFrame` is intentionally avoided for wallpaper windows because the wallpaper must cover the full display, including the areas behind the menu bar and Dock.

The screen key should come from `NSScreen.deviceDescription["NSScreenNumber"]`. If that proves unstable during hot-plugging, the manager can safely rebuild all wallpaper windows on each topology change.

## Scaling

The default video scaling strategy is aspect fill:

```swift
playerLayer.videoGravity = .resizeAspectFill
```

This fills portrait and ultrawide screens without letterboxing. Cropping is expected behavior for wallpaper.

Later settings may expose:

- Fill: aspect fill, default
- Fit: aspect fit with letterboxing
- Stretch: fill bounds without preserving aspect ratio
- Per-display crop anchor

## Desktop Window Behavior

Each wallpaper window should be:

- borderless
- placed at desktop window level
- joined to all Spaces
- ignored by Cmd-Tab/window cycling
- mouse-click transparent

Current target settings:

```swift
window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)))
window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
window.ignoresMouseEvents = true
```

## Settings UI

The engine should remain AppKit-owned. Settings UI can evolve separately.

Initial implementation can be minimal:

- launch with a video path for engine validation
- later add menu bar controls
- later add a settings window for video library and per-display behavior

If the UI becomes important quickly, use SwiftUI with AppKit bridging for settings surfaces while keeping display/window management in AppKit.

## Validation Matrix

Manual validation should cover:

- single built-in display
- two horizontal displays
- one portrait display plus one landscape display
- ultrawide plus laptop display
- display arranged left of main display
- display attach/detach while app is running
- resolution change while app is running
- rotation change while app is running
- Mission Control / Spaces switching
- click-through behavior on desktop icons and windows

