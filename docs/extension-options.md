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

The menu bar now covers persistence, favorites, and basic launch-at-login control. Move to a SwiftUI/AppKit bridge when filtering and catalog browsing need more than simple nested menus:

- search by title
- filter by source/game/tag/download state
- preview thumbnails
- batch favorite or shuffle-pool management
- rename displays and inspect persistent display identifiers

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

## Official N0va Catalog

Best fit for keeping the app useful without hand-uploading wallpaper files.

The China N0va Desktop client still publishes a catalog through:

```text
https://api-takumi-static.mihoyo.com/cls/backyard/api/
```

Responses use `cipher_text`. The current personal-product implementation decrypts those responses with the same AES-CBC key/IV used by the official desktop client and then lists MP4-compatible entries. Keep the old N0vaMacConfig mirror as a fallback because the official API can change without notice.

Known limitations:

- the official Windows package also ships USM/Scaleform assets, which AVFoundation does not play directly
- USM support should be treated as a separate renderer/importer task
- if this ever becomes distributable software, replace the `/usr/bin/openssl` helper call with an in-process crypto implementation

## Lock Screen Path

Best fit for making the product feel present before the desktop session starts.

The current AppKit wallpaper windows cannot render over the secure macOS lock screen. The pragmatic near-term path is a poster workflow:

- capture one still frame from the currently selected wallpaper per display
- center-crop it to each display's aspect ratio
- set the generated image as the macOS desktop picture through `NSWorkspace`

For a true animated lock/idle experience, build a companion Screen Saver bundle (`.saver`) that reuses the AVFoundation playback code. Treat that as a separate target because it has a different lifecycle, host process, preferences surface, and distribution story from the menu bar app.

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

現在のメニューバー UI でも、設定保存、お気に入り、基本的なログイン時起動は扱えます。検索やカタログ閲覧がネストしたメニューでは足りなくなったら、SwiftUI/AppKit ブリッジへ移します：

- タイトル検索
- 取得元、ゲーム、タグ、ダウンロード状態での絞り込み
- サムネイルプレビュー
- お気に入りや shuffle pool の一括管理
- ディスプレイ名の編集と永続ディスプレイ ID の確認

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

## 公式 N0va カタログ

壁紙ファイルを手で用意しなくても使える状態を維持するための取得元です。

中国版 N0va Desktop は、現在も次の API からカタログを配信しています：

```text
https://api-takumi-static.mihoyo.com/cls/backyard/api/
```

レスポンスは `cipher_text` で返ります。現在の個人プロダクト向け実装では、公式デスクトップクライアントと同じ AES-CBC の key/iv で復号し、MP4 として再生できる項目だけを表示します。公式 API は予告なく変わる可能性があるため、旧 N0vaMacConfig 互換ミラーはフォールバックとして残します。

既知の制約：

- 公式 Windows パッケージには USM/Scaleform 素材も含まれるが、AVFoundation では直接再生できない
- USM 対応は、別のレンダラーまたはインポーターとして扱う
- 配布用アプリにする場合は、`/usr/bin/openssl` 呼び出しをやめて、プロセス内の暗号処理に置き換える

## ロック画面への展開

デスクトップセッションが始まる前にもプロダクトの存在感を出すための拡張です。

現在の AppKit 製の壁紙ウィンドウは、macOS の安全なロック画面の上には描画できません。短期的には、次のポスター同期が現実的です：

- 現在選択されている壁紙動画から、ディスプレイごとに静止画を切り出す
- 各ディスプレイのアスペクト比に合わせて中央クロップする
- 生成した画像を `NSWorkspace` 経由で macOS のデスクトップ画像に設定する

ロック中やアイドル時にもアニメーションさせたい場合は、AVFoundation の再生コードを再利用する Screen Saver バンドル（`.saver`）を別ターゲットとして作ります。メニューバーアプリとはライフサイクル、ホストプロセス、設定 UI、配布方法が違うため、独立した拡張として扱います。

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
