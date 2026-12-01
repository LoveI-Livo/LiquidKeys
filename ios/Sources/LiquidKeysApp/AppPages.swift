import SwiftUI
import AVFoundation
import Speech
import UIKit

// MARK: - 通用二级页容器

struct SettingPage<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content
    @ObservedObject private var store = SettingsStore.shared

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                content
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .background(GradientBackground())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// 卡片式分组
struct SettingCard<Content: View>: View {
    var title: String? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let title {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 4)
            }
            content
        }
        .padding(.bottom, 4)
        .glassPanel(corner: 18)
    }
}

struct SwitchRow: View {
    let title: String
    var subtitle: String? = nil
    @Binding var isOn: Bool
    var onChange: (() -> Void)? = nil

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 14))
                if let subtitle {
                    Text(subtitle).font(.system(size: 11)).foregroundStyle(.secondary)
                }
            }
            Spacer()
            Toggle("", isOn: $isOn)
                .labelsHidden()
                .tint(Color(uiColor: Theme.load().tint))
                .onChange(of: isOn) { _ in onChange?() }
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 48)
    }
}

// MARK: - 布局和显示

struct LayoutSettingsPage: View {
    @ObservedObject private var store = SettingsStore.shared

    var body: some View {
        SettingPage(title: "布局和显示") {
            SettingCard {
                VStack(alignment: .leading, spacing: 8) {
                    Text("键盘布局").font(.system(size: 14))
                    Picker("", selection: $store.config.layoutMode) {
                        ForEach(Theme.LayoutMode.allCases, id: \.self) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .onChange(of: store.config.layoutMode) { _ in store.save() }
                    Text(store.config.layoutMode.subtitle)
                        .font(.system(size: 11)).foregroundStyle(.secondary)
                }
                .padding(16)
                Divider().padding(.leading, 16).opacity(0.5)
                SwitchRow(title: "数字角标", subtitle: "Q 键左上角显示 1，上滑输入数字",
                          isOn: $store.config.showNumberRow) { store.save() }
                Divider().padding(.leading, 16).opacity(0.5)
                SwitchRow(title: "表情键", isOn: $store.config.barEmoji) { store.save() }
                Divider().padding(.leading, 16).opacity(0.5)
                SwitchRow(title: "候选栏表情", subtitle: "空闲时在候选栏显示常用表情",
                          isOn: $store.config.showEmojiRow) { store.save() }
            }

            SettingCard(title: "尺寸") {
                slider("候选字大小", value: $store.config.candidateFontSize, range: 14...26)
                Divider().padding(.leading, 16).opacity(0.5)
                slider("键盘高度", value: $store.config.keyHeight, range: 38...58)
                Divider().padding(.leading, 16).opacity(0.5)
                slider("按键圆角", value: $store.config.cornerRadius, range: 4...24)
            }
        }
    }

    private func slider(_ title: String, value: Binding<CGFloat>, range: ClosedRange<CGFloat>) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).font(.system(size: 14))
                Spacer()
                Text("\(Int(value.wrappedValue))").font(.system(size: 12)).foregroundStyle(.secondary)
            }
            Slider(value: value, in: range)
                .tint(Color(uiColor: Theme.load().tint))
                .onChange(of: value.wrappedValue) { _ in store.save() }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}

// MARK: - 按键效果

struct KeyEffectPage: View {
    @ObservedObject private var store = SettingsStore.shared

    var body: some View {
        SettingPage(title: "按键效果") {
            SettingCard {
                SwitchRow(title: "按键音", subtitle: "按下时播放系统键音", isOn: $store.config.keySound) { store.save() }
                Divider().padding(.leading, 16).opacity(0.5)
                SwitchRow(title: "触感反馈", subtitle: "轻触振动", isOn: $store.config.haptic) { store.save() }
                Divider().padding(.leading, 16).opacity(0.5)
                SwitchRow(title: "按键气泡", subtitle: "按下时浮起放大字符", isOn: $store.config.keyBubble) { store.save() }
                Divider().padding(.leading, 16).opacity(0.5)
                SwitchRow(title: "简洁键帽", subtitle: "关闭后使用液态玻璃键帽", isOn: $store.config.flatKeys) { store.save() }
            }
        }
    }
}

// MARK: - 定制工具栏

struct ToolbarSettingsPage: View {
    @ObservedObject private var store = SettingsStore.shared

    var body: some View {
        SettingPage(title: "定制工具栏") {
            SettingCard(title: "悬浮底栏按钮") {
                SwitchRow(title: "语音", isOn: $store.config.barMic) { store.save() }
                Divider().padding(.leading, 16).opacity(0.5)
                SwitchRow(title: "表情", isOn: $store.config.barEmoji) { store.save() }
                Divider().padding(.leading, 16).opacity(0.5)
                SwitchRow(title: "剪贴板", isOn: $store.config.barClipboard) { store.save() }
                Divider().padding(.leading, 16).opacity(0.5)
                SwitchRow(title: "收起键盘", isOn: $store.config.barCollapse) { store.save() }
                Divider().padding(.leading, 16).opacity(0.5)
                SwitchRow(title: "设置", isOn: $store.config.barSettings) { store.save() }
            }
            SettingCard {
                SwitchRow(title: "显示悬浮底栏", subtitle: "在键盘底部显示玻璃胶囊工具条",
                          isOn: $store.config.floatingBar) { store.save() }
            }
        }
    }
}

// MARK: - 辅助输入

struct AssistInputPage: View {
    @ObservedObject private var store = SettingsStore.shared

    var body: some View {
        SettingPage(title: "辅助输入") {
            SettingCard {
                SwitchRow(title: "智能加空格", subtitle: "选词后自动补空格", isOn: $store.config.smartSpace) { store.save() }
                Divider().padding(.leading, 16).opacity(0.5)
                SwitchRow(title: "模糊拼音", subtitle: "zh/z、ch/c、sh/s、ang/an、eng/en、ing/in",
                          isOn: $store.config.fuzzyPinyin) { store.save() }
                Divider().padding(.leading, 16).opacity(0.5)
                SwitchRow(title: "英文首字母大写", isOn: $store.config.autoCapitalize) { store.save() }
                Divider().padding(.leading, 16).opacity(0.5)
                SwitchRow(title: "语音自动标点", isOn: $store.config.autoPunctuation) { store.save() }
                Divider().padding(.leading, 16).opacity(0.5)
                SwitchRow(title: "繁体输入", subtitle: "候选词以繁体上屏", isOn: $store.config.traditional) { store.save() }
            }
        }
    }
}

// MARK: - 键盘管理

struct KeyboardManagePage: View {
    @ObservedObject private var store = SettingsStore.shared

    private let modes: [(Theme.LayoutMode, String, String, String)] = [
        (.qwerty, "全键盘", "26 键，支持全拼与首字母", "keyboard"),
        (.nine, "九宫格", "T9 九键，单手输入", "square.grid.3x3"),
        (.shuangpin, "双拼", "小鹤方案，两键一音节", "rectangle.split.2x1")
    ]

    var body: some View {
        SettingPage(title: "键盘管理") {
            SettingCard {
                ForEach(Array(modes.enumerated()), id: \.offset) { idx, item in
                    Button {
                        store.config.layoutMode = item.0
                        store.save()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: item.3)
                                .font(.system(size: 16))
                                .foregroundStyle(Color(uiColor: store.config.tint))
                                .frame(width: 24)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.1).font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(.primary)
                                Text(item.2).font(.system(size: 11)).foregroundStyle(.secondary)
                            }
                            Spacer()
                            if store.config.layoutMode == item.0 {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(Color(uiColor: store.config.tint))
                            }
                        }
                        .padding(.horizontal, 16)
                        .frame(height: 58)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if idx < modes.count - 1 {
                        Divider().padding(.leading, 16).opacity(0.5)
                    }
                }
            }

            SettingCard {
                HStack(spacing: 12) {
                    Image(systemName: "info.circle")
                        .foregroundStyle(.secondary)
                    Text("手写、五笔、笔画输入将在后续版本提供；当前已支持全键盘、九宫格与小鹤双拼。")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(14)
            }
        }
    }
}

// MARK: - 语音转文字

struct VoiceSettingsPage: View {
    @ObservedObject private var store = SettingsStore.shared

    var body: some View {
        SettingPage(title: "语音转文字") {
            SettingCard {
                SwitchRow(title: "键盘内语音", subtitle: "不跳出当前 App，由键盘直接采集",
                          isOn: $store.config.barMic) { store.save() }
                Divider().padding(.leading, 16).opacity(0.5)
                SwitchRow(title: "自动标点", isOn: $store.config.autoPunctuation) { store.save() }
            }
            SettingCard(title: "说明") {
                VStack(alignment: .leading, spacing: 8) {
                    bullet("语音在键盘扩展内由 WKWebView 申请麦克风，回传 16 kHz 音频给系统识别。")
                    bullet("首次使用需要在 App 里授予麦克风与语音识别权限。")
                    bullet("键盘还需要开启「允许完全访问」，否则无法访问麦克风。")
                }
                .padding(16)
            }
        }
    }

    private func bullet(_ t: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Circle().fill(Color.secondary).frame(width: 4, height: 4).padding(.top, 7)
            Text(t).font(.system(size: 12)).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - 拼写 Plus

struct SpellPlusPage: View {
    @ObservedObject private var store = SettingsStore.shared

    var body: some View {
        SettingPage(title: "拼写 Plus") {
            SettingCard {
                SwitchRow(title: "智能拼写", subtitle: "候选按词频与上下文排序",
                          isOn: $store.config.spellPlus) { store.save() }
                Divider().padding(.leading, 16).opacity(0.5)
                SwitchRow(title: "模糊拼音", isOn: $store.config.fuzzyPinyin) { store.save() }
            }
            SettingCard(title: "灵动表达") {
                Text("在键盘工具箱里打开「灵动表达」，可以一键插入颜文字和表情。")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .padding(16)
            }
        }
    }
}

// MARK: - 单机模式

struct OfflinePage: View {
    @ObservedObject private var store = SettingsStore.shared

    var body: some View {
        SettingPage(title: "单机模式") {
            SettingCard {
                SwitchRow(title: "单机模式", subtitle: "不产生任何网络请求，词库与语音全部本机完成",
                          isOn: $store.config.offlineMode) { store.save() }
            }
            SettingCard(title: "数据说明") {
                VStack(alignment: .leading, spacing: 8) {
                    bullet("拼音词库随安装包内置，不联网下载。")
                    bullet("语音识别由系统 Speech 框架完成，音频不经过第三方服务器。")
                    bullet("剪贴板历史与常用语只保存在本机，最多 30 / 50 条。")
                }
                .padding(16)
            }
        }
    }

    private func bullet(_ t: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Circle().fill(Color.secondary).frame(width: 4, height: 4).padding(.top, 7)
            Text(t).font(.system(size: 12)).foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - 跨设备粘贴同步

struct SyncPage: View {
    @ObservedObject private var store = SettingsStore.shared

    var body: some View {
        SettingPage(title: "跨设备粘贴同步") {
            SettingCard {
                SwitchRow(title: "剪贴板历史", subtitle: "记录最近 30 条复制内容",
                          isOn: $store.config.clipboardHistory) { store.save() }
            }
            SettingCard(title: "当前实现方式") {
                VStack(alignment: .leading, spacing: 8) {
                    Text("LiquidKeys 使用系统的通用剪贴板（Universal Clipboard）：在登录同一 Apple ID 的设备之间复制文字或图片，另一端可直接粘贴。")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("键盘内的剪贴板面板会展示本机最近复制的内容，点一下即可插入。")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(16)
            }
        }
    }
}

// MARK: - AI 服务配置

struct AISettingsPage: View {
    @ObservedObject private var store = SettingsStore.shared
    @State private var showKey = false

    var body: some View {
        SettingPage(title: "AI 服务") {
            SettingCard(title: "接口（OpenAI 兼容）") {
                VStack(alignment: .leading, spacing: 10) {
                    field("接口地址", text: $store.config.aiBaseURL, placeholder: "https://api.openai.com/v1")
                    field("模型", text: $store.config.aiModel, placeholder: "gpt-4o-mini")
                    VStack(alignment: .leading, spacing: 4) {
                        Text("密钥").font(.system(size: 12)).foregroundStyle(.secondary)
                        HStack {
                            if showKey {
                                TextField("sk-...", text: $store.config.aiKey)
                                    .textInputAutocapitalization(.never)
                                    .autocorrectionDisabled()
                            } else {
                                SecureField("sk-...", text: $store.config.aiKey)
                            }
                            Button(showKey ? "隐藏" : "显示") { showKey.toggle() }
                                .font(.system(size: 12))
                        }
                    }
                }
                .padding(16)
                Divider().padding(.leading, 16).opacity(0.5)
                Button {
                    store.save()
                } label: {
                    Text("保存")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 42)
                        .background(Color(uiColor: store.config.tint),
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .padding(16)
                }
                .buttonStyle(.plain)
            }
            SettingCard(title: "说明") {
                VStack(alignment: .leading, spacing: 8) {
                    Text("「边写边译」「问 AI」使用这里的配置；未填写密钥时，翻译会尝试免密钥的公共接口，可能不可用。")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("密钥只保存在本机，不会上传。所有请求直接发往你填写的接口地址。")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(16)
            }
        }
    }

    private func field(_ title: String, text: Binding<String>, placeholder: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.system(size: 12)).foregroundStyle(.secondary)
            TextField(placeholder, text: text)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .font(.system(size: 13))
                .padding(10)
                .background(Color(.secondarySystemBackground),
                            in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }
}

// MARK: - AI 录音笔

final class SpeechRecorder: ObservableObject {
    @Published var text = ""
    @Published var isRecording = false
    @Published var error: String?

    private let engine = AVAudioEngine()
    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN"))
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?

    func start() {
        error = nil
        text = ""
        SFSpeechRecognizer.requestAuthorization { status in
            DispatchQueue.main.async {
                guard status == .authorized else {
                    self.error = "未授权语音识别"
                    return
                }
                self.begin()
            }
        }
    }

    private func begin() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true, options: .notifyOthersOnDeactivation)

            let req = SFSpeechAudioBufferRecognitionRequest()
            req.shouldReportPartialResults = true
            req.addsPunctuation = true
            request = req

            let input = engine.inputNode
            let format = input.outputFormat(forBus: 0)
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
                req.append(buffer)
            }
            engine.prepare()
            try engine.start()

            task = recognizer?.recognitionTask(with: req) { [weak self] result, err in
                guard let self else { return }
                DispatchQueue.main.async {
                    if let result {
                        self.text = result.bestTranscription.formattedString
                    }
                    if err != nil { self.stop() }
                }
            }
            isRecording = true
        } catch {
            self.error = error.localizedDescription
        }
    }

    func stop() {
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        task?.cancel()
        request = nil
        task = nil
        isRecording = false
    }
}

struct RecorderPage: View {
    @StateObject private var recorder = SpeechRecorder()
    @ObservedObject private var store = SettingsStore.shared

    var body: some View {
        SettingPage(title: "AI 录音笔") {
            SettingCard {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 10) {
                        Circle()
                            .fill(recorder.isRecording ? Color.red : Color.secondary.opacity(0.3))
                            .frame(width: 8, height: 8)
                        Text(recorder.isRecording ? "正在录音…" : "待机")
                            .font(.system(size: 13, weight: .medium))
                        Spacer()
                        Button {
                            recorder.isRecording ? recorder.stop() : recorder.start()
                        } label: {
                            HStack(spacing: 6) {
                                Image(systemName: recorder.isRecording ? "stop.fill" : "mic.fill")
                                Text(recorder.isRecording ? "停止" : "开始")
                            }
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .frame(height: 34)
                            .background(recorder.isRecording ? Color.red : Color(uiColor: store.config.tint),
                                        in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    ScrollView {
                        Text(recorder.text.isEmpty ? "识别出的文字会显示在这里，可随时复制或分享。" : recorder.text)
                            .font(.system(size: 14))
                            .foregroundStyle(recorder.text.isEmpty ? .secondary : .primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .textSelection(.enabled)
                    }
                    .frame(minHeight: 160)

                    if let e = recorder.error {
                        Text(e).font(.system(size: 11)).foregroundStyle(.red)
                    }

                    HStack(spacing: 12) {
                        Button("复制") {
                            UIPasteboard.general.string = recorder.text
                        }
                        .buttonStyle(.bordered)
                        .disabled(recorder.text.isEmpty)

                        ShareLink(item: recorder.text) {
                            Label("分享", systemImage: "square.and.arrow.up")
                        }
                        .buttonStyle(.bordered)
                        .disabled(recorder.text.isEmpty)
                        Spacer()
                    }
                }
                .padding(16)
            }
            SettingCard(title: "说明") {
                Text("录音在本机完成转写，不保存音频文件；识别结果可直接复制或分享。")
                    .font(.system(size: 12)).foregroundStyle(.secondary)
                    .padding(16)
            }
        }
    }
}

// MARK: - 隔空传送

struct AirDropPage: View {
    @ObservedObject private var store = SettingsStore.shared
    @State private var draft = ""

    var body: some View {
        SettingPage(title: "隔空传送") {
            SettingCard(title: "发送文本") {
                VStack(alignment: .leading, spacing: 10) {
                    TextEditor(text: $draft)
                        .font(.system(size: 14))
                        .frame(height: 100)
                        .padding(8)
                        .background(Color(.secondarySystemBackground),
                                    in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    ShareLink(item: draft) {
                        Label("通过隔空投送 / 其他 App 发送", systemImage: "paperplane")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 40)
                            .background(Color(uiColor: store.config.tint),
                                        in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .disabled(draft.isEmpty)
                }
                .padding(16)
            }
            SettingCard(title: "说明") {
                Text("隔空传送使用系统分享面板，把文本、图片或文件发到附近的 Apple 设备。")
                    .font(.system(size: 12)).foregroundStyle(.secondary)
                    .padding(16)
            }
        }
    }
}
