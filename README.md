# N0vaMux Deck

**English** | [日本語](README-ja.md)

![N0vaMux Deck thumbnail](assets/thumbnail.png)

N0vaMux Deck is a macOS app for running Genshin Impact / HoYoverse-style live wallpapers (in the spirit of HoYoverse's N0va Desktop) on mixed multi-monitor setups. Since the engine plays video, arbitrary user-supplied videos should also work as wallpapers, but that is a side effect rather than a goal.

The project is built around native macOS display primitives so portrait displays, ultrawide displays, Retina/non-Retina mixes, negative screen coordinates, and runtime display changes are handled as first-class cases.

## Status

Early engine implementation. N0vaMux can create one borderless wallpaper window per `NSScreen`, play a selected video with aspect-fill/fit/stretch scaling, resync when display parameters change, and expose basic controls from the macOS menu bar.

## Local Development

```sh
swift build
swift run n0vamux -- [--fill|--fit|--stretch] /path/to/video.mp4
```

If no video path is passed, the app opens placeholder wallpaper windows so display placement can be inspected without media.

Runtime controls are available from the `N0vaMux` menu bar item:

- Open Video...
- Scaling: Fill / Fit / Stretch
- Resync Displays
- Quit N0vaMux

## Design

- [Design](docs/design.md)
- [Extension Options](docs/extension-options.md)
- [Original N0vaMac Notes](docs/original-n0vamac-notes.md)
