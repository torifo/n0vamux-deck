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

---

# 日本語

[English](#n0vamux-deck-design) | **日本語**

# N0vaMux Deck 設計

## プロダクトの形

N0vaMux Deck は、原神など HoYoverse 系の壁紙に焦点を当てた macOS 専用のライブ壁紙アプリで、HoYoverse の N0va Desktop の系譜（参照元は N0vaMac プロジェクト）に連なります。同じエンジンでユーザーが用意した任意の動画壁紙も動く想定ですが、設計上の優先事項ではありません。ローカルフォルダは `n0vamux`、リポジトリ名は `n0vamux-deck`、公開時のプロダクト名は `N0vaMux Deck` とします。

最初のプロダクト上の約束は、不規則なディスプレイ構成でも信頼できるマルチモニター動作です：

- 縦向きディスプレイ
- ウルトラワイドディスプレイ
- Retina / 非 Retina の混在
- メインディスプレイの左に配置され負の座標を持つモニター
- 実行中の回転・解像度・配置・接続・切断の変更

## 配置場所

これは開発者ユーティリティではなくアプリなので、以下に置きます：

```text
~/dev/app/n0vamux
```

トップレベルの `wallpaper/` カテゴリは、壁紙関連プロダクトが複数になるまで保留します。

## ネイティブエンジン

壁紙エンジンは Swift・AppKit・AVFoundation を使用します。

責務：

- `ScreenTopologyMonitor`：`NSApplication.didChangeScreenParametersNotification` を購読する。
- `WallpaperWindowManager`：現在の `NSScreen` と壁紙ウィンドウの対応を保持する。
- `WallpaperWindowController`：スクリーンごとにボーダーレスの `NSWindow` を生成・設定する。
- `VideoWallpaperView`：`AVPlayerLayer` をホストし、アスペクトフィルの動画スケーリングを適用する。

## スクリーンモデル

ウィンドウのジオメトリはハードコードした寸法ではなく `NSScreen.frame` から導出しなければなりません。

壁紙はメニューバーや Dock の背後を含むディスプレイ全体を覆う必要があるため、壁紙ウィンドウでは `visibleFrame` を意図的に避けます。

スクリーンのキーは `NSScreen.deviceDescription["NSScreenNumber"]` から取得します。ホットプラグ時に不安定であれば、トポロジー変更のたびに全壁紙ウィンドウを安全に再構築する方式に切り替えられます。

## スケーリング

デフォルトの動画スケーリング戦略はアスペクトフィルです：

```swift
playerLayer.videoGravity = .resizeAspectFill
```

これにより、縦向きやウルトラワイドの画面もレターボックスなしで埋められます。壁紙にとってクロップは想定内の挙動です。

将来的な設定として以下を公開する可能性があります：

- Fill：アスペクトフィル（デフォルト）
- Fit：レターボックス付きのアスペクトフィット
- Stretch：アスペクト比を保たずに全面に引き伸ばし
- ディスプレイごとのクロップアンカー

## デスクトップウィンドウの挙動

各壁紙ウィンドウは以下を満たします：

- ボーダーレス
- デスクトップウィンドウレベルに配置
- すべての Spaces に参加
- Cmd-Tab / ウィンドウ巡回から除外
- マウスクリックを透過

現在の目標設定：

```swift
window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)))
window.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
window.ignoresMouseEvents = true
```

## 設定 UI

エンジンは AppKit 所有のまま維持します。設定 UI は独立して進化させられます。

初期実装は最小限で構いません：

- エンジン検証用に動画パス指定で起動
- 後からメニューバーコントロールを追加
- 後から動画ライブラリとディスプレイごとの挙動を扱う設定ウィンドウを追加

UI が早期に重要になった場合は、ディスプレイ／ウィンドウ管理を AppKit に残したまま、設定画面には SwiftUI + AppKit ブリッジを使います。

## 検証マトリクス

手動検証で以下をカバーします：

- 内蔵ディスプレイ 1 枚のみ
- 横並びディスプレイ 2 枚
- 縦向き 1 枚 + 横向き 1 枚
- ウルトラワイド + ノート PC ディスプレイ
- メインの左に配置されたディスプレイ
- 実行中のディスプレイ接続・切断
- 実行中の解像度変更
- 実行中の回転変更
- Mission Control / Spaces の切り替え
- デスクトップアイコンやウィンドウに対するクリック透過の挙動

