# iOS 构建排障 · 为什么 CI 出不了 ipa

> 记录时间：2026-11-30　适用版本：v1.0.0

---

## 现象

仓库配置了 `.github/workflows/ios.yml`（`runs-on: macos-15`），但每次运行都是：

| 字段 | 值 |
|------|-----|
| status | `completed` |
| conclusion | `cancelled` / `failure` |
| 耗时 | **约 1 秒**（甚至没到 3 秒） |
| job 的 `runner_name` | **空** |
| job 的 `steps` | **空数组**（一步都没执行） |

同时 `ubuntu-latest` 上的 Android 构建**每次都成功**。

## 结论

**这不是代码问题，也不是项目配置问题。**

`cancelled` + 耗时 1 秒 + runner 名为空 + steps 为空，四个特征同时出现，含义很明确：

> GitHub 根本没有为这个 job 分配 macOS 机器，在排队阶段就直接取消了。

如果是编译错误，会有 `failure` + 具体的 step 失败 + 输出日志；如果是 YAML 写错，会直接报 workflow 语法错误。这里什么都没有，说明任务从未落到机器上。

## 已知原因

按可能性排序：

### 1. 账号未绑定付款方式（最常见）

GitHub 的 macOS / Windows runner 属于**计费型 runner**。哪怕仓库是公开的、额度内免费，GitHub 仍要求账号存在**有效的付款方式**（信用卡或 PayPal）才允许调度。

- 未绑卡的新账号 ⇒ macOS job 被静默取消
- Android（ubuntu）不受影响 ⇒ 这解释了「Android 一直成功、iOS 一直失败」

**处理**：GitHub → Settings → Billing and plans → Payment information → 添加付款方式。绑定后重新运行 `Actions → Build iOS → Run workflow`。

> 绑定付款方式不等于扣费。公开仓库的 macOS 用量在免费额度内不产生费用（免费账号约 200 分钟/月 macOS 等效时长，macOS 按 10 倍计）。

### 2. 免费额度已用尽

免费账号每月有 Actions 分钟额度，macOS 按 **10 倍**扣减。若额度耗尽，macOS job 同样会被取消。

**处理**：Settings → Billing 查看剩余额度，或等下月重置。

### 3. 账号风控 / 新账号限制

新注册账号可能被临时限制使用高成本 runner，通常需要绑定付款方式或等待一段时间。

### 4. 并发限制

免费账号 macOS 并发通常为 5。同时触发多个 iOS job 会排队，极端情况下超时取消。本仓库已建议一次只跑一个。

## 替代方案（不依赖 GitHub macOS runner）

### 方案 A：Codemagic（推荐，有免费额度）

仓库根目录已提供 `codemagic.yaml`，可直接使用：

1. 打开 https://codemagic.io ，用 GitHub 账号登录（免费注册，含每月 500 分钟 macOS 额度）
2. Add application → 选择 `LoveI-Livo/LiquidKeys`
3. Codemagic 会自动识别 `codemagic.yaml`，点 **Start new build**
4. 构建完成后在 Artifacts 下载 `LiquidKeys-unsigned.ipa`

> 产物是**未签名** ipa，仍需签名才能装到 iPhone，见 [IPA-INSTALL.md](IPA-INSTALL.md)。

### 方案 B：本地 Mac

```bash
git clone https://github.com/LoveI-Livo/LiquidKeys.git
cd LiquidKeys/ios
brew install xcodegen && xcodegen generate
open LiquidKeys.xcodeproj   # 设置 Team 与 Bundle ID 后直接运行到真机
```

这是唯一能**直接装到手机**的路径。

### 方案 C：GitHub Actions 绑定付款方式后重试

见上文「已知原因 1」。

## 必须说清的一点

**即使 CI 成功产出了未签名 ipa，它也不能直接装到 iPhone。**

未签名 ipa 只是一堆编译产物打包，iOS 会拒绝安装。它唯一的价值是：

- 证明代码能编译通过；
- 给 Sideloadly / AltStore 这类工具做**二次签名**的输入。

要真正装上手机，绕不开 Apple 的签名机制。详见 [IPA-INSTALL.md](IPA-INSTALL.md)。

## 附：如何判断是「没分到机器」还是「代码错」

| 特征 | 没分到机器 | 代码编译错 |
|------|-----------|-----------|
| 耗时 | 1–3 秒 | 几分钟 |
| `runner_name` | 空 | 有值（如 `GitHub Actions 12`） |
| `steps` | 空或只有 checkout | 多个 step，最后一个失败 |
| 日志 | 下载为空或 22 字节 | 有完整 xcodebuild 输出 |
| conclusion | `cancelled` | `failure` |

本项目的 iOS 构建属于**左列**。
