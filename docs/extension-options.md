# Extension Options

The first implementation is Swift + AppKit + AVFoundation. These extension paths should stay documented even if they are not used immediately.

## SwiftUI + AppKit Bridge

Best fit for settings and library management.

Use this when:

- the app needs a polished settings window
- users need per-display controls
- video library browsing becomes central
- thumbnails, import status, and preferences need richer UI

Keep these AppKit-owned:

- `NSScreen` topology tracking
- wallpaper `NSWindow` lifecycle
- desktop window level behavior
- click-through behavior

SwiftUI can be hosted via `NSHostingController` for normal app UI.

## WKWebView Renderer

Best fit when wallpapers are HTML/CSS/video compositions.

Equivalent aspect-fill behavior:

```css
video {
  width: 100vw;
  height: 100vh;
  object-fit: cover;
  position: fixed;
  top: 0;
  left: 0;
}
```

Tradeoffs:

- easier for web-based effects and overlays
- heavier runtime surface than `AVPlayerLayer`
- CSS pixel density can make low-resolution videos look soft on Retina/large displays

## Metal Renderer

Best fit for shader-driven wallpapers, procedural backgrounds, and GPU effects.

Use this only if:

- AVFoundation scaling is not enough
- real-time visual effects matter
- rendering performance becomes a differentiator

Tradeoffs:

- more implementation complexity
- higher testing burden across display scale factors
- richer long-term rendering potential

## ScreenCaptureKit Integration

Best fit for reactive wallpapers or captured-source wallpapers.

Potential use cases:

- use another window or display as a live source
- create blurred/processed desktop-aware effects
- build advanced ambient wallpaper modes

Tradeoffs:

- additional privacy permissions
- more fragile user setup
- not needed for the first live-video milestone

## Renderer Protocol

If multiple renderers become real, introduce a small renderer boundary:

```swift
protocol WallpaperRenderer {
    var view: NSView { get }
    func start()
    func stop()
    func resize(to bounds: CGRect)
}
```

Do not add this abstraction until at least two renderer implementations exist.

