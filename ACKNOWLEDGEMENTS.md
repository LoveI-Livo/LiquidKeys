# 致谢与借鉴 · Acknowledgements

LiquidKeys 站在开源社区与业界公开探索的肩膀上。以下为本项目参考、借鉴与直接复用的来源，特此致谢。

## 核心技术：无跳转语音输入

| 来源 | 许可 | 借鉴内容 |
|------|------|----------|
| [stephancill/ios-keyboard-dictation](https://github.com/stephancill/ios-keyboard-dictation) | MIT | 隐藏 `WKWebView` + `getUserMedia` 实现键盘内录音的完整参考实现。本项目 `ios/Sources/LiquidKeysKeyboard/WebAudioCapture.swift` 基于其代码，并适配中文识别与主题化 UI。 |
| [Raycast](https://www.raycast.com/) iOS 1.5.5 | 产品行为参考 | 首个在商业产品中落地「键盘内听写免跳转」的团队，公开了通过 WebKit 采集的可行路径。 |
| [KeyboardKit 11.3](https://keyboardkit.com/blog/2026/11/20/raycast-has-solved-keyboard-dictation-without-main-app-round-trip) | 技术说明参考 | 将 `.inKeyboard` 听写引擎纳入 SDK，验证方案通用性；其技术博文厘清了权限归属与心跳保护机制。 |

> 相关媒体报道（仅作背景参考，非代码来源）：腾讯新闻、IT之家、Cult of Mac 于 2026 年 11 月对上述方案的报道。

## 框架与平台

- **Apple**：`Speech`、`AVFoundation`、`WebKit`、`UIKit`、`SwiftUI`（iOS 端）。
- **Google / AndroidX**：`InputMethodService`、`SpeechRecognizer`、`Material Components`、`Core-KTX`（Android 端）。

## 设计参考

- 交互布局与视觉节奏参考了主流中文输入法的通用范式（九个键、候选栏、功能键排布），但**所有美术素材、图标、颜色均为本项目自行绘制/定义**，未使用任何第三方受版权保护的素材。

## 词库

- 内置拼音常用词库为本项目自建的小型离线词表（约百余词条），用于演示候选与联想逻辑，不含任何第三方词典数据。

## 如何补充致谢

若你在使用/二次开发中引入了新的第三方代码或数据，请在提交 PR 时同步更新本文件，注明来源、许可证与用途。
