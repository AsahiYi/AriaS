<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="https://arias.yililas.com/assets/icon-dark.webp">
  <source media="(prefers-color-scheme: light)" srcset="https://arias.yililas.com/assets/icon-light.webp">
  <img alt="AriaS Icon" src="https://arias.yililas.com/assets/icon-light.webp" width="96">
</picture>

# AriaS

**将珍藏的故事，温柔捧在掌心。**  
*献给 iPhone 与 iPad 的原生多引擎视觉小说播放器（SwiftUI · Metal · Rust）*

**简体中文** · [English](README_EN.md) · [日本語](README_JA.md)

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
  <strong>🌐 官方网站：<a href="https://arias.yililas.com">https://arias.yililas.com</a></strong> ·
  <a href="https://github.com/AsahiYi/AriaS/releases/latest">下载最新版 IPA</a> ·
  <a href="https://arias.yililas.com/privacy">隐私政策</a> ·
  <a href="https://arias.yililas.com/support">技术支持 &amp; FAQ</a>
</p>

<br>

<img src="docs/screenshots/hero-showcase.jpg" alt="AriaS Showcase" width="100%">

</div>

---

> [!NOTE]
> **仓库范围说明**：本仓库仅开源 **AriaS 纯净 iOS 宿主壳**（SwiftUI 界面层、Metal 渲染管线、归档导入器、双源封面搜索，以及零第三方依赖的 Rust 识别与存档核心 `lilas-core`）。  
> **本仓库不包含、不托管任何第三方游戏引擎源码、散装二进制框架或受版权保护的游戏内容。** 底层运行时均通过标准 C ABI（`arias_engine_abi.h`）以动态框架插件（`AriaS*.framework`）形式在运行期解耦加载。

---

## 实机预览

<div align="center">

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/screenshots/home-light.jpg" alt="浅色唱片首页" width="260">
      <br><sub><b>浅色唱片首页</b> · 专辑光盘书架与文件导入</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/screenshots/settings-dark.jpg" alt="深色设置面板" width="260">
      <br><sub><b>深色设置面板</b> · 外观主题、三语即时切换与悬浮球配置</sub>
    </td>
  </tr>
</table>

<br>

<img src="docs/screenshots/gameplay-cmvs.jpg" alt="横屏实机游玩画面" width="760">
<br><sub><b>横屏实机游玩</b> · 原生 Metal 高清视网膜渲染与半透明悬浮球菜单</sub>

</div>

---

## 核心特性

| 特性 | 说明 |
| :--- | :--- |
| **唱片书架与液态玻璃美学** | 专辑光盘式封面浏览、浅色 / 深色 / 跟随系统双境主题、三态自适应应用图标（含液态纯色玻璃）、Metal 渲染开屏与紫丁香手绘加载舞台 |
| **原生 Metal 渲染、画质增强与节能管线** | 三槽 `MTLTexture` 环形缓冲，内置三档即时热切换画质增强（**原生 Catmull-Rom / 清透锐化 FidelityFX CAS / 硬件超分 Apple MetalFX**）；静态阅读自动从 `60Hz` 降频至 `15Hz` 节能控温，轻触瞬间回升零延迟 |
| **零依赖 Rust 核心 (`lilas-core`)** | 毫秒级有界 I/O 扫描 25+ 种视觉小说与 2D 引擎目录结构、自动推荐文字编码（UTF-8 / GBK / Big5 / Shift-JIS）并提供防越界原子存档快照 |
| **顺手的触控与手柄交互** | 支持可自由拖拽的半透明悬浮球、全屏单/双/三指手势以及蓝牙手柄（Xbox / DualSense / Switch Pro）即连即用 |
| **智能封面匹配与候选预览** | 导入时自动静默匹配封面，详情页支持并发检索 **VNDB + Bangumi** 并按热度重排、人工预览点选或相册自选 |
| **兼容体检与 AI 修复提示词** | 一键扫描 PC 游戏目录结构、补丁冲突、文字编码与全 10 引擎 / WebView 诊断日志，提供安全一键修复并生成已自动脱敏的结构化 AI 适配修复提示词 |
| **私密离线 · 三语即切** | 零账号、零广告、零埋点追踪，全部收藏与存档仅存设备本地；应用内免重启实时切换 **简体中文 / 日本語 / English** |

---

## 获取与安装（iOS / iPadOS 17.0+，免越狱 · 无需 JIT）

- **产品官网与文档**：[https://arias.yililas.com](https://arias.yililas.com)
- **方式一 · 直接下载 IPA 安装**：
  1. 前往 [GitHub Releases](https://github.com/AsahiYi/AriaS/releases/latest) 下载最新的 `AriaS-<version>-unsigned.ipa`（附 `.sha256` 校验值）。
  2. 使用 **SideStore**、**AltStore**、**LiveContainer** 或自签工具安装至 iPhone / iPad。
  3. 将您**合法拥有**的 PC 视觉小说目录或 ZIP 压缩包放入系统「文件」App 的 `AriaS` 目录，打开软件即可自动识别并生成光盘封面。
- **方式二 · 添加 SideStore / AltStore 软件源（推荐官网加速源，自动追更）**：

```text
https://arias.yililas.com/source.json
```

> 备用 GitHub 镜像源：`https://raw.githubusercontent.com/AsahiYi/AriaS/main/source.json`

---

## 动态插件命名契约（`AriaS*.framework`）

`EngineRegistry.swift` 会在运行时扫描 `AriaS.app/Frameworks/` 下遵循统一 C ABI（[arias_engine_abi.h](ios/AriaS/Engine/arias_engine_abi.h)）的可选动态引擎框架：

| 引擎生态 | 动态框架名称 |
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

## 仓库结构

```text
AriaS/
├── docs/screenshots/                # 实机界面截图与宣传图
├── ios/
│   ├── project.yml                  # XcodeGen 工程清单（iOS 17.0+）
│   └── AriaS/
│       ├── App/                     # 入口、方向与窗口生命周期
│       ├── Bridge/                  # Swift <-> Rust C FFI 桥接
│       ├── Engine/                  # EngineRegistry、AriaSEngineSession、arias_engine_abi.h
│       ├── Models/                  # 作品条目、文字编码与渲染模式模型
│       ├── Player/                  # Metal 画布、着色器、触控层、悬浮球与手柄桥接
│       ├── Resources/               # 品牌开屏资源与 PrivacyInfo.xcprivacy
│       ├── Services/                # 游戏库管理、ZIP64 解压、诊断日志、封面检索
│       └── UI/                      # 专辑首页、书架、设置、三语本地化与设计系统
├── rust/
│   ├── Cargo.toml
│   └── lilas-core/                  # 零依赖引擎探测器、存档安全守护、C ABI v1
├── scripts/
│   ├── build_rust_ios.sh            # 编译 LilaSCore.xcframework（device / simulator / both）
│   └── build_ipa_macos.sh           # 生成 Xcode 工程并构建无签名 IPA / 模拟器 App
└── source.json                      # SideStore / AltStore 标准软件源清单
```

---

## 从源码构建（macOS）

### 环境要求
- macOS + Xcode 16 或更高版本（iOS 17.0+ SDK）
- Rust 工具链（`rustup target add aarch64-apple-ios x86_64-apple-ios aarch64-apple-ios-sim`）
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)（`brew install xcodegen`）

```bash
# 运行 Rust 核心单元测试
cargo test --manifest-path rust/Cargo.toml

# 构建 iOS 模拟器 Debug .app
./scripts/build_ipa_macos.sh simulator

# 构建 iOS 真机 Release 无签名 IPA（产物输出至 out/AriaS-<version>-unsigned.ipa）
./scripts/build_ipa_macos.sh device
```

> 若您在本地持有自行构建的 `AriaS*.framework` 动态插件，可在执行 `build_ipa_macos.sh` 前将其放入 `ios/Vendor/Frameworks/`（真机 `arm64`）或 `ios/Vendor/SimFrameworks/`（模拟器），构建脚本将自动完成嵌入与签名校验。  
> 如需构建面向 App Store 的合规变体，请在 `xcodebuild` 中传入 `SWIFT_ACTIVE_COMPILATION_CONDITIONS=APP_STORE`。

---

## 合规与免责声明

AriaS 仅为纯本地多媒体与脚本运行容器，**不包含、不链接、亦不分发任何受版权保护的游戏本体、剧本、立绘或音频素材**。用户须自行准备并仅导入合法拥有的正版个人副本。

## 开源许可

本仓库源代码基于 [MIT License](LICENSE) 开源；第三方接口与打包分发说明详见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

<br>

<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://arias.yililas.com/assets/lilas-logo-dark.webp">
    <source media="(prefers-color-scheme: light)" srcset="https://arias.yililas.com/assets/lilas-logo-light.webp">
    <img alt="LilaS" src="https://arias.yililas.com/assets/lilas-logo-light.webp" width="116">
  </picture>
  <p><sub><a href="https://arias.yililas.com">arias.yililas.com</a> · Crafted by AsahiYi · © 2026 AriaS · LilaS</sub></p>
</div>
