# Third-Party Notices

This repository contains the original iOS host application (`ios/AriaS/`) and Rust core library (`rust/lilas-core/`) of **AriaS**, released under the [MIT License](LICENSE).

## Scope of This Repository

- This repository does **not** bundle, vendor, or distribute any third-party game engine binaries, copyrighted game assets, scripts, artwork, or audio files.
- Prebuilt dynamic engine frameworks (`AriaS*.framework`) are loaded dynamically at runtime via the C ABI declared in `ios/AriaS/Engine/arias_engine_abi.h` when present in `AriaS.app/Frameworks/`.

## Online Metadata Services (Opt-In)

When the user explicitly triggers cover art lookup in a game's detail sheet, AriaS queries public community metadata APIs:

- **VNDB Kana API v2** — https://api.vndb.org/
- **Bangumi API v0** — https://api.bgm.tv/

No user data, game files, saves, or device identifiers are uploaded.

## Packaged Binary Distributions

Official binary builds of AriaS may bundle separately licensed native runtime frameworks, multimedia decoders (such as OpenAL Soft, Ogg/Vorbis/Opus, libpng, libjpeg-turbo, zlib, FreeType), and fallback CJK fonts (Noto Sans CJK under SIL OFL 1.1). Users must only run legally owned personal copies of visual novel titles.
