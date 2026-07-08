# Original N0vaMac Notes

**English** | [日本語](#日本語)

The seed material was `N0vaMac-main.zip`, a Unity-based macOS live wallpaper project in the lineage of HoYoverse's N0va Desktop (Genshin Impact / HoYoverse-style live wallpapers).

Observed structure:

- `src/N0vaMac`: Unity wallpaper app
- `src/N0vaMacConfig`: Unity configuration app
- `src/WindowApi`: Objective-C/AppKit plugin used by Unity to adjust the native macOS window

Important implementation details from the original:

- Unity version: `2021.2.12f1`
- video playback uses Unity `VideoPlayer`
- settings app sends a UDP message with a selected video path
- selected path is persisted as `path.txt`
- native `WindowApi` changes the Unity window level and title bar style

Known limitation from the original README:

- extended multi-display wallpaper is not supported; only one display is used at a time

N0vaMux should treat the original project as reference material, not as the architecture to extend. The multi-monitor requirement is better served by direct AppKit ownership of one wallpaper window per `NSScreen`.

---

# 日本語

[English](#original-n0vamac-notes) | **日本語**

# オリジナル N0vaMac メモ

種となった素材は `N0vaMac-main.zip`、HoYoverse の N0va Desktop（原神など HoYoverse 系ライブ壁紙）の系譜にある Unity ベースの macOS ライブ壁紙プロジェクトです。

確認した構造：

- `src/N0vaMac`：Unity 製壁紙アプリ
- `src/N0vaMacConfig`：Unity 製設定アプリ
- `src/WindowApi`：Unity から macOS ネイティブウィンドウを調整するための Objective-C/AppKit プラグイン

オリジナルの重要な実装詳細：

- Unity バージョン：`2021.2.12f1`
- 動画再生は Unity の `VideoPlayer` を使用
- 設定アプリが選択した動画パスを UDP メッセージで送信
- 選択パスは `path.txt` として永続化
- ネイティブの `WindowApi` が Unity ウィンドウのレベルとタイトルバースタイルを変更

オリジナル README に記載された既知の制限：

- 拡張マルチディスプレイ壁紙は非対応。同時に使えるディスプレイは 1 枚のみ

N0vaMux はオリジナルプロジェクトを、拡張すべきアーキテクチャではなく参考資料として扱います。マルチモニター要件には、`NSScreen` ごとに壁紙ウィンドウを 1 枚、AppKit が直接所有する方式のほうが適しています。

