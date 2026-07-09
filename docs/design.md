# N0vaMux Deck Design

**English** | [日本語](#日本語)

## Product Shape

N0vaMux Deck is a macOS-only live wallpaper app focused on Genshin Impact / HoYoverse-style wallpapers, following the lineage of HoYoverse's N0va Desktop (via the N0vaMac reference project). Generic user-supplied video wallpapers are expected to work through the same engine, but they are not a design priority. The local folder is `n0vamux`; the repository name is `n0vamux-deck`; the public-facing product name is `N0vaMux Deck`.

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
- `StatusBarController`: exposes basic runtime controls without turning the wallpaper windows into normal app windows.
- `SleepPreventionController`: owns the optional IOKit display-sleep assertion and only enables it while the Mac is connected to power.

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

Current scaling modes:

- Fill: aspect fill, default
- Fit: aspect fit with letterboxing
- Stretch: fill bounds without preserving aspect ratio

Later settings may expose:

- Per-display crop anchor

## Display Sleep Prevention

N0vaMux can optionally prevent display sleep while the Mac is connected to AC power. This uses `IOPMAssertionCreateWithName` with `kIOPMAssertionTypeNoDisplaySleep`. The assertion is released when the app quits, when the user disables the setting, or when the machine switches to battery power.

This feature is intentionally scoped to active desktop sessions. macOS does not allow an AppKit app to draw over the secure lock screen or login window, so lock-screen-like behavior must be implemented as a desktop-session surface or as generated lock screen posters.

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
- use the menu bar to open a video, change scaling mode, resync displays, or quit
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

---

# 日本語

[English](#n0vamux-deck-design) | **日本語**

# N0vaMux Deck 設計

## プロダクトの位置づけ

N0vaMux Deck は macOS 専用のライブ壁紙アプリで、原神など HoYoverse 系の壁紙を主なターゲットとしています。HoYoverse 製 N0va Desktop の流れを汲むもので、参照元は N0vaMac プロジェクトです。エンジンの仕組み上、ユーザーが用意した動画も壁紙として動くはずですが、そこは設計上の優先事項にはしません。ローカルフォルダ名は `n0vamux`、リポジトリ名は `n0vamux-deck`、公開時のプロダクト名は `N0vaMux Deck` とします。

このプロダクトがまず約束するのは、変則的なディスプレイ構成でも確実に動くマルチモニター対応です：

- 縦置きディスプレイ
- ウルトラワイドディスプレイ
- Retina と非 Retina の混在
- メインディスプレイの左側に置かれた、負の座標を持つモニター
- 使用中の回転・解像度・配置の変更、接続・取り外し

## 配置場所

開発者向けユーティリティではなくアプリなので、次の場所に置きます：

```text
~/dev/app/n0vamux
```

トップレベルに `wallpaper/` カテゴリを作るのは、壁紙関連のプロダクトが複数になってからで十分です。

## ネイティブエンジン

壁紙エンジンは Swift・AppKit・AVFoundation で構成します。

各コンポーネントの役割：

- `ScreenTopologyMonitor`：`NSApplication.didChangeScreenParametersNotification` を購読する
- `WallpaperWindowManager`：`NSScreen` と壁紙ウィンドウの対応関係を管理する
- `WallpaperWindowController`：スクリーンごとにボーダーレスの `NSWindow` を生成・設定する
- `VideoWallpaperView`：`AVPlayerLayer` を保持し、アスペクトフィルで動画を拡大縮小する
- `StatusBarController`：壁紙ウィンドウを通常のアプリウィンドウにせず、基本操作をメニューバーから提供する
- `SleepPreventionController`：任意の IOKit display sleep assertion を管理し、Mac が電源に接続されている間だけ有効にする

## スクリーンモデル

ウィンドウの位置とサイズは、固定値ではなく必ず `NSScreen.frame` から求めます。

壁紙はメニューバーや Dock の裏側も含めてディスプレイ全体を覆う必要があるため、壁紙ウィンドウでは `visibleFrame` をあえて使いません。

スクリーンの識別キーには `NSScreen.deviceDescription["NSScreenNumber"]` を使います。ホットプラグ時に値が安定しないようであれば、構成が変わるたびに壁紙ウィンドウを全部作り直す方式に切り替えても問題ありません。

## スケーリング

動画のスケーリングは、デフォルトではアスペクトフィルにします：

```swift
playerLayer.videoGravity = .resizeAspectFill
```

これなら縦置きでもウルトラワイドでも、黒帯なしで画面全体を埋められます。壁紙という用途では、はみ出た部分が切れるのは想定どおりの挙動です。

現在のスケーリングモード：

- Fill：アスペクトフィル（デフォルト）
- Fit：アスペクト比を保ったまま全体を表示（黒帯あり）
- Stretch：アスペクト比を無視して画面いっぱいに引き伸ばす

将来的には、設定で次の選択肢を用意するかもしれません：

- ディスプレイごとの切り抜き位置の指定

## 画面消灯の防止

N0vaMux は、Mac がAC電源に接続されている間だけディスプレイの自動消灯を防ぐ設定を持てます。実装は `IOPMAssertionCreateWithName` と `kIOPMAssertionTypeNoDisplaySleep` を使い、アプリ終了時、設定OFF時、バッテリー駆動への切り替え時に assertion を解除します。

この機能の範囲は、あくまでログイン中のデスクトップセッションです。macOS のセキュアなロック画面やログイン画面の上に AppKit アプリを表示することはできないため、ロック画面風の体験はデスクトップセッション内の全画面表示、または生成済みのロック画面ポスターで扱います。

## デスクトップウィンドウとしての挙動

各壁紙ウィンドウは次の条件を満たす必要があります：

- ボーダーレスであること
- デスクトップウィンドウレベルに置かれること
- すべての Spaces に表示されること
- Cmd-Tab やウィンドウ切り替えの対象にならないこと
- マウスクリックを透過すること

現時点で想定している設定：

```swift
window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)))
window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
window.ignoresMouseEvents = true
```

## 設定 UI

エンジン部分は AppKit のまま維持し、設定 UI はそれとは切り離して発展させます。

最初の実装は最小限で構いません：

- まずは動画パスを指定して起動し、エンジンの動作を確認する
- メニューバーから動画を開く、スケーリングを切り替える、ディスプレイを再同期する、アプリを終了する
- さらにその後、動画ライブラリやディスプレイごとの設定を扱う設定ウィンドウを追加する

UI の重要度が早い段階で上がってきた場合は、ディスプレイとウィンドウの管理は AppKit に残したまま、設定画面だけ SwiftUI + AppKit ブリッジで作ります。

## 検証マトリクス

手動で次のパターンを確認します：

- 内蔵ディスプレイ 1 枚のみ
- 横並びのディスプレイ 2 枚
- 縦置き 1 枚 + 横置き 1 枚
- ウルトラワイド + ノート PC の内蔵ディスプレイ
- メインの左側に配置したディスプレイ
- アプリ起動中のディスプレイの接続・取り外し
- アプリ起動中の解像度変更
- アプリ起動中の回転変更
- Mission Control / Spaces の切り替え
- デスクトップのアイコンやウィンドウへのクリック透過
