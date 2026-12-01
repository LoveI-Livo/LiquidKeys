import SwiftUI
import AVFoundation
import Speech
import UIKit

@main
struct LiquidKeysApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

// MARK: - 设置状态（App 内各页共享，改完立刻落盘）

final class SettingsStore: ObservableObject {
    static let shared = SettingsStore()
    @Published var config: Theme.Config = Theme.load()

    func save() { Theme.save(config) }
    func reload() { config = Theme.load() }
}

// MARK: - 底部导航

enum AppTab: String, CaseIterable, Identifiable {
    case home, appearance, clipboard, about
    var id: String { rawValue }

    var title: String {
        switch self {
        case .home:       return "键盘"
        case .appearance: return "外观"
        case .clipboard:  return "剪贴板"
        case .about:      return "关于"
        }
    }
    var icon: String {
        switch self {
        case .home:       return "keyboard"
        case .appearance: return "paintpalette"
        case .clipboard:  return "doc.on.clipboard"
        case .about:      return "info.circle"
        }
    }
}

// MARK: - 根视图（悬浮底栏）

struct RootView: View {
    @State private var tab: AppTab = .home
    @ObservedObject private var store = SettingsStore.shared
    @ObservedObject private var updates = UpdateService.shared
    @State private var showReleaseNotes = false

    var body: some View {
        ZStack(alignment: .bottom) {
            GradientBackground()

            Group {
                switch tab {
                case .home:       HomeView(tab: $tab)
                case .appearance: AppearanceView()
                case .clipboard:  ClipboardTabView()
                case .about:      AboutView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            FloatingTabBar(selection: $tab)
        }
        .tint(WX.green)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showReleaseNotes) {
            ReleaseNotesSheet(release: ReleaseHistory.current, isAutomatic: true) {
                updates.markReleaseNotesSeen(ReleaseHistory.current.version)
                showReleaseNotes = false
            }
        }
        .task {
            if updates.shouldPresentReleaseNotes { showReleaseNotes = true }
            if updates.autoCheck { await updates.check() }
        }
    }
}

/// 液态玻璃悬浮导航栏
struct FloatingTabBar: View {
    @Binding var selection: AppTab
    @ObservedObject private var store = SettingsStore.shared

    var body: some View {
        HStack(spacing: 2) {
            ForEach(AppTab.allCases) { t in
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) { selection = t }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: t.icon)
                            .font(.system(size: 16, weight: .medium))
                        if selection == t {
                            Text(t.title)
                                .font(.system(size: 13, weight: .semibold))
                        }
                    }
                    .foregroundStyle(selection == t
                                     ? WX.green
                                     : Color(white: 0.55))
                    .padding(.horizontal, selection == t ? 15 : 13)
                    .frame(height: 40)
                    .background {
                        if selection == t {
                            Capsule().fill(WX.green.opacity(0.16))
                        }
                    }
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(Color.white.opacity(0.16), lineWidth: 0.8))
        .shadow(color: Color.black.opacity(0.15), radius: 18, x: 0, y: 6)
        .padding(.horizontal, 22)
        .padding(.bottom, 6)
    }
}

// MARK: - 首页（微信输入法式卡片网格）

struct HomeView: View {
    @Binding var tab: AppTab
    @ObservedObject private var store = SettingsStore.shared
    @State private var copiedConfig = false

    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.2.0"
    }

    private let columns = [GridItem(.flexible(), spacing: 10),
                           GridItem(.flexible(), spacing: 10)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    header

                    syncBanner

                    sectionLabel("功能")
                    LazyVGrid(columns: columns, spacing: 10) {
                        entryCard(icon: "waveform",
                                  title: "AI 录音笔",
                                  detail: "实时将录音转为清晰、可分享的内容",
                                  badge: "NEW") { RecorderPage() }
                        entryCard(icon: "paperplane",
                                  title: "隔空传送",
                                  detail: "跨设备发送文字、图片和文件") { AirDropPage() }
                    }

                    sectionLabel("设置")
                    LazyVGrid(columns: columns, spacing: 10) {
                        entryCard(icon: "textformat.size",
                                  title: "布局和显示",
                                  detail: "表情键、数字角标、候选字、高度调节等") { LayoutSettingsPage() }
                        entryCard(icon: "speaker.wave.2",
                                  title: "按键效果",
                                  detail: "声音、触感、按键气泡") { KeyEffectPage() }
                        entryCard(icon: "slider.horizontal.3",
                                  title: "定制工具栏",
                                  detail: "收起键盘等常用功能固定在工具栏") { ToolbarSettingsPage() }
                        entryCard(icon: "keyboard.badge.ellipsis",
                                  title: "辅助输入",
                                  detail: "智能加空格、模糊拼音、英文首字母大写等") { AssistInputPage() }
                        entryCard(icon: "rectangle.connected.to.line.below",
                                  title: "换机助手",
                                  detail: "扫二维码，一键同步词库与设置") { SyncPage() }
                        entryCard(icon: "doc.on.clipboard",
                                  title: "剪贴板",
                                  detail: "快速使用复制内容") { ClipboardPage() }
                        entryCard(icon: "keyboard",
                                  title: "键盘管理",
                                  detail: "全键盘、九宫格、双拼") { KeyboardManagePage() }
                        entryCard(icon: "mic.badge.plus",
                                  title: "语音转文字",
                                  detail: "设置语音免跳转方式") { VoiceSettingsPage() }
                        entryCard(icon: "pencil.and.outline",
                                  title: "拼写 Plus",
                                  detail: "智能拼写、表情、颜文字等智能推荐") { SpellPlusPage() }
                        entryCard(icon: "airplane",
                                  title: "单机模式",
                                  detail: "无需联网，纯本地使用") { OfflinePage() }
                        entryCard(icon: "cpu",
                                  title: "AI 服务",
                                  detail: "配置翻译与问 AI 的接口") { AISettingsPage() }
                        entryCard(icon: "info.circle",
                                  title: "关于",
                                  detail: "版本记录、检测更新、免责声明") { AboutPage() }
                    }

                    footer
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 96)
            }
            .navigationBarHidden(true)
        }
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: "keyboard.fill")
                .font(.system(size: 19, weight: .medium))
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(
                    LinearGradient(colors: [WX.green, WX.greenDeep],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 11, style: .continuous)
                )
            Text("LiquidKeys")
                .font(.system(size: 19, weight: .bold))
            Spacer()
        }
        .padding(.vertical, 6)
    }

    /// App 与键盘的设置同步状态。App Group 可用时是实时的；
    /// 被签名工具剥掉时退化成「复制配置 → 键盘设置里导入」。
    private var syncBanner: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(Theme.sharedAvailable ? WX.green : Color.orange)
                .frame(width: 7, height: 7)

            VStack(alignment: .leading, spacing: 2) {
                Text(Theme.sharedAvailable ? "键盘配置实时同步" : "键盘未共享配置")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(.white)
                Text(Theme.sharedAvailable
                     ? "在这里改完，切到其他 App 唤起键盘就是新设置"
                     : "当前签名未开启 App Group，复制后到键盘「定制工具栏 › 同步」导入")
                    .font(.system(size: 10.5))
                    .foregroundStyle(WX.sub)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 6)

            Button {
                guard let s = Theme.exportPackage() else { return }
                UIPasteboard.general.string = s
                copiedConfig = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { copiedConfig = false }
            } label: {
                Text(copiedConfig ? "已复制" : "复制配置")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 11)
                    .frame(height: 27)
                    .background(copiedConfig ? WX.greenDeep : WX.green, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 11)
        .background(WX.card, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
    }

    private func sectionLabel(_ s: String) -> some View {
        Text(s)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(WX.sub)
            .padding(.top, 10)
            .padding(.bottom, 2)
    }

    private func entryCard<D: View>(icon: String, title: String, detail: String,
                                    badge: String? = nil,
                                    @ViewBuilder destination: @escaping () -> D) -> some View {
        NavigationLink {
            destination()
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: icon)
                        .font(.system(size: 18, weight: .regular))
                        .foregroundStyle(.primary)
                    Spacer()
                    if let badge {
                        Text(badge)
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Color.red, in: Capsule())
                    }
                }
                Spacer(minLength: 6)
                HStack(spacing: 3) {
                    Text(title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.primary)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                Text(detail)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: 106)
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .background(WX.card,
                        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var footer: some View {
        VStack(spacing: 5) {
            Text("LiquidKeys v\(version) · MIT License")
                .font(.system(size: 10.5))
                .foregroundStyle(.tertiary)
            Text("与腾讯公司及微信输入法无任何关联")
                .font(.system(size: 10.5))
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 16)
    }
}

/// 剪贴板（首页入口，带返回）
struct ClipboardPage: View {
    var body: some View { ClipboardContent() }
}

/// 关于（首页入口）
struct AboutPage: View {
    var body: some View { AboutContent() }
}

// MARK: - 外观

struct AppearanceView: View {
    @ObservedObject private var store = SettingsStore.shared

    private let presets: [UIColor] = [.systemGreen, .systemBlue, .systemPurple,
                                      .systemPink, .systemOrange, .systemTeal]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    HStack {
                        Text("外观").font(.system(size: 30, weight: .bold))
                        Spacer()
                    }
                    .padding(.top, 8)

                    preview

                    VStack(spacing: 0) {
                        row("背景风格") {
                            Picker("", selection: $store.config.backgroundStyle) {
                                ForEach(Theme.BackgroundStyle.allCases, id: \.self) { s in
                                    Text(s.title).tag(s)
                                }
                            }
                            .pickerStyle(.segmented)
                            .onChange(of: store.config.backgroundStyle) { _ in store.save() }
                        }
                        dividerLine
                        colorRow
                        dividerLine
                        sliderRow("玻璃模糊", value: $store.config.blurIntensity, range: 0...1, percent: true)
                        dividerLine
                        sliderRow("按键圆角", value: $store.config.cornerRadius, range: 4...24)
                        dividerLine
                        sliderRow("按键高度", value: $store.config.keyHeight, range: 38...58)
                        dividerLine
                        sliderRow("候选字大小", value: $store.config.candidateFontSize, range: 14...26)
                        dividerLine
                        HStack {
                            Text("简洁键帽").font(.system(size: 14))
                            Spacer()
                            Toggle("", isOn: $store.config.flatKeys)
                                .labelsHidden()
                                .tint(Color(uiColor: store.config.tint))
                                .onChange(of: store.config.flatKeys) { _ in store.save() }
                        }
                        .padding(.horizontal, 16)
                        .frame(height: 46)
                    }
                    .glassPanel(corner: 20)

                    Button {
                        store.config = Theme.Config()
                        store.save()
                    } label: {
                        Text("恢复默认设置")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                            .glassPanel(corner: 16)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 96)
            }
            .navigationBarHidden(true)
        }
    }

    private var preview: some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                previewChip(width: 34)
                previewPill()
                previewChip(width: 34)
                previewChip(width: 34)
            }
            .padding(.horizontal, 8)
            ForEach(0..<3) { r in
                HStack(spacing: 5) {
                    ForEach(0..<(r == 2 ? 7 : 9)) { _ in
                        RoundedRectangle(cornerRadius: store.config.cornerRadius * 0.7, style: .continuous)
                            .fill(Color.primary.opacity(store.config.flatKeys ? 0.16 : 0.08))
                            .frame(height: 30)
                    }
                }
            }
        }
        .padding(12)
        .background(
            LinearGradient(colors: [Color.black.opacity(0.82), Color.black.opacity(0.9)],
                           startPoint: .top, endPoint: .bottom),
            in: RoundedRectangle(cornerRadius: 18, style: .continuous)
        )
    }

    private func previewChip(width: CGFloat) -> some View {
        Circle()
            .fill(Color(uiColor: store.config.tint).opacity(0.35))
            .frame(width: width, height: width)
    }

    private func previewPill() -> some View {
        Capsule()
            .fill(Color.white.opacity(0.14))
            .frame(height: 34)
            .overlay(
                HStack(spacing: 5) {
                    Image(systemName: "mic.fill").font(.system(size: 11))
                    Text("语音输入").font(.system(size: 11, weight: .medium))
                }
                .foregroundStyle(.white.opacity(0.85))
            )
    }

    private var colorRow: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("强调色").font(.system(size: 14))
                Spacer()
                ColorPicker("", selection: Binding(
                    get: { Color(store.config.tint) },
                    set: { store.config.tint = UIColor($0); store.save() }
                ))
                .labelsHidden()
            }
            HStack(spacing: 12) {
                ForEach(presets, id: \.self) { c in
                    Button {
                        store.config.tint = c
                        store.save()
                    } label: {
                        Circle()
                            .fill(Color(c))
                            .frame(width: 26, height: 26)
                            .overlay(
                                Circle().stroke(Color.white, lineWidth: store.config.tint == c ? 2 : 0)
                            )
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var dividerLine: some View {
        Divider().padding(.leading, 16).opacity(0.5)
    }

    private func row<C: View>(_ title: String, @ViewBuilder content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.system(size: 14))
            content()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private func sliderRow(_ title: String, value: Binding<CGFloat>, range: ClosedRange<CGFloat>, percent: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.system(size: 14))
                Spacer()
                Text(percent ? "\(Int(value.wrappedValue * 100))%" : "\(Int(value.wrappedValue))")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            Slider(value: value, in: range)
                .tint(Color(uiColor: store.config.tint))
                .onChange(of: value.wrappedValue) { _ in store.save() }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

// MARK: - 剪贴板

struct ClipboardTabView: View {
    var body: some View {
        NavigationStack { ClipboardContent().navigationBarHidden(true) }
    }
}

struct ClipboardContent: View {
    @ObservedObject private var store = SettingsStore.shared
    @State private var items: [String] = ClipboardStore.shared.items

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                HStack {
                    Text("剪贴板").font(.system(size: 30, weight: .bold))
                    Spacer()
                    if !items.isEmpty {
                        Button("清空") {
                            ClipboardStore.shared.clear()
                            items = []
                        }
                        .font(.system(size: 13))
                        .foregroundStyle(.red)
                    }
                }
                .padding(.top, 8)

                if items.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "doc.on.clipboard")
                            .font(.system(size: 34))
                            .foregroundStyle(.secondary)
                        Text("剪贴板是空的").font(.system(size: 15, weight: .medium))
                        Text("复制过的文字会出现在这里，最多保留 30 条，全部保存在本机")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 50)
                    .glassPanel(corner: 20)
                } else {
                    VStack(spacing: 0) {
                        ForEach(items, id: \.self) { item in
                            VStack(spacing: 0) {
                                HStack(alignment: .top, spacing: 10) {
                                    Text(item)
                                        .font(.system(size: 13.5))
                                        .lineLimit(3)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    Button {
                                        UIPasteboard.general.string = item
                                    } label: {
                                        Image(systemName: "doc.on.doc")
                                            .font(.system(size: 13))
                                            .foregroundStyle(Color(uiColor: store.config.tint))
                                    }
                                    .buttonStyle(.plain)
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 13)
                                if item != items.last {
                                    Divider().padding(.leading, 16).opacity(0.5)
                                }
                            }
                        }
                    }
                    .glassPanel(corner: 20)
                }

                Text("剪贴板只在开启「允许完全访问」后才会自动记录")
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 96)
        }
        .navigationTitle("剪贴板")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { items = ClipboardStore.shared.items }
    }
}

// MARK: - 关于

struct AboutView: View {
    var body: some View {
        NavigationStack { AboutContent().navigationBarHidden(true) }
    }
}

struct AboutContent: View {
    @ObservedObject private var store = SettingsStore.shared
    @ObservedObject private var updates = UpdateService.shared

    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.2.0"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                VStack(spacing: 12) {
                    Image(systemName: "keyboard.fill")
                        .font(.system(size: 30, weight: .medium))
                        .foregroundStyle(.white)
                        .frame(width: 72, height: 72)
                        .background(
                            LinearGradient(colors: [Color(uiColor: store.config.tint),
                                                    Color(uiColor: store.config.tint).opacity(0.6)],
                                           startPoint: .topLeading, endPoint: .bottomTrailing),
                            in: RoundedRectangle(cornerRadius: 20, style: .continuous)
                        )
                    Text("LiquidKeys").font(.system(size: 24, weight: .bold))
                    Text("版本 \(version)").font(.system(size: 12)).foregroundStyle(.secondary)
                    Text("一个以液态玻璃为设计语言的 iOS 输入法，支持键盘内无跳转语音输入。")
                        .font(.system(size: 12.5))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 20)
                }
                .padding(.top, 24)
                .padding(.bottom, 6)

                VStack(spacing: 0) {
                    NavigationLink { UpdateCheckView() } label: {
                        aboutRow("arrow.triangle.2.circlepath", "检测更新", updateText)
                    }
                    .buttonStyle(.plain)
                    Divider().padding(.leading, 16).opacity(0.5)
                    NavigationLink { ReleaseHistoryPage() } label: {
                        aboutRow("clock.arrow.circlepath", "版本更新记录",
                                 "\(ReleaseHistory.all.count) 个版本 · 最新 v\(ReleaseHistory.current.version)")
                    }
                    .buttonStyle(.plain)
                    Divider().padding(.leading, 16).opacity(0.5)
                    NavigationLink { DisclaimerView() } label: {
                        aboutRow("checkmark.shield", "免责声明", "使用前请阅读")
                    }
                    .buttonStyle(.plain)
                }
                .padding(.vertical, 4)
                .glassPanel(corner: 20)

                VStack(spacing: 0) {
                    infoRow("版权", "© 2026 Love-Li")
                    Divider().padding(.leading, 16).opacity(0.5)
                    infoRow("许可证", "MIT License")
                    Divider().padding(.leading, 16).opacity(0.5)
                    infoRow("技术致谢", "WKWebView 无跳转录音方案参考 stephancill/ios-keyboard-dictation")
                    Divider().padding(.leading, 16).opacity(0.5)
                    infoRow("项目仓库", "github.com/LoveI-Livo/LiquidKeys")
                }
                .padding(.vertical, 4)
                .glassPanel(corner: 20)

                Text("本项目为个人开源技术项目，与腾讯公司及微信输入法无任何关联。")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.tertiary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)
            }
            .padding(.horizontal, 18)
            .padding(.bottom, 96)
        }
        .navigationTitle("关于")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var updateText: String {
        switch updates.status {
        case .checking: return "正在检查版本…"
        case .upToDate: return "已是最新版本"
        case .available(let v): return "发现新版本 \(v)"
        case .failed: return "检查失败，可手动重试"
        case .idle: return "当前版本 v\(version)"
        }
    }

    private func aboutRow(_ icon: String, _ title: String, _ detail: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15))
                .foregroundStyle(Color(uiColor: store.config.tint))
                .frame(width: 22)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 14, weight: .medium)).foregroundStyle(.primary)
                Text(detail).font(.system(size: 11)).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 16)
        .frame(height: 52)
        .contentShape(Rectangle())
    }

    private func infoRow(_ k: String, _ v: String) -> some View {
        HStack(alignment: .top) {
            Text(k).font(.system(size: 12.5)).foregroundStyle(.secondary)
            Spacer()
            Text(v).font(.system(size: 12.5)).multilineTextAlignment(.trailing)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
    }
}

// MARK: - 背景

struct GradientBackground: View {
    var body: some View {
        WX.page.ignoresSafeArea()
    }
}

// MARK: - 缓存管理

enum CacheManager {
    static func cacheDir() -> URL {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
    }
    static func size() -> Int64 {
        let dir = cacheDir()
        guard let en = FileManager.default.enumerator(at: dir, includingPropertiesForKeys: [.fileSizeKey]) else { return 0 }
        var total: Int64 = 0
        for case let url as URL in en {
            if let v = try? url.resourceValues(forKeys: [.fileSizeKey]), let s = v.fileSize { total += Int64(s) }
        }
        return total
    }
    static func clear() {
        let dir = cacheDir()
        guard let items = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else { return }
        for url in items { try? FileManager.default.removeItem(at: url) }
        if let group = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Theme.appGroup) {
            let tmp = group.appendingPathComponent("tmp")
            if let items = try? FileManager.default.contentsOfDirectory(at: tmp, includingPropertiesForKeys: nil) {
                for url in items { try? FileManager.default.removeItem(at: url) }
            }
        }
    }
}
