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

## Install from a Clone

```sh
git clone https://github.com/torifo/n0vamux-deck.git
cd n0vamux-deck
./scripts/build-app.sh
./scripts/install-app.sh
```

`build-app.sh` creates `dist/N0vaMux Deck.app`. `install-app.sh` installs it to `$HOME/Applications` by default. Set `INSTALL_DIR=/Applications` if you intentionally want a system-wide install.


Runtime controls are available from the `N0vaMux` menu bar item:

- All Displays Wallpaper: choose the wallpaper used by every display
- Per-Display Wallpapers: override the wallpaper for one connected display
- Shuffle: randomize from all wallpapers or a checked selected pool
- Refresh Wallpaper Catalog
- Play Video Once...
- Add Videos to Library...
- Open Wallpaper Folder
- Scaling: Fill / Fit / Stretch
- Resync Displays
- Quit N0vaMux

## Wallpaper Library

N0vaMux first tries the official China N0va Desktop catalog, then falls back to the older N0vaMacConfig-compatible mirror. Use `Wallpapers` from the menu bar to download and select supported MP4 wallpapers without preparing a local video first.

The official source includes some non-MP4 assets used by the Windows client, such as USM packages. The current AVFoundation renderer only lists playable video URLs for now. Downloaded and user-imported videos are stored locally:

```text
~/Movies/N0vaMux Deck
~/Library/Application Support/N0vaMux Deck/Wallpapers
```

`Import Videos...` is still available for personal `.mp4`, `.mov`, or `.m4v` files. If you have the original `N0vaMac-main.zip`, you can also import its bundled sample videos with:

```sh
./scripts/import-n0vamac-samples.sh ~/Downloads/N0vaMac-main.zip
```

Use `Per-Display Wallpapers` to assign a different wallpaper to each connected monitor. Use `Refresh Wallpaper Catalog` after the official catalog changes. Use `Shuffle` to randomize from every available wallpaper, or check items in `Shuffle > Selected Pool` and then choose `Shuffle Selected`.

## Design

- [Design](docs/design.md)
- [Extension Options](docs/extension-options.md)
- [Original N0vaMac Notes](docs/original-n0vamac-notes.md)
