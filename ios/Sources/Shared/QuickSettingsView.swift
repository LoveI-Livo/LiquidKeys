import SwiftUI

/// 键盘内快速设置：直接读写键盘扩展自己的 UserDefaults。
/// 这样即使使用免费 Apple ID 签名（没有 App Group 能力）也能调整外观与手感。
struct QuickSettingsView: View {
    @State private var config: Theme.Config
    private let onSave: (Theme.Config) -> Void
    @Environment(\.dismiss) private var dismiss

    init(config: Theme.Config, onSave: @escaping (Theme.Config) -> Void) {
        _config = State(initialValue: config)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("外观") {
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
                    Toggle("按键液态玻璃质感", isOn: $config.keyLiquid)
                    Toggle("显示表情快捷栏", isOn: $config.showEmojiRow)
                }

                Section("按键") {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("按键高度 \(Int(config.keyHeight))")
                            .font(.footnote)
                        Slider(value: $config.keyHeight, in: 38...58)
                    }
                    Toggle("按键音", isOn: $config.keySound)
                    Toggle("触感反馈", isOn: $config.haptic)
                }

                Section {
                    Button("恢复默认设置") {
                        config = Theme.Config()
                    }
                } footer: {
                    Text("设置保存在键盘扩展自身，安装后即时生效。")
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
