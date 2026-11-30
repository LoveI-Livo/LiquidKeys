# iOS 构建排障（GitHub Actions）

> 记录时间：2026-11-30　适用版本：v1.0.0
> 本文件只写**实测验证过**的结论，每条都对应本仓库真实运行记录。

---

## 现象一：job 1–3 秒就 `cancelled`，runner 名为空

### 特征

| 字段 | 值 |
|------|-----|
| status | `completed` |
| conclusion | `cancelled`（run 列表里可能显示 failure） |
| 耗时 | 1–3 秒 |
| `runner_name` | 空 |
| `steps` | 空数组 |
| Android job（ubuntu） | 同一 run 内正常成功 |

### 根因（已确认）

点开 job 详情，Annotations 里只有一行：

```
The configuration 'macos-14-arm64-us-default' is not supported
```

意思是：**workflow 请求的 macOS runner 配置，当前账号不支持**。`macos-14`、`macos-15`、`macos-latest` 这些标签在部分账号/区域下会被解析成 **arm64（Apple Silicon）** 机型，而这类机型对个人免费账号不一定开放。job 还没分配到机器就被取消，因此 `steps` 为空、`runner_name` 为空——**这跟代码、跟 Xcode 版本、跟 workflow 语法都无关**。

### 解法

把 `runs-on` 换成 **Intel 机型标签**：

```yaml
jobs:
  build:
    runs-on: macos-15-intel     # 关键
```

本仓库 `.github/workflows/ios.yml` 已使用该标签，实测可正常调度并产出 `.ipa`。

> 备选标签：`macos-13`（Intel，较旧，Xcode 版本偏低）、`macos-15-intel`（推荐）。
> 不要用 `macos-14` / `macos-15` / `macos-latest`，除非你确认账号能拿到 arm64 机器。

### 如何快速判断是不是这个问题

看 job 的 **Annotations**（不是日志，这时根本没有日志）：

- 出现 `The configuration 'macos-XX-arm64-...' is not supported` → 换 Intel 标签，立刻解决。
- 出现 `The job was not started because ... spending limit` / `payment method` → 才是计费问题，见现象二。

---

## 现象二：真的是计费 / 账号限制

如果注解里明确提到 spending limit、payment method 或账号被限制，才属于这一类：

1. **私有仓库**使用 macOS runner 一定计费，需要有效付款方式（公开仓库在免费额度内不产生费用，但部分新账号仍会被要求验证）。
2. **新注册账号**可能被临时限制高成本 runner。
3. 组织把 spending limit 设为 0。

处理：GitHub → Settings → Billing and plans → Payment information 添加付款方式；或把仓库设为 **public**；或改用 Codemagic（见现象四）。

---

## 现象三：runner 起来了，但编译报错

这类才是代码问题，日志里会有明确的 `error:` 行。本项目实际遇到并已修复的几类：

| 报错 | 原因 | 修复 |
|------|------|------|
| `cannot find 'Theme' in scope` | 共享类型只放在键盘 target 目录，主 App target 没编译到 | 抽出 `ios/Sources/Shared/`，两个 target 都 include |
| `UIColor ... does not conform to ShapeStyle` | SwiftUI 的 `.tint` / `.fill` / `.foregroundStyle` 只接受 `Color` | 用 `Color(uiColor:)` 包一层 |
| `value of type 'UIColor' has no member 'opacity'` | 同上 | `Color(uiColor: x).opacity(...)` |
| `type 'X' does not conform to protocol 'Hashable'` | 成员类型没实现 Hashable | 给成员类型补 `Hashable` |
| `cannot find 'UIApplication' in scope` | 缺 UIKit 导入 | `#if canImport(UIKit) import UIKit #endif` |
| `unable to type-check this expression in reasonable time` | 多数是**上游类型缺失**引发的连锁反应，其次才是 ViewBuilder 过深 | 先修 `cannot find` 类错误；仍报错再把 body 拆成多个 computed property |

> 经验：Swift 的「类型推断超时」很多时候是假象——把缺失的类型补上，报错自动消失。不要一上来就拆表达式。

---

## 现象四：想完全绕开 GitHub Actions

用仓库根目录的 `codemagic.yaml`：

1. 注册 [Codemagic](https://codemagic.io)，用 GitHub 账号登录并授权本仓库。
2. 添加应用时选择 `LiquidKeys`，Codemagic 会自动读取 `codemagic.yaml`。
3. 免费额度为每月 500 分钟 macOS（M2），一次构建约 8–12 分钟。

也可以在本地 Mac 上构建：

```bash
cd ios
brew install xcodegen
xcodegen generate
open LiquidKeys.xcodeproj
```

---

## 已验通的 workflow 关键片段

```yaml
jobs:
  build:
    runs-on: macos-15-intel
    steps:
      - uses: actions/checkout@v4
      - run: brew install xcodegen
      - working-directory: ios
        run: xcodegen generate
      - working-directory: ios
        run: |
          xcodebuild \
            -project LiquidKeys.xcodeproj \
            -scheme LiquidKeys \
            -configuration Release \
            -sdk iphoneos \
            -destination 'generic/platform=iOS' \
            -derivedDataPath build \
            CODE_SIGNING_ALLOWED=NO \
            CODE_SIGNING_REQUIRED=NO \
            CODE_SIGN_IDENTITY="" \
            build
      - working-directory: ios
        run: |
          APP=$(find build/Build/Products/Release-iphoneos -maxdepth 1 -name "*.app" -type d | head -1)
          mkdir -p Payload && cp -R "$APP" Payload/
          zip -qry LiquidKeys-unsigned.ipa Payload
```

产物为**未签名** `.ipa`，安装前必须用自己的 Apple ID 签名，见 [IPA-INSTALL.md](IPA-INSTALL.md)。

---

*最后核对：2026-11-30，Xcode 16.4 / iOS SDK 18.5 / macos-15-intel，构建通过并产出 ipa（376 KB）。*
