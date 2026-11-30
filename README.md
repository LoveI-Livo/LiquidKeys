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

- **液态玻璃视觉体系**：多层毛玻璃 + 渐变描边 + 顶部内高光，模拟 iOS 26 Liquid Glass 的层次感；iOS 17 上用 `UIBlurEffect` 近似实现。
- **中文拼音输入**：内置离线常用词库，全拼联想 + 首字母联想，候选栏实时出词。
- **无跳转语音输入**：iOS 通过键盘内隐藏 `WKWebView` 让 WebKit 进程采集麦克风；Android 直接使用系统 `SpeechRecognizer`，二者均**无需跳转到主 App**。
- **可自定义**：背景风格（极光/暮色/纯色/自定义）、强调色、玻璃模糊强度、按键圆角/高度、按键音、触感反馈、深色模式。
- **反馈系统**：内置反馈面板（星级评分 + 类型选择 + 文本描述），提交后本地存档，主 App 内可查看/清空。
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

当前版本：**1.0.0**（版本号见根目录 [`VERSION`](VERSION) 文件；更新记录见 [`CHANGELOG.md`](CHANGELOG.md)）

> 版本号在以下位置保持一致，发布新版本时请同步修改：
> - `VERSION`（根目录）
> - `ios/project.yml` 的 `MARKETING_VERSION` / `CURRENT_PROJECT_VERSION`
> - `ios/Resources/Info.plist`、`KeyboardInfo.plist` 的 `CFBundleShortVersionString` / `CFBundleVersion`
> - `android/app/build.gradle.kts` 的 `versionName` / `versionCode`

## 下载与安装

### Android 安装

1. 下载 `LiquidKeys-v1.0.0-android-release.apk`。
2. 安装后打开 **LiquidKeys** App，按引导依次：授予麦克风权限 → 在系统设置中启用输入法 → 切换输入法。
3. 在任意输入框中切换到 LiquidKeys 即可使用。

> 本 APK 使用 **debug 签名**（便于自用直接安装）。如需正式发布，请用你自己的 keystore 签名。

### iOS 安装

iOS 输入法**必须用 Mac + Xcode 编译并签名**才能装到真机（Windows/Linux 无法完成最后一步）。三种方式：

1. **免费签名（自用，7 天有效期）**：用免费 Apple ID 在 Xcode 中打开工程，选择你的开发团队，连真机运行安装。
2. **付费开发者账号（688 元/年，1 年有效期）**：同上，签名有效期更长。
3. **GitHub Actions 云编译（无需本地 Mac）**：本仓库已配置 `.github/workflows/ios.yml`，在 macOS runner 上编译。但**装到真机仍需签名**——可在 CI 中做 ad-hoc 签名，或产出未签名 `.ipa` 后用 AltStore / Sideloadly 侧载。

编译安装步骤见 [构建](#构建)。

安装后在 **设置 → 通用 → 键盘 → 键盘** 中添加 LiquidKeys，并开启「允许完全访问」。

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

或使用 GitHub Actions：推送 tag 或手动触发 `Actions → Build iOS → Run workflow`。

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

<p align="center"><sub>LiquidKeys · 液态玻璃输入法 · v1.0.0</sub></p>
