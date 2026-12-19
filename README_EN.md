<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://arias.yililas.com/assets/icon-dark.webp">
  <source media="(prefers-color-scheme: light)" srcset="https://arias.yililas.com/assets/icon-light.webp">
  <img alt="AriaS Icon" src="https://arias.yililas.com/assets/icon-light.webp" width="120" style="border-radius: 26px;">
</picture>

# AriaS

**Keep every treasured story gently in your palm.**  
*A native multi-engine visual novel player for iPhone & iPad (SwiftUI · Metal · Rust)*

[简体中文](README.md) · **English** · [日本語](README_JA.md)

<p>
  <a href="https://github.com/AsahiYi/AriaS/releases/latest">
    <img src="https://img.shields.io/badge/Release-v0.3.5-9E82B3?style=flat-square&logo=apple&logoColor=white" alt="Release v0.3.5">
  </a>
  <img src="https://img.shields.io/badge/iOS%20%2F%20iPadOS-17.0%2B-463956?style=flat-square" alt="iOS 17.0+">
  <img src="https://img.shields.io/badge/SwiftUI%20%2B%20Metal-Native-7C699A?style=flat-square&logo=swift&logoColor=white" alt="SwiftUI + Metal">
  <img src="https://img.shields.io/badge/Rust-lilas--core-5E4B78?style=flat-square&logo=rust&logoColor=white" alt="Rust Core">
  <a href="LICENSE">
    <img src="https://img.shields.io/badge/License-MIT-C9B5D6?style=flat-square" alt="MIT License">
  </a>
  <a href="https://arias.yililas.com">
    <img src="https://img.shields.io/badge/Website-arias.yililas.com-9E82B3?style=flat-square&logo=safari&logoColor=white" alt="Website">
  </a>
</p>

<p>
  <a href="https://arias.yililas.com">Official Website</a> ·
  <a href="https://github.com/AsahiYi/AriaS/releases/latest">Download Latest IPA</a> ·
  <a href="https://arias.yililas.com/privacy">Privacy Policy</a> ·
  <a href="https://arias.yililas.com/support">Support &amp; FAQ</a>
</p>

<br>

<img src="https://arias.yililas.com/assets/vn-scene-ame.webp" alt="AriaS Showcase" width="820">

</div>

---

> [!NOTE]
> **Repository Scope**: This repository publishes **only the clean-room iOS host shell of AriaS** — the SwiftUI interface, Metal frame renderer, archive importer, opt-in cover metadata search, and zero-dependency Rust core (`lilas-core`).  
> **No third-party game engine source code, prebuilt engine frameworks, or copyrighted game assets are included or hosted in this repository.** Native runtime plugins are decoupled and dynamically discovered at runtime as `AriaS*.framework` bundles via the clean C ABI (`arias_engine_abi.h`).

---

## Highlights

| Feature | Details |
| :--- | :--- |
| **Album-Inspired Library & Liquid Glass UI** | Interactive CD-disc shelf, adaptive Light / Dark / System themes, 3-state app icons (including tinted glass), Metal-rendered brand intro, and hand-drawn lilac loading stage |
| **Adaptive Metal Frame Pipeline** | 3-slot `MTLTexture` ring buffer with 9-tap Catmull-Rom Retina scaling; automatically throttles from `60Hz` to `15Hz` during static dialogue to stay cool and power-efficient |
| **Zero-Dependency Rust Core (`lilas-core`)** | Fast bounded I/O scanner recognizing 25+ visual novel & 2D engine layouts, recommending legacy encodings (`UTF-8` / `GBK` / `Big5` / `Shift-JIS`), and guarding atomic save snapshots |
| **Fluid Touch & Gamepad Controls** | Draggable translucent floating menu orb, 1/2/3-finger fullscreen gestures, and native Bluetooth controller support (Xbox / DualSense / Switch Pro) |
| **Smart Cover Lookup & Candidate Picker** | Silent background cover matching on import, plus dual-source **VNDB + Bangumi** popularity-ranked candidate preview and photo library selection in Game Details |
| **Offline-First & Trilingual** | Zero accounts, zero ads, zero telemetry; instant in-app switching across **Simplified Chinese, Japanese, and English** |

---

## Installation (iOS / iPadOS 17.0+, No Jailbreak · No JIT)

### Option 1: Direct IPA Download
1. Download the latest `AriaS-<version>-unsigned.ipa` (with `.sha256` checksum) from [GitHub Releases](https://github.com/AsahiYi/AriaS/releases/latest).
2. Install onto your iPhone or iPad using **SideStore**, **AltStore**, **LiveContainer**, or your preferred signing tool.
3. Place your **legally owned** visual novel folder or ZIP archive into the `AriaS` directory in the iOS Files app to automatically detect and catalog it.

### Option 2: SideStore / AltStore Source
Add the following source URL in SideStore or AltStore to receive updates automatically:

```text
https://raw.githubusercontent.com/AsahiYi/AriaS/main/source.json
```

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
| Multi-Engine 2D Unified Core | `AriaSUnified.framework` |

---

## Repository Structure

```text
AriaS/
├── ios/
│   ├── project.yml                  # XcodeGen specification (iOS 17.0+)
│   └── AriaS/
│       ├── App/                     # App entry point, orientation & window lifecycle
│       ├── Bridge/                  # Swift <-> Rust C FFI bridge
│       ├── Engine/                  # EngineRegistry, AriaSEngineSession, arias_engine_abi.h
│       ├── Models/                  # GameItem, encoding & render mode models
│       ├── Player/                  # Metal canvas, shaders, touch overlay, floating orb, gamepad
│       ├── Resources/               # Brand intro assets & PrivacyInfo.xcprivacy
│       ├── Services/                # Library store, ZIP64 extractor, diagnostics, cover lookup
│       └── UI/                      # Album home, library, settings, localization, design system
├── rust/
│   ├── Cargo.toml
│   └── lilas-core/                  # Engine detector, save backup guard, C ABI v1
├── scripts/
│   ├── build_rust_ios.sh            # Build LilaSCore.xcframework (device / simulator / both)
│   └── build_ipa_macos.sh           # Generate Xcode project & build unsigned IPA / Simulator .app
└── source.json                      # SideStore / AltStore source feed
```

---

## Building from Source (macOS)

### Prerequisites
- macOS with Xcode 16+ (iOS 17.0+ SDK)
- Rust toolchain (`rustup target add aarch64-apple-ios x86_64-apple-ios aarch64-apple-ios-sim`)
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`)

### Run Rust Unit Tests
```bash
cargo test --manifest-path rust/Cargo.toml
```

### Build iOS Simulator App or Unsigned Device IPA
```bash
# iOS Simulator Debug .app
./scripts/build_ipa_macos.sh simulator

# iOS Device Release unsigned IPA (outputs to out/AriaS-<version>-unsigned.ipa)
./scripts/build_ipa_macos.sh device
```

> If you have locally built `AriaS*.framework` bundles, place them in `ios/Vendor/Frameworks/` (device `arm64`) or `ios/Vendor/SimFrameworks/` (simulator) before running `build_ipa_macos.sh`; they will be embedded and ad-hoc signed automatically.  
> For App Store compliant builds, pass `SWIFT_ACTIVE_COMPILATION_CONDITIONS=APP_STORE` to `xcodebuild`.

---

## Legal & Disclaimer

AriaS does **not** include, link to, or distribute any copyrighted game data. Users are solely responsible for supplying legally owned personal copies of their visual novels.

## License

The source code in this repository is licensed under the [MIT License](LICENSE). See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for details.

<br>

<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://arias.yililas.com/assets/lilas-logo-dark.webp">
    <source media="(prefers-color-scheme: light)" srcset="https://arias.yililas.com/assets/lilas-logo-light.webp">
    <img alt="LilaS" src="https://arias.yililas.com/assets/lilas-logo-light.webp" width="150">
  </picture>
  <p><sub>Crafted by AsahiYi · © 2026 AriaS · LilaS</sub></p>
</div>
