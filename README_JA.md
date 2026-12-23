<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://arias.yililas.com/assets/icon-dark.webp">
  <source media="(prefers-color-scheme: light)" srcset="https://arias.yililas.com/assets/icon-light.webp">
  <img alt="AriaS Icon" src="https://arias.yililas.com/assets/icon-light.webp" width="96">
</picture>

# AriaS

**大切な物語を、手のひらにそっと。**  
*iPhone / iPad 向けネイティブ・マルチエンジンノベルゲームプレイヤー（SwiftUI · Metal · Rust）*

[简体中文](README.md) · [English](README_EN.md) · **日本語**

<p>
  <a href="https://arias.yililas.com">
    <img src="https://img.shields.io/badge/Website-arias.yililas.com-7C5BA6?style=flat-square&logo=safari&logoColor=white" alt="Website arias.yililas.com">
  </a>
  <a href="https://github.com/AsahiYi/AriaS/releases/latest">
    <img src="https://img.shields.io/badge/Release-v0.3.7-9E82B3?style=flat-square&logo=apple&logoColor=white" alt="Release v0.3.7">
  </a>
  <img src="https://img.shields.io/badge/iOS%20%2F%20iPadOS-17.0%2B-463956?style=flat-square" alt="iOS 17.0+">
  <img src="https://img.shields.io/badge/SwiftUI%20%2B%20Metal-Native-7C699A?style=flat-square&logo=swift&logoColor=white" alt="SwiftUI + Metal">
  <img src="https://img.shields.io/badge/Rust-lilas--core-5E4B78?style=flat-square&logo=rust&logoColor=white" alt="Rust Core">
  <a href="LICENSE">
    <img src="https://img.shields.io/badge/License-MIT-C9B5D6?style=flat-square" alt="MIT License">
  </a>
</p>

<p>
  <strong>🌐 公式サイト：<a href="https://arias.yililas.com">https://arias.yililas.com</a></strong> ·
  <a href="https://github.com/AsahiYi/AriaS/releases/latest">最新 IPA ダウンロード</a> ·
  <a href="https://arias.yililas.com/privacy">プライバシーポリシー</a> ·
  <a href="https://arias.yililas.com/support">サポート &amp; FAQ</a>
</p>

<br>

<img src="docs/screenshots/hero-showcase.jpg" alt="AriaS Showcase" width="100%">

</div>

---

> [!NOTE]
> **リポジトリの対象範囲**：本リポジトリは **AriaS のクリーンルーム実装による iOS ホストシェルのみ**（SwiftUI UI、Metal レンダラー、アーカイブ取込、カバー検索、外部依存ゼロの Rust コア `lilas-core`）を公開しています。  
> **サードパーティ製ゲームエンジンのソースコード、バイナリフレームワーク、著作権のあるゲームデータは一切含まれません。** 各ランタイムは標準 C ABI（`arias_engine_abi.h`）経由で実行時に `AriaS*.framework` として動的ロードされます。

---

## スクリーンショット

<div align="center">

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/home-light.jpg" alt="ライトモード・ディスクホーム" width="260">
      <br><sub><b>ライトモード・ディスクホーム</b> · CD 書棚とファイル取込</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/settings-dark.jpg" alt="ダークモード・設定画面" width="260">
      <br><sub><b>ダークモード・設定画面</b> · 外観・3 言語即時切替・フローティング操作</sub>
    </td>
  </tr>
</table>

<br>

<img src="docs/screenshots/gameplay-cmvs.jpg" alt="横画面ゲームプレイ" width="760">
<br><sub><b>横画面プレイ実機</b> · Metal Retina 描画と半透明フローティングメニュー</sub>

</div>

---

## 主な特徴

| 機能 | 概要 |
| :--- | :--- |
| **ディスク書棚 & Liquid Glass デザイン** | CD ディスク風カバーブラウザ、ライト / ダーク / システム連動テーマ、3 状態アプリアイコン、Metal 起動演出とライラック読込画面 |
| **省電力 Metal 描画 & 3 段階画質強化** | 3 スロット `MTLTexture` リングと即時切替可能な 3 段階画質強化（**標準 Catmull-Rom / FidelityFX CAS 鮮明化 / Apple MetalFX 空間超解像**）。静止画面では `60Hz` から `15Hz` へ自動省電力化し、操作時に即復帰 |
| **外部依存ゼロの Rust コア (`lilas-core`)** | 25 種類以上のノベルゲーム構成を高速判定し、文字コード（UTF-8 / Shift-JIS / GBK / Big5）の自動推奨と安全なセーブスナップショット保護を提供 |
| **快適なタッチ操作 & コントローラー対応** | 自由配置できる半透明フローティングメニュー、1〜3 本指ジェスチャー、Bluetooth ゲームパッド（Xbox / DualSense / Switch Pro）に対応 |
| **高精度カバー検索 & 候補プレビュー** | 取込時の自動カバー取得に加え、詳細画面から **VNDB + Bangumi** を並列検索して候補一覧から選択可能 |
| **互換診断 & AI 修復プロンプト** | PC 版フォルダ構成・パッチ競合・文字コードと全 10 エンジン／WebView 診断ログを自動点検し、安全なワンタップ修復と匿名化済み AI 修復プロンプトを生成 |
| **完全オフライン設計・3 言語即時切替** | アカウント・広告・トラッキング一切なし。アプリ内から再起動不要で **日本語 / 简体中文 / English** を切り替え可能 |

---

## インストール方法（iOS / iPadOS 17.0+・脱獄不要・JIT 不要）

- **公式サイト**：[https://arias.yililas.com](https://arias.yililas.com)
- **方法 1 · IPA を直接ダウンロード**：[GitHub Releases](https://github.com/AsahiYi/AriaS/releases/latest) から最新の `AriaS-<version>-unsigned.ipa` を取得し、SideStore / AltStore / LiveContainer 等でインストールします。
- **方法 2 · SideStore / AltStore ソース登録（公式高速ミラー推奨）**：

```text
https://arias.yililas.com/source.json
```

> GitHub Raw バックアップ：`https://raw.githubusercontent.com/AsahiYi/AriaS/main/source.json`

---

## プラグインフレームワーク命名規約（`AriaS*.framework`）

| エンジン系統 | フレームワーク名 |
| :--- | :--- |
| KiriKiri2 / Z | `AriaSKrKr.framework` |
| Artemis Engine | `AriaSArtemis.framework` |
| Siglus / RealLive / AVG32 / UK2 | `AriaSSiglus.framework` |
| BGI / Ethornell | `AriaSEthornell.framework` |
| FVP / Favorite | `AriaSFVP.framework` |
| SoftPAL | `AriaSSoftPAL.framework` |
| CMVS / CVNS | `AriaSCMVS.framework` |
| NScripter / ONScripter | `AriaSONS.framework` |
| Leaf (WHITE ALBUM 2) | `AriaSLeaf.framework` |
| Multi-Engine 2D Unified Core | `AriaSUnified.framework` |

---

## ソースからのビルド（macOS）

```bash
cargo test --manifest-path rust/Cargo.toml
./scripts/build_ipa_macos.sh simulator
./scripts/build_ipa_macos.sh device
```

---

## 免責事項 & ライセンス

AriaS はローカル実行環境のみを提供しており、著作権で保護されたゲーム本体・スクリプト・画像・音声を一切含みません。必ずご自身で正規購入したデータのみをご利用ください。  
ソースコードは [MIT License](LICENSE) で公開されています（詳細は [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)）。

<br>

<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://arias.yililas.com/assets/lilas-logo-dark.webp">
    <source media="(prefers-color-scheme: light)" srcset="https://arias.yililas.com/assets/lilas-logo-light.webp">
    <img alt="LilaS" src="https://arias.yililas.com/assets/lilas-logo-light.webp" width="116">
  </picture>
  <p><sub><a href="https://arias.yililas.com">arias.yililas.com</a> · Crafted by AsahiYi · © 2026 AriaS · LilaS</sub></p>
</div>
