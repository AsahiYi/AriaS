# AriaS

**AriaS** (by LilaS) is a native iOS visual novel player shell built with **SwiftUI**, **Metal**, and a zero-dependency **Rust** core (`lilas-core`).

> This repository publishes the clean-room iOS host application, Metal frame renderer, UI/UX layer, game archive importer, and Rust engine/encoding detector. Third-party native engine binaries are decoupled as dynamically loaded `AriaS*.framework` plugins and are not distributed in this repository.

---

## Highlights

- **Album-Inspired Library & Liquid Glass UI**: CD-disc cover browser, adaptive Light / Dark / System themes, custom 3-state app icons, and Metal-rendered brand intro.
- **Zero-Dependency Rust Core (`lilas-core`)**: Fast bounded filesystem scanner that identifies 25+ visual novel & RPG engine layouts, detects cover artwork, recommends text encodings (`UTF-8` / `GBK` / `Big5` / `Shift-JIS`), and guards save-data snapshot backups.
- **Unified Native Engine Host (`AriaSEngineSession`)**: Loads compliant `AriaS*.framework` dynamic libraries at runtime via a clean C ABI (`arias_engine_abi.h`), driving a 3-slot Metal texture ring with ProMotion refresh pacing, touch/gesture translation, and Bluetooth gamepad support (Xbox / DualSense / Switch Pro).
- **Offline-First & Privacy-Clean**: Zero analytics, zero accounts, zero tracking. Optional cover lookup queries VNDB / Bangumi only when manually triggered by the user.
- **Trilingual UI**: Instant in-app switching across Simplified Chinese, Japanese, and English.

---

## Plugin Framework Naming

AriaS discovers optional dynamic engine frameworks inside `AriaS.app/Frameworks/` through `EngineRegistry.swift`:

| Engine Family | Framework Bundle |
| :--- | :--- |
| KiriKiri2 | `AriaSKrKr.framework` |
| Artemis Engine | `AriaSArtemis.framework` |
| Siglus / RealLive / AVG32 | `AriaSSiglus.framework` |
| BGI / Ethornell | `AriaSEthornell.framework` |
| FVP / Favorite | `AriaSFVP.framework` |
| SoftPAL | `AriaSSoftPAL.framework` |
| CMVS / CVNS | `AriaSCMVS.framework` |
| NScripter / ONScripter | `AriaSONS.framework` |
| Multi-Engine 2D Core | `AriaSUnified.framework` |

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
│       ├── Player/                  # Metal canvas, shaders, touch overlay, floating ball, gamepad
│       ├── Resources/               # Brand intro assets & PrivacyInfo.xcprivacy
│       ├── Services/                # Library store, ZIP64 extractor, diagnostics, cover lookup
│       └── UI/                      # Album home, library, settings, localization, design system
├── rust/
│   ├── Cargo.toml
│   └── lilas-core/                  # Engine detector, save backup guard, C ABI v1
└── scripts/
    ├── build_rust_ios.sh            # Build LilaSCore.xcframework (device / simulator / both)
    └── build_ipa_macos.sh           # Generate Xcode project & build unsigned IPA / Simulator .app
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

### Build iOS Simulator App or Unsigned IPA

```bash
# iOS Simulator Debug .app
./scripts/build_ipa_macos.sh simulator

# iOS Device Release unsigned IPA (outputs to out/AriaS-<version>-unsigned.ipa)
./scripts/build_ipa_macos.sh device
```

If you have prebuilt `AriaS*.framework` bundles, place them in `ios/Vendor/Frameworks/` (device `arm64`) or `ios/Vendor/SimFrameworks/` (simulator) before running `build_ipa_macos.sh`; the script will automatically embed and ad-hoc sign them.

---

## Legal & Disclaimer

AriaS does **not** include, link to, or distribute any copyrighted game data. Users are solely responsible for supplying legally owned personal copies of their games.

## License

The source code in this repository is licensed under the [MIT License](LICENSE). See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for details.
