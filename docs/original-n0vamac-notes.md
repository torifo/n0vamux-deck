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

# オリジナル N0vaMac のメモ

出発点になったのは `N0vaMac-main.zip` です。HoYoverse 製 N0va Desktop（原神など HoYoverse 系のライブ壁紙アプリ）の流れを汲む、Unity 製の macOS ライブ壁紙プロジェクトでした。

中身の構成：

- `src/N0vaMac`：Unity 製の壁紙アプリ本体
- `src/N0vaMacConfig`：Unity 製の設定アプリ
- `src/WindowApi`：Unity から macOS ネイティブのウィンドウを操作するための Objective-C/AppKit プラグイン

オリジナルの実装で押さえておきたい点：

- Unity のバージョンは `2021.2.12f1`
- 動画再生には Unity の `VideoPlayer` を使用
- 設定アプリは、選択した動画のパスを UDP メッセージで壁紙アプリに送る
- 選択したパスは `path.txt` に保存される
- ネイティブ側の `WindowApi` が Unity ウィンドウのレベルとタイトルバーの見た目を変更する

オリジナルの README に書かれていた既知の制限：

- マルチディスプレイへの壁紙拡張は非対応で、同時に使えるのは 1 枚のディスプレイだけ

N0vaMux では、このオリジナルプロジェクトは「拡張していく土台」ではなく、あくまで参考資料として扱います。マルチモニター対応という要件には、`NSScreen` ごとに壁紙ウィンドウを 1 枚ずつ AppKit で直接管理する方式のほうが向いているためです。

