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

// MARK: - 根视图（玻璃风格）

struct RootView: View {
    @State private var selection = 0
    @ObservedObject private var updates = UpdateService.shared
    @State private var showReleaseNotes = false

    var body: some View {
        TabView(selection: $selection) {
            OnboardingView()
                .tabItem { Label("启用", systemImage: "keyboard") }
                .tag(0)
            SettingsView()
                .tabItem { Label("设置", systemImage: "slider.horizontal.3") }
                .tag(1)
            FeedbackListView()
                .tabItem { Label("反馈", systemImage: "bubble.left.and.exclamationmark.bubble.right") }
                .tag(2)
            AboutView()
                .tabItem { Label("关于", systemImage: "info.circle") }
                .tag(3)
        }
        .tint(Color(uiColor: Theme.load().tint))
        .sheet(isPresented: $showReleaseNotes) {
            ReleaseNotesSheet(release: ReleaseHistory.current, isAutomatic: true) {
                updates.markReleaseNotesSeen(ReleaseHistory.current.version)
                showReleaseNotes = false
            }
        }
        .task {
            // 首次安装或版本变化后，展示一次当前版本更新内容
            if updates.shouldPresentReleaseNotes {
                showReleaseNotes = true
            }
            // 自动检查更新（仅检查，不自动下载安装）
            if updates.autoCheck {
                await updates.check()
            }
        }
    }
}

// MARK: - 启用引导

struct OnboardingView: View {
    @State private var micGranted = false
    @State private var speechGranted = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                header
                stepCard(index: 1, title: "授权麦克风与语音识别",
                         detail: "点此请求权限，用于键盘内语音输入（全程不跳转）。") {
                    Button("一键授权") { requestPermissions() }
                        .buttonStyle(.borderedProminent)
                }
                .overlay(alignment: .topTrailing) {
                    if micGranted && speechGranted {
                        Image(systemName: "checkmark.seal.fill").foregroundStyle(.green).padding(12)
                    }
                }

                stepCard(index: 2, title: "添加键盘",
                         detail: "设置 → 通用 → 键盘 → 键盘 → 添加新键盘 → LiquidKeys") {
                    Button("打开设置") { openSettings() }
                        .buttonStyle(.bordered)
                }

                stepCard(index: 3, title: "开启完全访问",
                         detail: "点开 LiquidKeys 键盘 → 打开「允许完全访问」。语音输入与玻璃特效需要此项。") {
                    EmptyView()
                }

                stepCard(index: 4, title: "开始使用",
                         detail: "在任意输入框长按地球键切换到 LiquidKeys，即可体验。") {
                    EmptyView()
                }
            }
            .padding(20)
        }
        .background(GradientBackground())
        .onAppear(perform: refresh)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("LiquidKeys").font(.system(size: 34, weight: .bold))
            Text("液态玻璃 · 无跳转语音输入法").font(.headline).foregroundStyle(.secondary)
        }
        .padding(.bottom, 6)
    }

    private func stepCard<C: View>(index: Int, title: String, detail: String, @ViewBuilder action: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Text("\(index)")
                    .font(.headline).foregroundStyle(.white)
                    .frame(width: 30, height: 30)
                    .background(Circle().fill(Color(uiColor: Theme.load().tint)))
                Text(title).font(.headline)
            }
            Text(detail).font(.subheadline).foregroundStyle(.secondary)
            action()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(.white.opacity(0.25), lineWidth: 0.8))
    }

    private func refresh() {
        if #available(iOS 17.0, *) {
            micGranted = AVAudioApplication.shared.recordPermission == .granted
        } else {
            micGranted = AVAudioSession.sharedInstance().recordPermission == .granted
        }
        speechGranted = SFSpeechRecognizer.authorizationStatus() == .authorized
    }

    private func requestPermissions() {
        SFSpeechRecognizer.requestAuthorization { _ in }
        if #available(iOS 17.0, *) {
            AVAudioApplication.requestRecordPermission { _ in
                DispatchQueue.main.async { refresh() }
            }
        } else {
            AVAudioSession.sharedInstance().requestRecordPermission { _ in
                DispatchQueue.main.async { refresh() }
            }
        }
    }

    private func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
}

// MARK: - 设置

struct SettingsView: View {
    @State private var config = Theme.load()
    @State private var cacheSize: String = "计算中…"

    var body: some View {
        Form {
            Section("外观") {
                Picker("背景风格", selection: $config.backgroundStyle) {
                    ForEach(Theme.BackgroundStyle.allCases, id: \.self) { s in
                        Text(s.title).tag(s)
                    }
                }
                ColorPicker("强调色", selection: Binding(
                    get: { Color(config.tint) },
                    set: { config.tint = UIColor($0) }
                ))
                VStack(alignment: .leading) {
                    Text("玻璃模糊强度 \(Int(config.blurIntensity * 100))%")
                    Slider(value: $config.blurIntensity, in: 0...1)
                }
                VStack(alignment: .leading) {
                    Text("按键圆角 \(Int(config.cornerRadius))")
                    Slider(value: $config.cornerRadius, in: 4...24)
                }
                Toggle("按键液态玻璃质感", isOn: $config.keyLiquid)
                Toggle("显示表情快捷栏", isOn: $config.showEmojiRow)
            }
            Section("按键") {
                VStack(alignment: .leading) {
                    Text("按键高度 \(Int(config.keyHeight))")
                    Slider(value: $config.keyHeight, in: 38...58)
                }
                Toggle("按键音", isOn: $config.keySound)
                Toggle("触感反馈", isOn: $config.haptic)
                Button("恢复默认设置") {
                    config = Theme.Config()
                    Theme.save(config)
                }.foregroundStyle(.red)
            }
            Section("存储") {
                HStack {
                    Text("缓存占用")
                    Spacer()
                    Text(cacheSize).foregroundStyle(.secondary)
                }
                Button("清理缓存") {
                    CacheManager.clear()
                    updateCache()
                }
                .foregroundStyle(.blue)
            }
        }
        .navigationTitle("设置")
        .onAppear(perform: updateCache)
        .onChange(of: config.backgroundStyle) { _ in persist() }
        .onChange(of: config.tint) { _ in persist() }
        .onChange(of: config.blurIntensity) { _ in persist() }
        .onChange(of: config.cornerRadius) { _ in persist() }
        .onChange(of: config.keyHeight) { _ in persist() }
        .onChange(of: config.keyLiquid) { _ in persist() }
        .onChange(of: config.showEmojiRow) { _ in persist() }
        .onChange(of: config.keySound) { _ in persist() }
        .onChange(of: config.haptic) { _ in persist() }
    }

    private func persist() { Theme.save(config) }
    private func updateCache() { cacheSize = ByteCountFormatter.string(fromByteCount: CacheManager.size(), countStyle: .file) }
}

// MARK: - 反馈列表

struct FeedbackListView: View {
    @State private var items: [FeedbackItem] = []

    var body: some View {
        NavigationStack {
            List {
                if items.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "tray")
                            .font(.system(size: 38))
                            .foregroundStyle(.secondary)
                        Text("暂无反馈").font(.headline)
                        Text("在键盘里点「反馈」提交你的第一条建议")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 36)
                    .listRowBackground(Color.clear)
                } else {
                    ForEach(Array(items.enumerated()), id: \.offset) { pair in
                        let item = pair.element
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(item.type).font(.subheadline).bold()
                                Spacer()
                                Text(String(repeating: "★", count: item.rating)).foregroundStyle(.yellow)
                            }
                            Text(item.text).font(.body)
                            Text(item.date.formatted(date: .abbreviated, time: .shortened))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                    .onDelete { idx in
                        var arr = items
                        arr.remove(atOffsets: idx)
                        items = arr
                        if let data = try? JSONEncoder().encode(arr) { Theme.store.set(data, forKey: "feedback_queue") }
                    }
                }
            }
            .navigationTitle("我的反馈")
            .toolbar {
                if !items.isEmpty {
                    Button("清空", role: .destructive) { FeedbackStore.clear(); items = [] }
                }
            }
            .onAppear { items = FeedbackStore.load() }
        }
    }
}

// MARK: - 关于

struct AboutView: View {
    @ObservedObject private var updates = UpdateService.shared

    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Image(systemName: "keyboard.badge.ellipsis")
                        .font(.system(size: 60)).foregroundStyle(Color(uiColor: Theme.load().tint))
                        .padding(.top, 28)
                    Text("LiquidKeys").font(.largeTitle.bold())
                    Text("版本 \(version)")
                        .foregroundStyle(.secondary)
                    Text("一个以液态玻璃为设计语言的 iOS 输入法，支持键盘内无跳转语音输入。")
                        .font(.system(size: 13))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 28)

                    // 版本与更新入口
                    VStack(spacing: 8) {
                        NavigationLink {
                            UpdateCheckView()
                        } label: {
                            entryRow(icon: "arrow.triangle.2.circlepath",
                                     title: "检测更新",
                                     subtitle: updateSubtitle)
                        }
                        .buttonStyle(.plain)

                        NavigationLink {
                            ReleaseHistoryPage()
                        } label: {
                            entryRow(icon: "clock.arrow.circlepath",
                                     title: "版本更新记录",
                                     subtitle: "\(ReleaseHistory.all.count) 个版本 · 最新 v\(ReleaseHistory.current.version)")
                        }
                        .buttonStyle(.plain)

                        DisclaimerEntryCard()
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 4)

                    Divider().padding(.horizontal, 32)

                    VStack(alignment: .leading, spacing: 10) {
                        row("版权", "© 2026 Love-Li")
                        row("许可证", "MIT License")
                        row("技术致谢", "WKWebView 无跳转录音方案参考 stephancill/ios-keyboard-dictation")
                        row("项目仓库", "github.com/LoveI-Livo/LiquidKeys")
                    }
                    .padding(.horizontal, 24)

                    Text("本项目为个人开源技术项目，与腾讯公司及微信输入法无任何关联。")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.tertiary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 28)
                        .padding(.bottom, 24)
                }
            }
            .background(GradientBackground())
            .navigationTitle("关于")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var updateSubtitle: String {
        switch updates.status {
        case .checking: return "正在检查版本…"
        case .upToDate: return "已是最新版本"
        case .available(let v): return "发现新版本 \(v)"
        case .failed: return "检查失败，可手动重试"
        case .idle: return "当前版本 v\(version)"
        }
    }

    private func entryRow(icon: String, title: String, subtitle: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundStyle(Color(uiColor: Theme.load().tint))
                .frame(width: 26)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary)
                Text(subtitle)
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

    private func row(_ k: String, _ v: String) -> some View {
        HStack(alignment: .top) {
            Text(k).foregroundStyle(.secondary)
            Spacer()
            Text(v).multilineTextAlignment(.trailing)
        }
        .font(.footnote)
    }
}

// MARK: - 背景

struct GradientBackground: View {
    var body: some View {
        LinearGradient(colors: [Color(uiColor: Theme.load().tint).opacity(0.18),
                                Color(.systemBackground)],
                       startPoint: .topLeading, endPoint: .bottomTrailing)
            .ignoresSafeArea()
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
        // 清理语音临时文件
        if let group = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Theme.appGroup) {
            let tmp = group.appendingPathComponent("tmp")
            if let items = try? FileManager.default.contentsOfDirectory(at: tmp, includingPropertiesForKeys: nil) {
                for url in items { try? FileManager.default.removeItem(at: url) }
            }
        }
    }
}
