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

## Install (Download, No Clone)

Grab the latest `N0vaMux Deck.zip` from the [Releases page](https://github.com/torifo/n0vamux-deck/releases), unzip it, and move `N0vaMux Deck.app` into `Applications`.

The app is not notarized, so the first launch needs a Gatekeeper bypass: right-click the app → **Open** → **Open**, or run:

```sh
xattr -dr com.apple.quarantine "/Applications/N0vaMux Deck.app"
```

## Install from a Clone

```sh
git clone https://github.com/torifo/n0vamux-deck.git
cd n0vamux-deck
./scripts/build-app.sh
./scripts/install-app.sh
```

To produce a shareable zip yourself, run `./scripts/package-app.sh` (creates `dist/N0vaMux Deck.zip`). Maintainers can publish a release with `./scripts/release.sh v0.1.0`.

`build-app.sh` creates `dist/N0vaMux Deck.app`. `install-app.sh` installs it to `$HOME/Applications` by default. Set `INSTALL_DIR=/Applications` if you intentionally want a system-wide install.


Runtime controls are available from the `N0vaMux` menu bar item:

- All Displays Wallpaper: choose the wallpaper used by every display
- Per-Display Wallpapers: override the wallpaper for one connected display
- Shuffle: randomize from all wallpapers or a checked selected pool
- Favorites: keep a persistent favorite pool for official and local wallpapers
- Refresh Wallpaper Catalog
- Language: switch official catalog titles between English and Japanese
- Play Video Once...
- Add Videos to Library...
- Open Wallpaper Folder
- Set Lock Screen Poster
- Scaling: Center Crop / Fit / Stretch
- Launch at Login
- Prevent Display Sleep on Power: prevent display sleep only while connected to power
- Resync Displays
- Quit N0vaMux

## Wallpaper Library

N0vaMux first tries the official China N0va Desktop catalog, then falls back to the older N0vaMacConfig-compatible mirror. Use `Wallpapers` from the menu bar to download and select supported wallpapers without preparing a local video first.

The official source publishes N0va-wrapped `.ndf` videos as well as some non-MP4 assets used by the Windows client, such as USM packages. N0vaMux normalizes playable `.ndf` video files to local `.mp4` files for AVFoundation. Downloaded and user-imported videos are stored locally:

```text
~/Movies/N0vaMux Deck
~/Library/Application Support/N0vaMux Deck/Wallpapers
```

`Import Videos...` is still available for personal `.mp4`, `.mov`, or `.m4v` files. If you have the original `N0vaMac-main.zip`, you can also import its bundled sample videos with:

```sh
./scripts/import-n0vamac-samples.sh ~/Downloads/N0vaMac-main.zip
```

Use `Per-Display Wallpapers` to assign a different wallpaper to each connected monitor. Use `Refresh Wallpaper Catalog` after the official catalog changes. Use `Shuffle` to randomize from every available wallpaper, or check items in `Shuffle > Selected Pool` and then choose `Shuffle Selected`.

N0vaMux remembers personal settings in `UserDefaults`, including the global wallpaper, per-display wallpaper overrides, scaling mode, shuffle selected pool, and favorite wallpapers. Display-specific settings use the display UUID when macOS exposes one, with the display ID and resolution as a fallback.

Use `Favorites > Manage Favorites` to mark official catalog wallpapers or local videos. Favorites persist across restarts and can be selected directly, shuffled globally, or shuffled per display. `Language` defaults official catalog titles to English and can switch to Japanese when the API provides Japanese names; Chinese titles are not used as a display fallback. `Launch at Login` toggles whether macOS starts N0vaMux automatically after sign-in.

Enable `Prevent Display Sleep on Power` to create an IOKit display-sleep assertion while the Mac is connected to AC power. The assertion is released automatically when the app quits or when the Mac switches to battery power. This keeps the wallpaper visible during an active desktop session; it does not place N0vaMux over the real macOS lock screen or login window.

## Lock Screen Posters

macOS does not allow this AppKit wallpaper window to run on top of the secure lock screen. `Set Lock Screen Poster` captures a still frame from the current wallpaper for each display, center-crops it to that display, saves it under `~/Library/Application Support/N0vaMux Deck/Lock Screen Posters`, and sets it as the macOS desktop picture. On macOS configurations where the lock screen follows the desktop picture, this gives the lock screen the same N0vaMux mood even though the live video itself remains a desktop-session feature.

## Design

- [Design](docs/design.md)
- [Extension Options](docs/extension-options.md)
- [Original N0vaMac Notes](docs/original-n0vamac-notes.md)
