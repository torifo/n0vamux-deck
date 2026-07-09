# ゲーム別カテゴリ・トグル・メニューUX再設計

日付: 2026-07-09
状態: ユーザー承認済み

## ゴール

公式 N0va カタログの壁紙をゲーム別に分類する — 原神を最優先、次点でスターレイル（崩壊：スターレイル）とゼンレスゾーンゼロ。ゲームごとの表示トグルを用意し、メニューバーの UX をゲームセクション中心に再設計し、壁紙名をわかりやすい表示名にする。

## スコープ

- 対象: データモデル、公式 API の group キープローブ、ゲーム別トグルと永続化、メニュー再構成、共通メニュービルダー、表示名の整理。
- 対象外（将来の拡張）: N0va API に HSR/ZZZ がない場合の別公式ソース対応、サムネイル・検索付きの SwiftUI 設定ウィンドウ。

## 1. データモデル

新ファイル `Sources/N0vaMux/WallpaperGame.swift` に enum を追加：

```swift
enum WallpaperGame: String, CaseIterable, Sendable {
    case genshin, starRail, zenless, lumi, other
}
```

- 表示名: Genshin Impact / Honkai: Star Rail / Zenless Zone Zero / Lumi / Other。
- 並び順: `CaseIterable` の定義順を全箇所で優先順位として使う（原神が先頭）。
- `RemoteWallpaperItem` に `let game: WallpaperGame` を追加。
- `WallpaperChoice` に `game` を公開する（`.local` は `.other` を返すが、ローカル動画は独立した「Local Videos」セクションとして扱い、ゲームセクションには混ぜない）。

## 2. 分類（ハイブリッド方式）

- 公式 API の項目: 取得時の group キーで分類する。
  - 既存キー: `game` → `.genshin`、`lumi` → `.lumi`、`defaultGroup` → `.other`。
  - 追加プローブ候補キー（実際に存在するかは実行時に確認）: `hkrpg`、`starrail`、`starRail`、`rpg` → `.starRail` / `zzz`、`nap`、`zenless` → `.zenless`。
  - 未知・未マップのキー → `.other`。
- legacy ミラーの項目: キュレーション済みタイトル辞書のキーワードで分類する。現在の22件はすべて原神のキャラ・シーンなので、辞書で別指定しない限り `.genshin`。
- プローブ結果はカタログ更新のたびにログ出力する（`discovered group keys: ...`）。実際の HSR/ZZZ キーが確認できたら後からハードコードに昇格する。

## 3. 表示名

- ローカライズ名は英語を標準にし、`Language` メニューから日本語へ切り替えられるようにする。API の言語コードは JA/JP を含めば日本語、EN を含めば英語として扱う。中国語は表示フォールバックには使わない。
- `"CN <groupKey> - "` 接頭辞は廃止する。ゲームはメニューのセクションで伝わるため冗長。
- 上書き辞書 `titleOverridesByID: [String: String]`（legacy の `titlesByID` を包含）を最後に適用し、`vid`/`id` フォールバックのような意味不明な名前を手動でリネームできるようにする。
- 使える名前が何もない項目のフォールバック: `"<ゲーム表示名> Wallpaper <n>"`。

## 4. トグルと永続化

- `AppSettings.enabledGames: Set<WallpaperGame>` を `[String]` としてキー `"enabledGames"` に保存。デフォルトは全ケース有効。
- トップレベルに `Games` メニューを新設し、ケースごとにチェック可能な項目を置く。
- 無効化したゲームは次から除外する: All Displays の一覧、Per-Display の一覧、Shuffle All の対象、ゲーム別シャッフル、Selected Pool の一覧、Favorites の一覧。お気に入り・Selected Pool のデータ自体は保持し、非表示にするだけ。
- 再生中の壁紙が属するゲームを無効化しても再生は続行する。トグルは一覧とシャッフルにのみ影響する。

## 5. メニュー UX

- 壁紙一覧は共通ビルダー（`WallpaperMenuBuilder`）で生成し、All Displays / Per-Display / Selected Pool / Manage Favorites の4箇所で共用する（現在 `StatusBarController` にある三重複を解消）。
- 有効なゲームごとに優先順でセクションを作る。11件以上のセクションはゲーム名のサブメニューにし、それ以下はヘッダー項目付きでインライン表示する。
- `Local Videos` は常に最後のセクション。
- Shuffle メニューに、壁紙が1件以上ある有効ゲームのゲーム別シャッフル（`Shuffle Genshin Impact` など）を追加する。
- それ以外のトップレベル構成は維持する。`Games` は `Favorites` と `Refresh Wallpaper Catalog` の間に置く。

## 6. 検証

- `swift build` が通ること。
- カタログ更新時に発見した group キーがログに出ること。
- 手動確認: ゲームを OFF にすると該当セクションとシャッフル項目が即座に消え、再起動後も維持される。OFF 中のお気に入りは再度 ON にすると戻る。表示名に `CN` 接頭辞が出ない。Per-Display のメニュー構造がグローバル一覧と一致する。
