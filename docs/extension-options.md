# Extension Options

**English** | [日本語](#日本語)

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

---

# 日本語

[English](#extension-options) | **日本語**

# 拡張オプション

最初の実装は Swift + AppKit + AVFoundation です。以下の拡張パスは、すぐに使わなくてもドキュメントとして残しておきます。

## SwiftUI + AppKit ブリッジ

設定画面とライブラリ管理に最適です。

以下の場合に使用します：

- 洗練された設定ウィンドウが必要になった
- ディスプレイごとのコントロールをユーザーに提供したい
- 動画ライブラリのブラウジングが中心機能になった
- サムネイル・インポート状況・環境設定にリッチな UI が必要

以下は AppKit 所有のまま維持します：

- `NSScreen` トポロジー追跡
- 壁紙 `NSWindow` のライフサイクル
- デスクトップウィンドウレベルの挙動
- クリック透過の挙動

通常のアプリ UI には `NSHostingController` 経由で SwiftUI をホストできます。

## WKWebView レンダラー

壁紙が HTML/CSS/動画の合成である場合に最適です。

アスペクトフィル相当の挙動：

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

トレードオフ：

- Web ベースのエフェクトやオーバーレイが作りやすい
- `AVPlayerLayer` よりランタイムの負荷が大きい
- CSS のピクセル密度の影響で、低解像度動画が Retina / 大型ディスプレイでぼやけて見えることがある

## Metal レンダラー

シェーダー駆動の壁紙、プロシージャル背景、GPU エフェクトに最適です。

以下の場合のみ使用します：

- AVFoundation のスケーリングでは不十分
- リアルタイムのビジュアルエフェクトが重要
- レンダリング性能が差別化要因になる

トレードオフ：

- 実装の複雑さが増す
- ディスプレイのスケールファクターをまたぐテスト負担が大きい
- 長期的にはより豊かなレンダリングの可能性

## ScreenCaptureKit 統合

リアクティブ壁紙やキャプチャソース壁紙に最適です。

想定ユースケース：

- 別のウィンドウやディスプレイをライブソースとして使う
- デスクトップを認識したブラー／加工エフェクトを作る
- 高度なアンビエント壁紙モードを構築する

トレードオフ：

- 追加のプライバシー権限が必要
- ユーザーのセットアップが壊れやすい
- 最初のライブ動画マイルストーンには不要

## レンダラープロトコル

複数のレンダラーが現実になったら、小さなレンダラー境界を導入します：

```swift
protocol WallpaperRenderer {
    var view: NSView { get }
    func start()
    func stop()
    func resize(to bounds: CGRect)
}
```

レンダラー実装が 2 つ以上存在するまで、この抽象化は追加しないでください。

