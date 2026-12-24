# N0vaMux Deck

[English](README.md) | **日本語**

![N0vaMux Deck thumbnail](assets/thumbnail.png)

N0vaMux Deck は、原神をはじめとする HoYoverse 系のライブ壁紙（HoYoverse 製 N0va Desktop の流れを汲むもの）を、macOS のマルチモニター環境で表示するためのアプリです。エンジン自体は動画を再生する仕組みなので、手持ちの動画を壁紙にすることもできるはずですが、そこは主目的ではありません。

macOS ネイティブのディスプレイ API を土台にしているため、縦置きディスプレイやウルトラワイド、Retina と非 Retina の混在、負のスクリーン座標、使用中のディスプレイ構成変更といったケースも、例外扱いせず最初から想定して設計しています。

## 現在の状況

`NSScreen` ごとにボーダーレスの壁紙ウィンドウを配置し、選択した動画を Fill / Fit / Stretch で表示できます。ディスプレイ構成の変更に再同期し、操作は macOS のメニューバーから行えます。間隔を選べるシャッフル、スクリーンセーバー、表示位置の調整、ゲーム別の表示にも対応しています。すべての機能は[機能一覧](docs/features.md)にあります。

## ローカルでの開発

```sh
swift build
swift run n0vamux -- [--fill|--fit|--stretch] /path/to/video.mp4
```

動画のパスを指定せずに起動すると、プレースホルダーの壁紙ウィンドウが表示され、動画がなくてもディスプレイへの配置を確認できます。

## インストール

リポジトリを clone してアプリをビルドします。macOS 14 以降と Swift 6 が必要です。

```sh
git clone https://github.com/torifo/n0vamux-deck.git
cd n0vamux-deck
./scripts/build-app.sh
./scripts/install-app.sh
```

`build-app.sh` は `.build/app/N0vaMux Deck.app` を作成します。`install-app.sh` はデフォルトで `$HOME/Applications` にインストールします。システム全体へ入れたい場合だけ、意図的に `INSTALL_DIR=/Applications` を指定してください。

自分で配布用の zip を作るには `./scripts/package-app.sh` を実行します（`dist/N0vaMux Deck.zip` を生成）。このアプリは公証（notarize）されていないため、zip を受け取った Mac では初回起動が止められることがあります。アプリを `/Applications` に移してから、次を実行します：

```sh
xattr -dr com.apple.quarantine "/Applications/N0vaMux Deck.app"
```

メンテナは `./scripts/release.sh v0.1.0` でリリースを公開できます。

実行中の基本操作は、メニューバーの `N0vaMux` から行えます：

- All Displays Wallpaper：全ディスプレイ共通の壁紙選択。全壁紙・チェックした壁紙・お気に入り・ゲーム別のシャッフルもここから
- Per-Display Wallpapers：ディスプレイごとの壁紙上書き（2 台以上つないでいるときに表示）
- Mode：現在のモードの表示と、固定／シャッフルの切り替え
- Favorites：公式壁紙やローカル動画のお気に入り管理
- Display Names：メニューに出る壁紙名の変更
- Games：一覧に出すゲームの選択
- Language：メニューと公式カタログ名を英語/日本語で切り替え
- Refresh Wallpaper Catalog
- Play Video Once...
- Add Videos to Library...
- Open Wallpaper Folder
- Auto-Apply Lock Screen Wallpaper
- Screen Saver Mode When Idle：電源接続中に操作がない時間が続くと、壁紙を全画面で表示
- Screen Saver Starts After：全画面にするまでの時間（上の項目がオンのときに表示）
- Screen Saver Mode Now
- Scaling: Center Crop / Fit / Stretch
- Position: Center / Left / Right / Top / Bottom / Custom Adjustment...
- Launch at Login
- Prevent Display Sleep on Power：電源接続中のみディスプレイ消灯を防止
- Resync Displays
- Quit N0vaMux

## 壁紙ライブラリ

N0vaMux は、まず中国版 N0va Desktop の公式カタログを読み込み、失敗した場合は元の N0vaMacConfig 互換の旧ミラーにフォールバックします。メニューバーの `All Displays Wallpaper` から、ローカル動画を事前に用意せずに対応済みの壁紙をダウンロードして選択できます。

公式ソースには、N0va 用にラップされた `.ndf` 動画や、Windows 版クライアントが使う USM パッケージなど、MP4 ではない素材も含まれます。N0vaMux は、AVFoundation で再生できる `.ndf` 動画をローカルの `.mp4` として正規化して保存します。ダウンロード済み、またはユーザーが取り込んだ動画はローカルに保存されます：

```text
~/Movies/N0vaMux Deck
~/Library/Application Support/N0vaMux Deck/Wallpapers
```

個人用の `.mp4`、`.mov`、`.m4v` ファイルを使いたい場合は、`Add Videos to Library...` から取り込めます。元の `N0vaMac-main.zip` が手元にある場合は、同梱サンプル動画も次のコマンドで取り込めます：

```sh
./scripts/import-n0vamac-samples.sh ~/Downloads/N0vaMac-main.zip
```

ディスプレイごとに別の壁紙を使いたい場合は `Per-Display Wallpapers` から対象ディスプレイを選びます。公式カタログの更新を取り込みたいときは `Refresh Wallpaper Catalog` を使います。シャッフルは `All Displays Wallpaper`、または `Per-Display Wallpapers` の各ディスプレイから実行します。`Shuffle All` は全壁紙から、`Shuffle Checked Wallpapers` は `All Displays Wallpaper > Choose Shuffle Pool` でチェックした壁紙だけから選びます。切り替わる間隔は `All Displays Wallpaper` の `Shuffle Interval` で変えられます。

グローバル壁紙、ディスプレイごとの上書き、スケーリング、シャッフル対象、お気に入りは `UserDefaults` に保存され、再起動後も復元されます。ディスプレイごとの設定は、macOS が返すディスプレイ UUID を優先し、取れない場合はディスプレイ ID と解像度を fallback にします。

公式カタログの壁紙やローカル動画は `Favorites > Manage Favorites` からお気に入りにできます。お気に入りは再起動後も残り、直接選択、全体シャッフル、ディスプレイごとのシャッフルに使えます。`Language` は英語を標準とし、API に日本語名がある場合は日本語へ切り替えられます。中国語名は表示フォールバックには使いません。`Launch at Login` では、サインイン後に N0vaMux を自動起動するかを切り替えられます。

`Prevent Display Sleep on Power` を有効にすると、Mac が電源に接続されている間だけ IOKit の display sleep assertion を張り、ディスプレイの自動消灯を抑制します。バッテリー駆動へ切り替わった場合やアプリ終了時には自動で解除されます。これはデスクトップセッション中の表示維持であり、macOS の本物のロック画面やログイン画面の上にアプリを表示するものではありません。

## ロック画面ポスター

macOS の安全なロック画面には、この AppKit 製の壁紙ウィンドウをそのまま重ねて表示できません。`Auto-Apply Lock Screen Wallpaper` をオンにすると、現在の各ディスプレイの壁紙動画から静止画を切り出し、ディスプレイ比率に合わせて中央クロップしたうえで、`~/Library/Application Support/N0vaMux Deck/Lock Screen Posters` に保存し、macOS のデスクトップ画像として設定します。起動時と壁紙を変えたときに自動で行い、アプリを終了すると元のデスクトップ画像に戻します。ロック画面がデスクトップ画像に追従する macOS 設定では、動画そのものは再生できなくても、ロック画面に N0vaMux の雰囲気を反映できます。

## 設計ドキュメント

- [機能一覧](docs/features.md)
- [設計](docs/design.md#日本語)
- [拡張の選択肢](docs/extension-options.md#日本語)
- [オリジナル N0vaMac のメモ](docs/original-n0vamac-notes.md#日本語)
