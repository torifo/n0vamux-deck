# N0vaMux Deck

**English** | [日本語](README-ja.md)

![N0vaMux Deck thumbnail](assets/thumbnail.png)

N0vaMux Deck is a macOS app for running Genshin Impact / HoYoverse-style live wallpapers (in the spirit of HoYoverse's N0va Desktop) on mixed multi-monitor setups. Since the engine plays video, arbitrary user-supplied videos should also work as wallpapers, but that is a side effect rather than a goal.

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

