import SwiftUI
import UIKit

/// 键盘内完整设置面板。
/// 直接读写键盘扩展自身的 UserDefaults，即使免费 Apple ID 签名（无 App Group）也能即时生效。
struct QuickSettingsView: View {
    @State private var config: Theme.Config
    @State private var syncMessage: String?
    private let onSave: (Theme.Config) -> Void
    @Environment(\.dismiss) private var dismiss

    init(config: Theme.Config, onSave: @escaping (Theme.Config) -> Void) {
        _config = State(initialValue: config)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("键盘布局", selection: $config.layoutMode) {
                        ForEach(Theme.LayoutMode.allCases, id: \.self) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    Text(config.layoutMode.subtitle)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } header: {
                    Text("键盘管理")
                }

                Section {
                    Toggle("数字角标", isOn: $config.showNumberRow)
                    Toggle("简洁键帽", isOn: $config.flatKeys)
                    Toggle("悬浮底栏", isOn: $config.floatingBar)
                    Toggle("按键气泡", isOn: $config.keyBubble)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("候选字大小 \(Int(config.candidateFontSize))")
                            .font(.footnote)
                        Slider(value: $config.candidateFontSize, in: 14...26)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("键盘高度 \(Int(config.keyHeight))")
                            .font(.footnote)
                        Slider(value: $config.keyHeight, in: 38...58)
                    }
                } header: {
                    Text("布局和显示")
                } footer: {
                    Text("数字角标：Q 键左上角显示 1，上滑字母键可直接输入数字。")
                }

                Section {
                    Toggle("按键音", isOn: $config.keySound)
                    Toggle("触感反馈", isOn: $config.haptic)
                    Toggle("按键气泡", isOn: $config.keyBubble)
                } header: {
                    Text("按键效果")
                }

                Section {
                    Toggle("语音", isOn: $config.barMic)
                    Toggle("表情", isOn: $config.barEmoji)
                    Toggle("剪贴板", isOn: $config.barClipboard)
                    Toggle("收起键盘", isOn: $config.barCollapse)
                    Toggle("设置", isOn: $config.barSettings)
                } header: {
                    Text("定制工具栏")
                } footer: {
                    Text("控制悬浮底栏显示哪些按钮。")
                }

                Section {
                    Toggle("智能加空格", isOn: $config.smartSpace)
                    Toggle("模糊拼音", isOn: $config.fuzzyPinyin)
                    Toggle("英文首字母大写", isOn: $config.autoCapitalize)
                    Toggle("语音自动标点", isOn: $config.autoPunctuation)
                } header: {
                    Text("辅助输入")
                } footer: {
                    Text("模糊拼音：zh/z、ch/c、sh/s、ang/an、eng/en、ing/in 互不区分。")
                }

                Section {
                    Picker("背景风格", selection: $config.backgroundStyle) {
                        ForEach(Theme.BackgroundStyle.allCases, id: \.self) { style in
                            Text(style.title).tag(style)
                        }
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("玻璃模糊 \(Int(config.blurIntensity * 100))%")
                            .font(.footnote)
                        Slider(value: $config.blurIntensity, in: 0...1)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text("按键圆角 \(Int(config.cornerRadius))")
                            .font(.footnote)
                        Slider(value: $config.cornerRadius, in: 4...24)
                    }
                    Toggle("按键液态玻璃质感", isOn: Binding(
                        get: { !config.flatKeys },
                        set: { config.flatKeys = !$0 }
                    ))
                } header: {
                    Text("外观")
                }

                Section {
                    Toggle("剪贴板历史", isOn: $config.clipboardHistory)
                    Toggle("单机模式", isOn: $config.offlineMode)
                    Toggle("拼写 Plus", isOn: $config.spellPlus)
                } header: {
                    Text("隐私与智能")
                } footer: {
                    Text("LiquidKeys 全部词库与语音识别都在本机完成，单机模式下不产生任何网络请求。")
                }

                Section {
                    Button {
                        if Theme.importPackage(UIPasteboard.general.string ?? "") {
                            config = Theme.load()
                            Theme.save(config)
                            onSave(config)
                            syncMessage = "已导入，设置立即生效"
                        } else {
                            syncMessage = "剪贴板里没有配置，请先在 App 首页点「复制配置」"
                        }
                    } label: {
                        Label("从剪贴板导入配置", systemImage: "square.and.arrow.down")
                    }
                    if let syncMessage {
                        Text(syncMessage)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("同步")
                } footer: {
                    Text(Theme.sharedAvailable
                         ? "已和 App 共享配置，App 内改完切回键盘即生效。"
                         : "当前签名方式没有 App Group：在 App 首页点「复制配置」，再回到这里导入。")
                }

                Section {
                    Button("恢复默认设置") { config = Theme.Config() }
                        .foregroundStyle(.red)
                }
            }
            .navigationTitle("键盘设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        Theme.save(config)
                        onSave(config)
                        dismiss()
                    }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                }
            }
        }
    }
}
