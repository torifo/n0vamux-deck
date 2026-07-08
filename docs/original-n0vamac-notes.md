# Original N0vaMac Notes

The seed material was `N0vaMac-main.zip`, a Unity-based macOS live wallpaper project.

Observed structure:

- `src/N0vaMac`: Unity wallpaper app
- `src/N0vaMacConfig`: Unity configuration app
- `src/WindowApi`: Objective-C/AppKit plugin used by Unity to adjust the native macOS window

Important implementation details from the original:

- Unity version: `2021.2.12f1`
- video playback uses Unity `VideoPlayer`
- settings app sends a UDP message with a selected video path
- selected path is persisted as `path.txt`
- native `WindowApi` changes the Unity window level and title bar style

Known limitation from the original README:

- extended multi-display wallpaper is not supported; only one display is used at a time

N0vaMux should treat the original project as reference material, not as the architecture to extend. The multi-monitor requirement is better served by direct AppKit ownership of one wallpaper window per `NSScreen`.

