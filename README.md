# N0vaMux Deck

![N0vaMux Deck thumbnail](assets/thumbnail.png)

N0vaMux Deck is a macOS live wallpaper app for mixed multi-monitor setups.

The project is built around native macOS display primitives so portrait displays, ultrawide displays, Retina/non-Retina mixes, negative screen coordinates, and runtime display changes are handled as first-class cases.

## Status

Early scaffold. The first milestone is a minimal AppKit wallpaper engine that can place one borderless video window per `NSScreen`.

## Local Development

```sh
swift build
swift run n0vamux -- /path/to/video.mp4
```

If no video path is passed, the app opens placeholder wallpaper windows so display placement can be inspected without media.

## Design

- [Design](docs/design.md)
- [Extension Options](docs/extension-options.md)
- [Original N0vaMac Notes](docs/original-n0vamac-notes.md)

