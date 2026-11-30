import SwiftUI

// MARK: - 版本更新记录（三层折叠）
//
// 展示结构对齐仓库发布记录：
//   1.x 系列  →  1.0 系列  →  v1.0.0（日期 · 摘要 ·「当前」）→  条目列表
// 每层单独折叠，同层同时只展开一组。

struct ReleaseHistoryView: View {
    @State private var openMajor: String?
    @State private var openMinor: String?
    @State private var openRelease: String?

    private var groups: [ReleaseMajorGroup] { ReleaseHistory.grouped() }

    var body: some View {
        VStack(spacing: 10) {
            ForEach(groups) { group in
                majorCard(group)
            }
        }
    }

    // MARK: 大版本

    private func majorCard(_ group: ReleaseMajorGroup) -> some View {
        let open = openMajor == group.key
        return VStack(spacing: 0) {
            groupHeader(
                title: "\(group.key).x 系列",
                subtitle: "\(group.range) · \(group.releases.count) 个版本 · \(group.releases.first?.summary ?? "")",
                isOpen: open,
                isCurrent: group.isCurrent,
                compact: false
            ) {
                withAnimation(.easeInOut(duration: 0.26)) {
                    openMajor = open ? nil : group.key
                    if !open { openMinor = nil; openRelease = nil }
                }
            }

            if open {
                VStack(spacing: 8) {
                    Divider().opacity(0.5)
                    ForEach(group.minors) { minor in
                        minorCard(minor)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.bottom, 12)
            }
        }
        .glassPanel()
    }

    // MARK: 次版本

    private func minorCard(_ group: ReleaseMinorGroup) -> some View {
        let open = openMinor == group.key
        return VStack(spacing: 0) {
            groupHeader(
                title: "\(group.key) 系列",
                subtitle: "\(group.range) · \(group.releases.count) 个版本 · \(group.releases.first?.summary ?? "")",
                isOpen: open,
                isCurrent: group.isCurrent,
                compact: true
            ) {
                withAnimation(.easeInOut(duration: 0.26)) {
                    openMinor = open ? nil : group.key
                    openRelease = nil
                }
            }

            if open {
                VStack(spacing: 8) {
                    Divider().opacity(0.4)
                    ForEach(group.releases) { release in
                        releaseCard(release)
                    }
                }
                .padding(.horizontal, 8)
                .padding(.bottom, 10)
            }
        }
        .glassPanel(corner: 16)
    }

    // MARK: 单个版本

    private func releaseCard(_ release: ModRelease) -> some View {
        let open = openRelease == release.version
        let isCurrent = release.version == ReleaseHistory.current.version
        return VStack(spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.26)) {
                    openRelease = open ? nil : release.version
                }
            } label: {
                HStack(alignment: .top, spacing: 8) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            Text("v\(release.version)")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .monospacedDigit()
                            Text(release.date)
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                            if isCurrent {
                                Text("当前")
                                    .font(.system(size: 10))
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(Color(uiColor: Theme.load().tint).opacity(0.14)))
                                    .foregroundStyle(Color(uiColor: Theme.load().tint))
                            }
                        }
                        Text(release.summary)
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .rotationEffect(.degrees(open ? 180 : 0))
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 11)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if open {
                VStack(alignment: .leading, spacing: 8) {
                    Divider().opacity(0.4)
                    ForEach(Array(release.changes.enumerated()), id: \.offset) { pair in
                        let change = pair.element
                        HStack(alignment: .top, spacing: 8) {
                            Text("•")
                                .font(.system(size: 13))
                                .foregroundStyle(Color(uiColor: Theme.load().tint))
                            Text(change)
                                .font(.system(size: 13))
                                .lineSpacing(3)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 14)
            }
        }
        .glassPanel(corner: 14)
    }

    // MARK: 分组头

    private func groupHeader(title: String,
                             subtitle: String,
                             isOpen: Bool,
                             isCurrent: Bool,
                             compact: Bool,
                             action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: 8) {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 8) {
                        Text(title)
                            .font(.system(size: compact ? 14 : 16, weight: .bold, design: .rounded))
                            .monospacedDigit()
                        if isCurrent {
                            Text("当前")
                                .font(.system(size: 10))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(Color(uiColor: Theme.load().tint).opacity(0.14)))
                                .foregroundStyle(Color(uiColor: Theme.load().tint))
                        }
                    }
                    Text(subtitle)
                        .font(.system(size: 12))
                        .lineSpacing(2)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                        .lineLimit(2)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.down")
                    .font(.system(size: compact ? 12 : 13, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .rotationEffect(.degrees(isOpen ? 180 : 0))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, compact ? 11 : 13)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 玻璃面板修饰

extension View {
    func glassPanel(corner: CGFloat = 20) -> some View {
        self
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: corner, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: corner, style: .continuous)
                    .stroke(.white.opacity(0.22), lineWidth: 0.8)
            )
    }
}

// MARK: - 检测更新

struct UpdateCheckView: View {
    @ObservedObject private var service = UpdateService.shared
    @State private var autoCheck = UpdateService.shared.autoCheck

    private var installedText: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
            ?? ReleaseHistory.current.version
    }

    private var buildText: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {

                // 当前版本
                VStack(alignment: .leading, spacing: 10) {
                    Text("版本信息")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.secondary)
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("LiquidKeys v\(installedText)")
                                .font(.system(size: 17, weight: .semibold, design: .rounded))
                                .monospacedDigit()
                            Text("构建 \(buildText) · iOS \(UIDevice.current.systemVersion)")
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        statusBadge
                    }
                }
                .padding(16)
                .glassPanel()

                // 检查按钮
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 10) {
                        Button {
                            Task { await service.check() }
                        } label: {
                            HStack(spacing: 8) {
                                if case .checking = service.status {
                                    ProgressView().controlSize(.small)
                                }
                                Text(buttonTitle)
                                    .font(.system(size: 15, weight: .medium))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(
                                RoundedRectangle(cornerRadius: 13, style: .continuous)
                                    .fill(Color(uiColor: Theme.load().tint).opacity(0.16))
                            )
                        }
                        .buttonStyle(.plain)
                        .disabled(isChecking)
                    }

                    Toggle("自动检查更新", isOn: $autoCheck)
                        .font(.system(size: 14))
                        .onChange(of: autoCheck) { v in service.autoCheck = v }

                    Text("每次打开应用时检查新版本；下载与安装始终由你确认。iOS 安装包需自行签名，应用内不会静默安装。")
                        .font(.system(size: 12))
                        .lineSpacing(2)
                        .foregroundStyle(.secondary)

                    if let last = service.lastChecked {
                        Text("上次检查：\(last.formatted(date: .abbreviated, time: .shortened))")
                            .font(.system(size: 11))
                            .foregroundStyle(.tertiary)
                    }
                }
                .padding(16)
                .glassPanel()

                // 结果
                switch service.status {
                case .available:
                    newVersionCard
                case .failed(let reason):
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                        Text(reason).font(.system(size: 13))
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassPanel(corner: 14)
                case .upToDate:
                    Text("已是最新版本")
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                        .padding(.leading, 4)
                default:
                    EmptyView()
                }

                // 发布记录
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("版本更新记录")
                            .font(.system(size: 15, weight: .bold))
                        Spacer()
                        Text("RELEASE / \(installedText)")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                    Text("从 v1.0.0 起，每次更新、修改与修复都记录在对应版本里。点版本展开。")
                        .font(.system(size: 12))
                        .lineSpacing(2)
                        .foregroundStyle(.secondary)
                    ReleaseHistoryView()
                }
                .padding(16)
                .glassPanel()

                Text("更新说明与安装包来自项目仓库 Releases。第三方镜像、网盘或群聊中流传的安装包可能被篡改，请勿使用。")
                    .font(.system(size: 11))
                    .lineSpacing(2)
                    .foregroundStyle(.tertiary)

                DisclaimerEntryCard()
            }
            .padding(20)
        }
        .background(GradientBackground())
        .navigationTitle("检测更新")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            if service.autoCheck, case .idle = service.status {
                await service.check()
            }
        }
    }

    private var isChecking: Bool {
        if case .checking = service.status { return true }
        return false
    }

    private var buttonTitle: String {
        switch service.status {
        case .checking: return "正在检查版本"
        case .failed: return "重新检查"
        default: return "检查更新"
        }
    }

    @ViewBuilder
    private var statusBadge: some View {
        switch service.status {
        case .checking:
            Text("检查中").font(.system(size: 11)).foregroundStyle(.secondary)
        case .upToDate:
            label("已是最新", color: .green)
        case .available(let v):
            label("可更新 \(v)", color: .orange)
        case .failed:
            label("检查失败", color: .red)
        case .idle:
            label("未检查", color: .secondary)
        }
    }

    private func label(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .medium))
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(Capsule().fill(color.opacity(0.14)))
            .foregroundStyle(color)
    }

    @ViewBuilder
    private var newVersionCard: some View {
        if let release = service.latest {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("发现新版本 \(release.version.description)")
                        .font(.system(size: 15, weight: .bold))
                    Spacer()
                    Text(release.tag)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.secondary)
                }

                if release.notes.isEmpty {
                    Text("此版本未提供更新说明。")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                } else {
                    Text(release.notes)
                        .font(.system(size: 12))
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let asset = release.preferredAsset {
                    Text("安装包：\(asset.name)（\(ByteCountFormatter.string(fromByteCount: Int64(asset.size), countStyle: .file))）")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 10) {
                    Button {
                        service.openReleasePage()
                    } label: {
                        Text("查看版本与下载入口")
                            .font(.system(size: 14, weight: .medium))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Color(uiColor: Theme.load().tint).opacity(0.18))
                            )
                    }
                    .buttonStyle(.plain)
                }

                Text("iOS 安装包未签名，需在 Mac 上用 Xcode 或自签工具安装；详细步骤见仓库 README。")
                    .font(.system(size: 11))
                    .lineSpacing(2)
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .glassPanel()
        }
    }
}

// MARK: - 更新内容弹窗

struct ReleaseNotesSheet: View {
    let release: ModRelease
    let isAutomatic: Bool
    var onClose: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("v\(release.version)")
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .monospacedDigit()
                        Text(release.date)
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                        Text(release.summary)
                            .font(.system(size: 14, weight: .medium))
                            .padding(.top, 4)
                    }

                    Divider()

                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(Array(release.changes.enumerated()), id: \.offset) { pair in
                        let change = pair.element
                            HStack(alignment: .top, spacing: 9) {
                                Text("•")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(Color(uiColor: Theme.load().tint))
                                Text(change)
                                    .font(.system(size: 13.5))
                                    .lineSpacing(3.5)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }

                    Divider()

                    VStack(alignment: .leading, spacing: 6) {
                        Text("历史版本")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.secondary)
                        Text("本页只展示当前版本的更新内容，全部历史版本请在「检测更新 → 版本更新记录」中按版本展开查看。")
                            .font(.system(size: 11.5))
                            .lineSpacing(2)
                            .foregroundStyle(.secondary)
                    }

                    if isAutomatic {
                        Text("此说明在版本变化后自动展示一次，关闭后不再重复提示。")
                            .font(.system(size: 11))
                            .foregroundStyle(.tertiary)
                    }
                }
                .padding(20)
            }
            .background(GradientBackground())
            .navigationTitle("更新内容")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(isAutomatic ? "知道了" : "关闭") { onClose() }
                        .fontWeight(.medium)
                }
            }
        }
    }
}

// MARK: - 免责声明

enum DisclaimerText {
    static let updated = "2026-11-30"

    static let sections: [(String, [String])] = [
        ("项目性质", [
            "LiquidKeys（下称「本项目」）是由个人开发者（GitHub 账号 LoveI-Livo）独立开发的开源输入法技术演示与个人自用项目，以 MIT 许可证开放源代码，不是商业产品。",
            "本项目未在任何应用商店上架，未取得商业软件发行资质，不提供商业服务、付费支持或服务等级承诺。",
            "推荐使用方式：自行审阅源代码、自行编译、自行签名，并仅安装于自己拥有或已获明确授权的设备。"
        ]),
        ("与第三方产品的关系", [
            "本项目与腾讯公司、微信（WeChat）、微信输入法无任何关联、合作、授权、赞助或背书关系。",
            "「微信」「微信输入法」等名称与标识为腾讯公司或其关联方的商标。本项目仅在文档中作功能性描述与参照说明，不构成商标使用，也不表示获得其认可。",
            "本项目未复制、未反编译、未提取任何第三方输入法的程序代码、词库数据、美术素材、图标或字体；界面素材均为自行绘制或使用开源资源。"
        ]),
        ("平台与系统限制", [
            "iOS 应用必须经 Apple 代码签名才能安装。本项目不提供可直接安装的签名安装包；未签名构建仅可用于技术验证，或配合使用者自有开发者证书自签名。",
            "在 iOS 上安装自编译应用需自备 Apple ID 与 macOS 设备，或使用第三方侧载工具；由此产生的账号、设备与数据风险由使用者承担。",
            "「无跳转语音输入」依赖在键盘扩展内通过隐藏 WebKit 视图触发音频采集的特定系统行为，未获 Apple 官方明确支持，可能被未来系统版本变更阻断，作者不承诺其持续可用。",
            "本项目不提供任何绕过系统安全机制、规避应用商店审核或付费机制的功能，使用者不得将本项目用于上述目的。"
        ]),
        ("隐私与数据", [
            "本项目不设服务器、不做账号体系、不上传用户输入内容；代码中不存在向作者或第三方回传按键记录、剪贴板、语音数据的逻辑。",
            "学习记录、使用偏好与反馈内容仅存储于设备本地（iOS 使用 App Group 共享容器），不会离开设备，除非使用者主动导出。",
            "语音识别使用系统 Speech 框架，语音数据的处理方式取决于操作系统与设备厂商的实现及使用者授予的权限，不受本项目控制。",
            "卸载应用或在系统中清除数据将永久删除本地全部记录，且不可恢复。"
        ]),
        ("安全提示", [
            "输入法在技术上处于能够读取全部键入内容的位置。请仅在你信任其代码的前提下启用本项目。",
            "强烈建议在网银、支付、密码管理等敏感场景使用系统自带输入法，或关闭第三方键盘的「完全访问权限」。",
            "请仅从官方仓库 https://github.com/LoveI-Livo/LiquidKeys 或其 Release 页面获取源码与安装包。第三方站点、网盘、群聊中流传的安装包可能被篡改，作者不作任何安全性保证。",
            "Android 安装包使用项目自签名密钥签名，未经应用商店审核与安全扫描，安装前建议核对 Release 页面公布的校验值。"
        ]),
        ("按现状提供与担保排除", [
            "本项目按「AS IS」（按现状）与「AS AVAILABLE」（按可用状态）提供，不附带任何明示或默示担保，包括适销性、特定用途适用性、不侵权、无病毒、无错误与持续可用性担保。",
            "作者不保证本项目功能完整、无缺陷、无崩溃，不保证与任何特定设备或系统版本兼容，也不保证持续更新维护。",
            "本项目可能随时被修改、暂停或终止，作者无义务提前通知。"
        ]),
        ("责任限制", [
            "在适用法律允许的最大范围内，作者不对因使用或无法使用本项目产生的任何直接、间接、偶然、特殊、惩罚性或后果性损害承担责任，包括数据丢失、设备故障、输入内容泄露、通信延误、账号封禁等。",
            "若部分司法辖区不允许排除上述责任，作者的责任限于使用者为本项目实际支付的金额（本项目免费开源，该金额为 0 元）。",
            "使用者同意就因自身使用本项目导致作者遭受的索赔、诉讼、损失与费用（含合理律师费）对作者进行赔偿并使其免受损害。"
        ]),
        ("合法使用义务", [
            "使用者不得将本项目用于违反法律法规、侵犯他人合法权益、制作传播违法信息、窃取他人账号密码或验证码、规避平台安全与审核机制、在他人设备上未经授权安装或监控等用途。",
            "使用者应自行遵守所在地关于输入法软件、个人信息保护、网络安全与密码管理的相关规定。因违规使用产生的一切法律后果由使用者自行承担。"
        ]),
        ("开源许可与第三方组件", [
            "本项目源代码以 MIT 许可证发布，允许自由使用、修改、分发，但要求保留版权声明与许可声明，且不提供任何担保。",
            "「键盘内无跳转音频采集」路径参考并借鉴了开源项目 stephancill/ios-keyboard-dictation 的公开实现（MIT 许可证），详见仓库 ACKNOWLEDGEMENTS.md；该原作者与本项目无隶属关系，不对本项目承担责任。",
            "二次分发（含修改后分发、打包进其他产品、企业内部大规模部署）必须保留 LICENSE、ACKNOWLEDGEMENTS.md 与本免责声明，明确标注修改内容，不得暗示原作者背书，并自行承担全部合规与法律责任。"
        ]),
        ("声明变更与适用法律", [
            "作者保留随时修改本声明的权利，修改后的声明在仓库公布后即生效；使用者每次使用前应查阅最新版本。",
            "本声明适用中华人民共和国大陆地区法律（不含冲突法规则）；争议应友好协商，协商不成的提交作者住所地有管辖权的人民法院。",
            "本声明与 LICENSE 冲突时，责任限制与担保排除事项以本声明为准，授权范围事项以 LICENSE 为准。"
        ])
    ]
}

struct DisclaimerView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("免责声明")
                        .font(.system(size: 24, weight: .bold))
                    Text("最后更新：\(DisclaimerText.updated)　适用版本：v\(ReleaseHistory.current.version)")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                    Text("请在下载、安装或使用本项目前完整阅读。一旦使用，即视为你已阅读、理解并同意以下全部内容。如不同意，请立即停止使用并删除本项目及其全部副本。")
                        .font(.system(size: 12.5))
                        .lineSpacing(3)
                        .padding(.top, 4)
                }
                .padding(16)
                .glassPanel()

                ForEach(Array(DisclaimerText.sections.enumerated()), id: \.offset) { pair in
                    let index = pair.offset
                    let section = pair.element
                    VStack(alignment: .leading, spacing: 9) {
                        Text("\(index + 1). \(section.0)")
                            .font(.system(size: 14, weight: .bold))
                        ForEach(Array(section.1.enumerated()), id: \.offset) { linePair in
                                let line = linePair.element
                            HStack(alignment: .top, spacing: 8) {
                                Text("•")
                                    .font(.system(size: 12))
                                    .foregroundStyle(Color(uiColor: Theme.load().tint))
                                Text(line)
                                    .font(.system(size: 12.5))
                                    .lineSpacing(3)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassPanel(corner: 16)
                }

                Text("完整版免责声明（含全部条款与法律用语）见仓库根目录 DISCLAIMER.md。本页为应用内摘要，二者不一致时以仓库版本为准。")
                    .font(.system(size: 11))
                    .lineSpacing(2)
                    .foregroundStyle(.tertiary)
                    .padding(.horizontal, 4)
            }
            .padding(20)
        }
        .background(GradientBackground())
        .navigationTitle("免责声明")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - 版本更新记录独立页

struct ReleaseHistoryPage: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .firstTextBaseline) {
                    Text("版本更新记录")
                        .font(.system(size: 18, weight: .bold))
                    Spacer()
                    Text("RELEASE / \(ReleaseHistory.current.version)")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
                Text("从 v1.0.0 起，每次更新、修改与修复都记录在对应版本里。按大版本 → 次版本 → 补丁版本逐层展开。")
                    .font(.system(size: 12))
                    .lineSpacing(2)
                    .foregroundStyle(.secondary)

                ReleaseHistoryView()
                    .padding(.top, 4)

                Text("当前安装版本：v\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? ReleaseHistory.current.version)")
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
                    .padding(.top, 6)
            }
            .padding(20)
        }
        .background(GradientBackground())
        .navigationTitle("版本更新记录")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct DisclaimerEntryCard: View {
    var body: some View {
        NavigationLink {
            DisclaimerView()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "doc.text.magnifyingglass")
                    .font(.system(size: 18))
                    .foregroundStyle(Color(uiColor: Theme.load().tint))
                VStack(alignment: .leading, spacing: 3) {
                    Text("免责声明")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.primary)
                    Text("项目性质、商标关系、平台限制、隐私与责任限制")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(14)
            .glassPanel(corner: 16)
        }
        .buttonStyle(.plain)
    }
}
