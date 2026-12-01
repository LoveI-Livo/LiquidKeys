# LiquidKeys · 液态玻璃输入法

<p align="center">
  <b>一个以「液态玻璃（Liquid Glass）」为统一视觉语言的 iOS / Android 双端输入法</b><br/>
  支持 <b>键盘内无跳转语音输入</b>，点麦克风直接说话，不跳出当前 App。
</p>

---

## 目录

- [这是什么](#这是什么)
- [核心特性](#核心特性)
- [无跳转语音：原理与边界](#无跳转语音原理与边界)
- [版本](#版本)
- [下载与安装](#下载与安装)
  - [Android](#android安装)
  - [iOS](#ios安装)
- [构建](#构建)
- [目录结构](#目录结构)
- [配置与自定义](#配置与自定义)
- [隐私](#隐私)
- [作者与仓库](#作者与仓库)
- [致谢与借鉴](#致谢与借鉴)
- [许可证](#许可证)

---

## 这是什么

LiquidKeys 是一个实验性、可自用的第三方输入法工程，包含两套实现：

| 平台 | 技术栈 | 形态 |
|------|--------|------|
| iOS | Swift / UIKit + SwiftUI，键盘扩展（Keyboard Extension） | Xcode 工程（XcodeGen 生成） |
| Android | Kotlin / InputMethodService | Gradle 工程，可直接出 APK |

设计目标是在**不抄袭他人美术素材**的前提下，做出接近主流输入法（如微信输入法）的**布局与交互体验**，并把「液态玻璃」作为整套键盘的统一视觉语言——背景、按键、候选栏、反馈面板全部使用玻璃拟态。

> ⚠️ 本项目为个人自用与学习项目，非官方产品，与微信/腾讯无任何关联。

## 核心特性

- **液态玻璃视觉体系**：多层毛玻璃 + 渐变描边 + 顶部内高光，模拟 iOS 26 Liquid Glass 的层次感；iOS 16 起用 `UIBlurEffect` 近似实现。
- **中文拼音输入**：内置离线常用词库，全拼联想 + 首字母联想，候选栏实时出词。
- **无跳转语音输入**：iOS 通过键盘内隐藏 `WKWebView` 让 WebKit 进程采集麦克风；Android 直接使用系统 `SpeechRecognizer`，二者均**无需跳转到主 App**。
- **四种键盘布局**：全键盘、九宫格（T9）、小鹤双拼、手写（键盘内手写板自动识别）。
- **可自定义**：背景风格、强调色、玻璃模糊强度、按键圆角/高度、按键音与音量、触感五档、深色模式。
- **深度可配置的输入行为**：数字键盘样式（全键盘/九宫格）、上滑数字和符号、九宫格侧边栏、拼音分词键、拼音显示位置（输入框/候选栏）、双击空格句号、英文自动改正、输入后联想、模糊拼音。
- **常用语与剪贴板**：键盘内双页签面板，常用语最多 50 条，剪贴板最近 30 条，支持插入 / 复制 / 删除。
- **设置实时同步**：主 App 与键盘扩展通过 App Group 共享配置，App 里改完，切到其他 App 唤起键盘即生效；签名方式不支持 App Group 时，可在 App 首页复制配置、键盘设置里导入。
- **键盘内三页定制工具栏**：第一页单手模式 / 小程序，第二页边写边译 / 排版成图 / 字体滤镜 / 键盘调节 / 文字整理 / 灵动表达 / 问 AI / 繁体输入，第三页语音转文字 / 表情 / 键盘选择 / 定制工具栏 / 剪贴板 / 常用语 / 手写找字 / AI 录音笔。
- **边写边译**：键盘内语言横条（14 种目标语言），自动读取已输入内容或剪贴板文本，700ms 防抖自动翻译，译文一键插入。
- **换机助手**：二维码承载基础设置、常用语与剪贴板，另一台设备扫码即导入。
- **拼写 Plus**：智能拼写、表情包、Emoji、颜文字、拼写检查、灵动表达、问 AI、文字整理、排版成图，可逐项开关。
- **单机模式**：开启后不发起任何网络请求，拼音词库与手写识别全部本地完成。
- **缓存管理**：一键查看与清理缓存占用。
- **表情面板**：内置 Emoji 选择器与表情快捷栏。

## 无跳转语音：原理与边界

### iOS —— 让 WebKit 去拿麦克风

iOS 的键盘扩展（Keyboard Extension）被 Apple 沙箱**禁止直接访问麦克风**，这也是所有第三方输入法语音输入都要跳转主 App 的根本原因。2026 年 11 月，业界发现了绕过方式（Raycast 首发，随后 Hex / KeyboardKit 跟进）：

> 在键盘视图里挂一个 **1×1 pt、alpha 0.01 的隐藏 `WKWebView`**，通过 `getUserMedia` 请求麦克风。因为 WebKit 的媒体采集运行在**独立的 WebContent / GPU 进程**中，麦克风权限判给了 WebKit 进程，而不是键盘进程，从而绕开了键盘扩展的限制。

音频链路：

```
键盘扩展(Swift) → 隐藏WKWebView(JS getUserMedia) → WebKit GPU进程采集麦克风
   → 降采样到 16kHz Int16 PCM → postMessage(base64) 回传 Swift
   → SFSpeechRecognitionRequest 流式识别 → textDocumentProxy.insertText 上屏
```

并带**心跳保护**：原生每秒发 `captureHeartbeat()`，网页连续 3 秒无心跳则自动关麦，防止键盘被系统回收后麦克风悬空开启。

**边界与前提：**
- 依赖「允许完全访问」开启。
- 主 App 需先完成一次麦克风 + 语音识别授权（键盘无法弹权限框）。
- 该方案依赖 WebKit 行为，**并非 Apple 官方开放的能力，未来 iOS 更新可能封堵**。本项目已封装为可替换引擎，便于届时回退到「主 App 录音」方案。

### Android —— 原生支持

Android 的 `InputMethodService` 可直接调用 `SpeechRecognizer` 录音，系统本就允许输入法访问麦克风，**无需跳转**，实现更直接。

## 版本

当前版本：**1.5.1**（版本号见根目录 [`VERSION`](VERSION) 文件；更新记录见 [`CHANGELOG.md`](CHANGELOG.md)）

> 版本号在以下位置保持一致，发布新版本时请同步修改：
> - `VERSION`（根目录）
> - `ios/project.yml` 的 `MARKETING_VERSION` / `CURRENT_PROJECT_VERSION`
> - `ios/Resources/Info.plist`、`KeyboardInfo.plist` 的 `CFBundleShortVersionString` / `CFBundleVersion`
> - `android/app/build.gradle.kts` 的 `versionName` / `versionCode`

## 下载与安装

所有产物都在 [Releases v1.1.0](https://github.com/LoveI-Livo/LiquidKeys/releases/tag/v1.1.0)：

| 文件 | 说明 | 能否直接安装 |
|------|------|--------------|
| `LiquidKeys-v1.1.0-android-release.apk` | Android 正式包（4.6 MB，自签名） | ✅ 下载即可装 |
| `LiquidKeys-v1.1.0-android-debug.apk` | Android 调试包 | ✅ 可装 |
| `LiquidKeys-v1.1.0-ios-unsigned.ipa` | **iOS 未签名包**（3.8 MB，arm64，含键盘扩展与图标） | ⚠️ 需自签后安装 |
| `LiquidKeys-v1.1.0-source.zip` | **全量源码**（iOS + Android + 文档） | — |
| `LiquidKeys-v1.1.0-ios-source.zip` | **iOS 源码单独包** | — |
| `LiquidKeys-v1.1.0-android-source.zip` | **Android 源码单独包** | — |

### Android 安装

1. 下载 [`LiquidKeys-v1.1.0-android-release.apk`](https://github.com/LoveI-Livo/LiquidKeys/releases/download/v1.1.0/LiquidKeys-v1.1.0-android-release.apk)。
2. 安装后打开 **LiquidKeys** App，按引导依次：授予麦克风权限 → 在系统设置中启用输入法 → 切换输入法。
3. 在任意输入框中切换到 LiquidKeys 即可使用。

> APK 使用项目自签名密钥签名，未经应用商店审核。安装前请确认来源为本仓库 Release。

### iOS 安装（务必先读）

**iOS 没有「下载即装」的安装包。** Apple 要求每个应用必须用开发者证书签名并与设备绑定，本项目作为个人开源项目无法提供通用签名。

仓库已提供由 GitHub Actions 在 macOS 上真实编译产出的未签名包 [`LiquidKeys-v1.1.0-ios-unsigned.ipa`](https://github.com/LoveI-Livo/LiquidKeys/releases/download/v1.1.0/LiquidKeys-v1.1.0-ios-unsigned.ipa)（arm64，主 App + 键盘扩展，最低 iOS 16.0）。你只需用自己的 Apple ID 给它签一次名，即可装上 iPhone。

详细步骤见 **[docs/IPA-INSTALL.md](docs/IPA-INSTALL.md)**；构建环境问题见 **[docs/IOS-BUILD-TROUBLESHOOTING.md](docs/IOS-BUILD-TROUBLESHOOTING.md)**；也可用根目录 `codemagic.yaml` 在 Codemagic 上云端构建。

简要对比：

| 路线 | 需要 | 成本 | 有效期 |
|------|------|------|--------|
| A. Mac + Xcode 自编译 | Mac、数据线、免费 Apple ID | 0 元 | 7 天，到期重签 |
| B. Windows + Sideloadly / AltStore | Windows、数据线、免费 Apple ID、未签名 ipa | 0 元 | 7 天（App Group 可能失效） |
| C. 付费开发者账号 | Apple Developer Program | 688 元/年 | 1 年 |

> iOS 17 无法使用 TrollStore 永久安装（仅支持 14.0–16.6.1 及部分 17.0 beta）。市面上「免签安装」「描述文件装 App」均为骗局或不稳定方案。

安装后在 **设置 → 通用 → 键盘 → 键盘** 中添加 LiquidKeys，并开启「允许完全访问」。

> **关于设置同步**：LiquidKeys 用 App Group `group.com.liquidkeys.keyboard` 让主 App 和键盘共享设置。免费 Apple ID 与通配符企业证书通常不带这项授权，此时 App 首页的同步条会变成橙色：点「复制配置」，再进键盘「定制工具栏 › 同步 › 从剪贴板导入配置」，一次性把全部设置同步过去。带 App Group 的证书（付费开发者账号、TrollStore）则改完即生效。

## 版本更新记录与检测更新

应用内提供完整的更新展示，结构与仓库发布记录一致：

- **关于页 → 版本更新记录**：按 **大版本 → 次版本 → 补丁版本** 三层折叠，当前版本带「当前」标记，展开可看逐条变更。
- **关于页 → 检测更新**：读取本仓库 Releases 比对版本号，状态显示 `已是最新版本` / `发现新版本 x.y.z` / `检查失败`，可关闭自动检查。
- **更新内容弹窗**：首次安装或版本变化后自动展示当前版本更新内容一次，历史版本只在版本记录里查看。
- 应用内同时提供**免责声明**入口（完整版见 [DISCLAIMER.md](DISCLAIMER.md)）。

## 构建

### Android

```bash
cd android
# 确保已安装 Android SDK 34 与 build-tools 34
./gradlew assembleRelease      # 产物: android/app/build/outputs/apk/release/
```

### iOS

工程用 [XcodeGen](https://github.com/yonaskolb/XcodeGen) 从 `ios/project.yml` 生成。

```bash
cd ios
brew install xcodegen
xcodegen generate
open LiquidKeys.xcodeproj
# 在 Xcode 中设置你的 DEVELOPMENT_TEAM 与 Bundle Identifier，连接真机运行
```

或使用 GitHub Actions：推送 tag 或手动触发 `Actions → Build iOS → Run workflow`，产物为未签名 `.ipa`（Artifacts 中下载）。

> CI 使用 `runs-on: macos-15-intel`。`macos-14` / `macos-15` / `macos-latest` 在部分账号下会指向 arm64 机器并直接报 `The configuration 'macos-14-arm64-us-default' is not supported`，job 表现为 1–3 秒 `cancelled`、runner 为空——这不是代码问题，换 Intel 标签即可正常调度。

## 目录结构

```
LiquidKeys/
├── VERSION                     版本号（单一来源）
├── CHANGELOG.md                更新日志（版本说明只写在这里）
├── ACKNOWLEDGEMENTS.md         致谢与借鉴来源
├── LICENSE                     MIT
├── ios/
│   ├── project.yml             XcodeGen 工程定义
│   ├── Resources/              Info.plist / entitlements / Assets
│   └── Sources/
│       ├── LiquidKeysApp/      主 App（权限引导、设置、反馈、缓存）
│       └── LiquidKeysKeyboard/ 键盘扩展
│           ├── Theme.swift                 主题与液态玻璃视图
│           ├── KeyboardLayout.swift        键盘布局
│           ├── PinyinEngine.swift          拼音候选引擎
│           ├── WebAudioCapture.swift       ★ 无跳转录音（隐藏 WKWebView）
│           ├── KeyboardViewController.swift 键盘主控
│           ├── KeyboardViews.swift         顶栏/候选栏/Emoji
│           └── FeedbackViewController.swift 反馈面板
├── android/
│   └── app/src/main/java/com/liquidkeys/keyboard/
│       ├── LiquidKeysService.kt    ★ 输入法服务
│       ├── GlassDrawable.kt        液态玻璃绘制
│       ├── PinyinEngine.kt         拼音引擎
│       ├── DictationManager.kt     语音识别
│       ├── Prefs.kt / SettingsActivity.kt / MainActivity.kt
│       ├── FeedbackDialog.kt / FeedbackStore.kt
│       └── CacheManager.kt
└── .github/workflows/          CI 编译
```

## 配置与自定义

- **iOS**：主 App「设置」页可调背景风格、强调色、模糊强度、圆角、按键高度、按键音、触感、深色。
- **Android**：主 App →「个性化设置」调同样项目，并含缓存清理与反馈查看。
- **扩展词库**：iOS 将 `lexicon.json`（`[{"pinyin":"nihao","word":"你好","weight":100}]`）放入 Bundle 或 App Group 目录；Android 可放入 `assets/`。

## 隐私

- 拼音候选**完全离线**，无任何网络请求。
- 语音识别：iOS 使用 Apple `SFSpeechRecognizer`（隐私由 Apple 处理）；Android 使用系统 `SpeechRecognizer`（部分设备可能走系统/厂商网络服务，取决于系统实现）。
- 反馈内容仅**保存在本机**，不会自动上传。

## 作者与仓库

- **作者 / 维护者**：Love-Li（GitHub: [@LoveI-Livo](https://github.com/LoveI-Livo)）
- **仓库**：本仓库为作者个人自用与学习项目，代码由作者组织与维护。
- **性质说明**：本项目与 Apple、腾讯、微信输入法及其他任何商业输入法公司**均无关联**，不代表其官方立场；「微信输入法」等名称仅用于描述交互风格对标，不构成任何授权或关联。

## 致谢与借鉴

无跳转语音输入的核心思路来自开源社区，特此致谢（详见 [`ACKNOWLEDGEMENTS.md`](ACKNOWLEDGEMENTS.md)）：

- **stephancill / ios-keyboard-dictation**（MIT）：隐藏 `WKWebView` + `getUserMedia` 实现键内录音的完整参考实现，本项目的 `WebAudioCapture.swift` 基于其方案并做中文适配。
- **Raycast**：首个在产品中落地「键盘内听写免跳转」的团队，公开了可行路径。
- **KeyboardKit**：将 `.inKeyboard` 听写引擎纳入 SDK，验证了方案的通用性。
- Apple `Speech` / `AVFoundation` / `WebKit` 官方框架。

## 许可证

本项目采用 [MIT License](LICENSE)。

---

<p align="center"><sub>LiquidKeys · 液态玻璃输入法 · v1.1.0</sub></p>
