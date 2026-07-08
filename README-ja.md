# N0vaMux Deck

[English](README.md) | **日本語**

![N0vaMux Deck thumbnail](assets/thumbnail.png)

N0vaMux Deck は、原神など HoYoverse 系のライブ壁紙（HoYoverse の N0va Desktop 系統）を、構成の異なる複数モニター環境の macOS で動かすためのアプリです。エンジンは動画を再生するので任意の動画も壁紙にできるはずですが、それは副次的な機能であり主目的ではありません。

macOS ネイティブのディスプレイ API を土台に設計されており、縦向きディスプレイ、ウルトラワイド、Retina / 非 Retina の混在、負のスクリーン座標、実行中のディスプレイ構成変更を、例外ではなく第一級のケースとして扱います。

## ステータス

初期スキャフォールド段階です。最初のマイルストーンは、`NSScreen` ごとにボーダーレスの動画ウィンドウを 1 枚配置できる最小の AppKit 壁紙エンジンです。

## ローカル開発

```sh
swift build
swift run n0vamux -- /path/to/video.mp4
```

動画パスを渡さない場合はプレースホルダーの壁紙ウィンドウが開き、メディアなしでディスプレイ配置を確認できます。

## 設計ドキュメント

- [設計](docs/design.md#日本語)
- [拡張オプション](docs/extension-options.md#日本語)
- [オリジナル N0vaMac メモ](docs/original-n0vamac-notes.md#日本語)
