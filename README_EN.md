<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://arias.yililas.com/assets/icon-dark.webp">
  <source media="(prefers-color-scheme: light)" srcset="https://arias.yililas.com/assets/icon-light.webp">
  <img alt="AriaS Icon" src="https://arias.yililas.com/assets/icon-light.webp" width="96">
</picture>

# AriaS

**Keep every treasured story gently in your palm.**  
*A native multi-engine visual novel player for iPhone & iPad (SwiftUI · Metal · Rust)*

[简体中文](README.md) · **English** · [日本語](README_JA.md)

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
  <strong>🌐 Official Website: <a href="https://arias.yililas.com">https://arias.yililas.com</a></strong> ·
  <a href="https://github.com/AsahiYi/AriaS/releases/latest">Download Latest IPA</a> ·
  <a href="https://arias.yililas.com/privacy">Privacy Policy</a> ·
  <a href="https://arias.yililas.com/support">Support &amp; FAQ</a>
</p>

<br>

<img src="docs/screenshots/hero-showcase.jpg" alt="AriaS Showcase" width="100%">

</div>

---

> [!NOTE]
> **Repository Scope**: This repository publishes **only the clean-room iOS host shell of AriaS** — the SwiftUI interface, Metal frame renderer, archive importer, opt-in cover metadata search, and zero-dependency Rust core (`lilas-core`).  
> **No third-party game engine source code, prebuilt engine frameworks, or copyrighted game assets are included or hosted in this repository.** Native runtime plugins are decoupled and dynamically discovered at runtime as `AriaS*.framework` bundles via the clean C ABI (`arias_engine_abi.h`).

---

## Screenshots

<div align="center">

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/home-light.jpg" alt="Light Mode Album Home" width="260">
      <br><sub><b>Light Mode Album Home</b> · Disc shelf &amp; Files import</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/settings-dark.jpg" alt="Dark Mode Settings" width="260">
      <br><sub><b>Dark Mode Settings</b> · Themes, instant trilingual UI &amp; floating orb</sub>
    </td>
  </tr>
</table>

<br>

<img src="docs/screenshots/gameplay-cmvs.jpg" alt="Landscape Gameplay" width="760">
<br><sub><b>Landscape Gameplay</b> · Native Retina Metal canvas with translucent floating menu orb</sub>

</div>

---

## Highlights

| Feature | Details |
| :--- | :--- |
| **Album-Inspired Library & Liquid Glass UI** | Interactive CD-disc shelf, adaptive Light / Dark / System themes, 3-state app icons (including tinted glass), Metal-rendered brand intro, and hand-drawn lilac loading stage |
| **Adaptive Metal Pipeline & Image Enhancement** | 3-slot `MTLTexture` ring buffer with live-switchable 3-tier enhancement (**Native Catmull-Rom / FidelityFX CAS Sharpening / Apple MetalFX Spatial Upscaling**); automatically throttles from `60Hz` to `15Hz` during static dialogue to stay cool and power-efficient |
| **Zero-Dependency Rust Core (`lilas-core`)** | Fast bounded I/O scanner recognizing 25+ visual novel & 2D engine layouts, recommending legacy encodings (`UTF-8` / `GBK` / `Big5` / `Shift-JIS`), and guarding atomic save snapshots |
| **Fluid Touch & Gamepad Controls** | Draggable translucent floating menu orb, 1/2/3-finger fullscreen gestures, and native Bluetooth controller support (Xbox / DualSense / Switch Pro) |
| **Smart Cover Lookup & Candidate Picker** | Silent background cover matching on import, plus dual-source **VNDB + Bangumi** popularity-ranked candidate preview and photo library selection in Game Details |
| **Compatibility Doctor & AI Repair Prompt** | Inspects PC folder layout, patch conflicts, text encoding, and 10-engine + WebView diagnostic logs with safe one-tap fixes and a path-sanitized AI repair prompt |
| **Offline-First & Trilingual** | Zero accounts, zero ads, zero telemetry; instant in-app switching across **Simplified Chinese, Japanese, and English** |

---

## Installation (iOS / iPadOS 17.0+, No Jailbreak · No JIT)

- **Official Website**: [https://arias.yililas.com](https://arias.yililas.com)
- **Option 1 · Direct IPA Download**:
  1. Download the latest `AriaS-<version>-unsigned.ipa` (with `.sha256` checksum) from [GitHub Releases](https://github.com/AsahiYi/AriaS/releases/latest).
  2. Install onto your iPhone or iPad using **SideStore**, **AltStore**, **LiveContainer**, or your preferred signing tool.
  3. Place your **legally owned** visual novel folder or ZIP archive into the `AriaS` directory in the iOS Files app to automatically detect and catalog it.
- **Option 2 · SideStore / AltStore Source (Official CDN Feed)**:

```text
https://arias.yililas.com/source.json
```

> GitHub Raw mirror: `https://raw.githubusercontent.com/AsahiYi/AriaS/main/source.json`

---

## Plugin Framework Naming (`AriaS*.framework`)

`EngineRegistry.swift` discovers optional dynamic engine frameworks inside `AriaS.app/Frameworks/` that conform to [arias_engine_abi.h](ios/AriaS/Engine/arias_engine_abi.h):

| Engine Family | Framework Bundle |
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

## Building from Source (macOS)

- macOS with Xcode 16+ (iOS 17.0+ SDK), Rust toolchain (`aarch64-apple-ios` / `x86_64-apple-ios` / `aarch64-apple-ios-sim`), and [XcodeGen](https://github.com/yonaskolb/XcodeGen)

```bash
# Run Rust unit tests
cargo test --manifest-path rust/Cargo.toml

# Build iOS Simulator Debug .app
./scripts/build_ipa_macos.sh simulator

# Build iOS Device Release unsigned IPA (outputs to out/AriaS-<version>-unsigned.ipa)
./scripts/build_ipa_macos.sh device
```

> Place locally built `AriaS*.framework` bundles into `ios/Vendor/Frameworks/` (device `arm64`) or `ios/Vendor/SimFrameworks/` (simulator) before running `build_ipa_macos.sh`. For App Store builds, pass `SWIFT_ACTIVE_COMPILATION_CONDITIONS=APP_STORE` to `xcodebuild`.

---

## Legal & License

AriaS does **not** include, link to, or distribute any copyrighted game data. Users are solely responsible for supplying legally owned personal copies of their visual novels.  
Source code is licensed under the [MIT License](LICENSE). See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for details.

<br>

<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://arias.yililas.com/assets/lilas-logo-dark.webp">
    <source media="(prefers-color-scheme: light)" srcset="https://arias.yililas.com/assets/lilas-logo-light.webp">
    <img alt="LilaS" src="https://arias.yililas.com/assets/lilas-logo-light.webp" width="116">
  </picture>
  <p><sub><a href="https://arias.yililas.com">arias.yililas.com</a> · Crafted by AsahiYi · © 2026 AriaS · LilaS</sub></p>
</div>
