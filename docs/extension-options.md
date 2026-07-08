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

# 拡張の選択肢

最初の実装は Swift + AppKit + AVFoundation です。以下の拡張案は、すぐに使う予定がなくてもドキュメントとして残しておきます。

## SwiftUI + AppKit ブリッジ

設定画面や動画ライブラリの管理に向いています。

こんなときに使います：

- ちゃんとした設定ウィンドウが必要になったとき
- ディスプレイごとの設定をユーザーに開放したいとき
- 動画ライブラリの閲覧が中心的な機能になったとき
- サムネイル表示やインポート状況、環境設定などにリッチな UI が欲しいとき

一方、次の部分は AppKit のまま残します：

- `NSScreen` によるディスプレイ構成の監視
- 壁紙用 `NSWindow` のライフサイクル管理
- デスクトップウィンドウレベルの制御
- クリック透過の制御

通常のアプリ UI であれば、`NSHostingController` を介して SwiftUI を載せられます。

## WKWebView レンダラー

壁紙を HTML/CSS と動画の組み合わせで作る場合に向いています。

アスペクトフィルに相当する CSS：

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

- Web 由来のエフェクトやオーバーレイを作りやすい
- `AVPlayerLayer` に比べてランタイムが重い
- CSS のピクセル密度の関係で、低解像度の動画は Retina や大型ディスプレイでぼやけて見えることがある

## Metal レンダラー

シェーダーで描く壁紙、プロシージャルな背景、GPU エフェクトに向いています。

採用するのは次の条件を満たす場合だけです：

- AVFoundation のスケーリングでは足りない
- リアルタイムのビジュアルエフェクトが必要
- 描画性能そのものが差別化要因になる

トレードオフ：

- 実装が複雑になる
- スケールファクターの異なるディスプレイをまたいだテストの負担が大きい
- その代わり、長期的には表現の幅が大きく広がる

## ScreenCaptureKit との連携

デスクトップの状態に反応する壁紙や、キャプチャ映像を使った壁紙に向いています。

想定している使い方：

- 別のウィンドウやディスプレイの映像をライブソースにする
- デスクトップの内容を反映したブラーなどの加工エフェクトを作る
- より高度なアンビエント壁紙モードを作る

トレードオフ：

- プライバシー関連の権限が追加で必要になる
- ユーザー側のセットアップが壊れやすい
- 最初のマイルストーン（動画壁紙）には不要

## レンダラープロトコル

レンダラーが実際に複数になったら、小さな共通インターフェースを導入します：

```swift
protocol WallpaperRenderer {
    var view: NSView { get }
    func start()
    func stop()
    func resize(to bounds: CGRect)
}
```

レンダラーの実装が 2 つ以上になるまでは、この抽象化を先回りして入れないこと。

