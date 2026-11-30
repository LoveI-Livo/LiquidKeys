# iOS 安装指南 · 如何把 LiquidKeys 装到 iPhone

> 适用版本：LiquidKeys v1.0.0　目标系统：iOS 17 及以上
> 最后更新：2026-11-30

---

## 先看这一段（必读）

**iOS 和 Android 不一样：没有 Apple 签名的安装包，任何 iPhone 都装不上。**

这不是本项目偷懒，是 Apple 的系统机制：

- 每个 iOS 应用必须用 Apple 颁发的证书签名，系统才允许安装；
- 签名证书只能由 Apple 开发者账号申请，且要和具体设备绑定（UDID）；
- 本项目是个人开源项目，**没有、也不可能有**能给你设备签名的证书。

所以本项目**不提供"下载就能装"的 iOS 安装包**。你能拿到的是：

| 产物 | 说明 | 能不能直接装 |
|------|------|--------------|
| [`LiquidKeys-v1.0.0-ios-unsigned.ipa`](https://github.com/LoveI-Livo/LiquidKeys/releases/download/v1.0.0/LiquidKeys-v1.0.0-ios-unsigned.ipa) | GitHub Actions 在 macos-15-intel 上**真实编译产出**，376 KB，arm64，含键盘扩展 | ❌ 需自己签名后才能装 |
| 完整 iOS 源码 | `ios/` 目录，Swift + XcodeGen 工程 | ❌ 需自己编译签名 |
| 源码压缩包 | Release 里的 `*-ios-source.zip` | ❌ 同上 |

> 也就是说：**你不用自己编译**，直接下上面那个 ipa，用自己的 Apple ID 签一次名即可（路线 B，Windows 电脑就能做）。

**要装到你的 iPhone，必须走下面三条路之一。**

---

## 路线 A：Mac + Xcode 自己编译（推荐，免费）

**需要**：一台 Mac（macOS 13+）、iPhone 数据线、免费 Apple ID。
**成本**：0 元。**有效期**：7 天，到期重签。

### 步骤

1. **装 Xcode**
   打开 App Store 搜索 "Xcode" 安装（约 10 GB，慢）。装完打开一次，同意协议、等它自动装组件。

2. **装 XcodeGen**
   打开「终端」，执行：
   ```bash
   brew install xcodegen
   ```
   没有 Homebrew 就先装：
   ```bash
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
   ```

3. **下载源码并生成工程**
   ```bash
   git clone https://github.com/LoveI-Livo/LiquidKeys.git
   cd LiquidKeys/ios
   xcodegen generate
   ```
   会生成 `LiquidKeys.xcodeproj`。

4. **改 Bundle ID（关键）**
   双击打开 `LiquidKeys.xcodeproj`：
   - 左侧选中 `LiquidKeys` 项目 → TARGETS 里分别选 `LiquidKeys` 和 `LiquidKeysKeyboard`
   - 打开 **Signing & Capabilities**
   - Team 选你的 Apple ID（没有就点 Add Account 登录）
   - **Bundle Identifier 必须改成你自己的**，例如：
     - 主 App：`com.yourname.liquidkeys`
     - 键盘扩展：`com.yourname.liquidkeys.keyboard`
   - 两个都要改，且键盘的必须是主 App 的 Bundle ID 加 `.keyboard` 后缀

5. **改 App Group（关键）**
   两个 Target 的 Signing & Capabilities 里都要有 App Groups，且**必须一致**：
   ```
   group.com.yourname.liquidkeys
   ```
   默认写的是 `group.com.liquidkeys.keyboard`，你的免费账号可能没有这个组，改成自己的即可。
   （同时要把 `ios/Resources/*.entitlements` 里的字符串一起改掉。）

6. **连手机、编译安装**
   - iPhone 用数据线连 Mac，手机上点「信任此电脑」
   - Xcode 顶部设备选择器选中你的 iPhone
   - 点 ▶️ 运行
   - 首次会提示「不受信任的开发者」：手机 → 设置 → 通用 → VPN与设备管理 → 选中你的 Apple ID → 信任

7. **启用键盘**
   - 设置 → 通用 → 键盘 → 键盘 → 添加新键盘 → LiquidKeys
   - 点进 LiquidKeys → 打开「允许完全访问」（语音输入和玻璃特效需要）
   - 在任意输入框长按地球键切换

### 7 天到期怎么办

免费 Apple ID 签名有效期 7 天，到期后 App 打不开。重新用 Xcode 点一次 ▶️ 即可续 7 天（数据保留）。

---

## 路线 B：Windows 电脑 + 侧载工具（免费）

**需要**：Windows 10/11、iPhone 数据线、免费 Apple ID、一个**未签名 ipa**。
**成本**：0 元。**有效期**：7 天。

### 用 Sideloadly（最简单）

1. 下载 Sideloadly：https://sideloadly.io
2. 下载 iTunes（微软商店版）和 iCloud（用于驱动）
3. 从本项目 Release 下载 `LiquidKeys-unsigned.ipa`（若已发布）
   - 没有 ipa 时，先用路线 A 在 Mac 上 `Product → Archive → Export` 导出，或让有 Mac 的朋友帮你编一个
4. 打开 Sideloadly，iPhone 连电脑
5. 把 ipa 拖进窗口，Apple ID 填你的邮箱
6. 点 Start，输入 Apple ID 密码（会发给 Apple 验证，不是给工具）
7. 手机上：设置 → 通用 → VPN与设备管理 → 信任开发者
8. 同路线 A 的第 7 步启用键盘

> 注意：Sideloadly 会改写 Bundle ID 以适配免费签名，**App Group 可能失效**，导致键盘与主 App 无法共享数据（语音回传、反馈存储受影响）。这是免费签名的固有限制，路线 A 更可靠。

### 用 AltStore

1. 电脑装 AltServer：https://altstore.io
2. iPhone 装 AltStore（通过 AltServer 安装）
3. AltStore 里用「+」选 ipa 文件，输入 Apple ID
4. 到期前 AltStore 会自动续签（需手机与电脑同一 Wi-Fi）

---

## 路线 C：付费开发者账号（最省心）

**需要**：Apple Developer Program（688 元/年）。
**有效期**：1 年，不用每周重签。

有付费账号后：
- 路线 A 的第 4 步 Team 选你的开发团队，直接运行即可；
- 或用 `xcodebuild` 命令行打包导出 ipa；
- 还能用 TestFlight 分发给别人测试（需过 Beta 审核）。

---

## 关于 iOS 17 的特殊说明

| 事项 | 说明 |
|------|------|
| TrollStore 永久安装 | **不支持**。TrollStore 依赖 CoreTrust 漏洞，仅覆盖 iOS 14.0–16.6.1 及部分 17.0 beta，**iOS 17 正式版无法使用**。别信"iOS 17 免签安装"的教程。 |
| 企业证书 | 市面上卖的"企业签"随时被封，且属于滥用企业开发者计划，账号会被 Apple 封禁。不建议。 |
| 越狱 | iOS 17 越狱工具不成熟，且越狱后银行类 App 会拒运行。不建议。 |
| 描述文件安装 | 只能装配置描述文件，装不了 App。所谓"描述文件装 App"是骗局。 |

---

## 常见问题

**Q：装好了，设置里找不到 LiquidKeys 键盘？**
A：先打开一次 LiquidKeys 主 App（键盘扩展需要主 App 注册），再去 设置 → 通用 → 键盘 → 键盘 → 添加新键盘。

**Q：键盘显示但一片空白 / 崩溃？**
A：检查是否开启了「允许完全访问」。玻璃材质与语音都需要它。仍未解决就看 Xcode 控制台日志（路线 A 可在 Xcode → Window → Devices 查看）。

**Q：语音点了没反应？**
A：主 App 里先完成「一键授权」（麦克风 + 语音识别），再回键盘试。首次使用系统会弹权限框，必须允许。

**Q：提示"不受信任的开发者"？**
A：设置 → 通用 → VPN与设备管理 → 找到你的 Apple ID → 信任。

**Q：7 天后打不开了？**
A：免费签名到期，重新用 Xcode 运行一次或 Sideloadly 重签。App 内数据会保留（同一 Bundle ID 覆盖安装）。

**Q：能上架 App Store 吗？**
A：技术上可以，但第三方输入法审核极严（需说明数据用途、隐私政策、不得收集输入内容），且本项目未准备合规材料。个人自用无需上架。

---

## 一句话总结

> iOS 装包的门槛不在本项目，在 Apple 的签名机制。
> **有 Mac 走路线 A（免费可靠）；只有 Windows 走路线 B（可能丢 App Group）；长期用走路线 C。**

如果这三条都不适合你，那么 iOS 端目前只能看源码、看 CI 构建产物，无法实际安装使用——这一点必须提前说清楚，避免你白折腾。
