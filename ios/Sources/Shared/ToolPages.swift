import SwiftUI
import UIKit

// MARK: - 常用语

struct PhrasesView: View {
    var onInsert: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var items = PhraseStore.shared.items
    @State private var draft = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 10) {
                        TextField("添加常用语", text: $draft)
                        Button("添加") {
                            PhraseStore.shared.add(draft)
                            draft = ""
                            items = PhraseStore.shared.items
                        }
                        .disabled(draft.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
                Section {
                    if items.isEmpty {
                        Text("还没有常用语").foregroundStyle(.secondary)
                    }
                    ForEach(items, id: \.self) { item in
                        Button {
                            onInsert(item)
                            dismiss()
                        } label: {
                            Text(item)
                                .foregroundStyle(.primary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .buttonStyle(.plain)
                    }
                    .onDelete { idx in
                        for i in idx { PhraseStore.shared.remove(items[i]) }
                        items = PhraseStore.shared.items
                    }
                } header: {
                    Text("点一下插入到输入框")
                }
            }
            .navigationTitle("常用语")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}

// MARK: - 文字整理

struct TextCleanView: View {
    var initialText: String
    var onInsert: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var input: String
    @State private var output: String = ""
    @State private var traditional = false

    init(initialText: String, onInsert: @escaping (String) -> Void) {
        self.initialText = initialText
        self.onInsert = onInsert
        _input = State(initialValue: initialText)
        _output = State(initialValue: "")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("原文") {
                    TextEditor(text: $input)
                        .frame(minHeight: 110)
                }
                Section {
                    Toggle("转换为繁体", isOn: $traditional)
                }
                Section("整理结果") {
                    Text(output.isEmpty ? "点下方「整理」查看结果" : output)
                        .font(.system(size: 14))
                        .foregroundStyle(output.isEmpty ? .secondary : .primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .navigationTitle("文字整理")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
                ToolbarItemGroup(placement: .bottomBar) {
                    Button("整理") {
                        let s = TextTools.normalize(input)
                        output = traditional ? ChineseConverter.toTraditional(s) : s
                    }
                    Spacer()
                    Button("插入") {
                        onInsert(output.isEmpty ? TextTools.normalize(input) : output)
                        dismiss()
                    }
                    .disabled(input.isEmpty)
                }
            }
        }
    }
}

// MARK: - 字体滤镜

struct FontFilterView: View {
    var initialText: String
    var onInsert: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var input: String
    @State private var style: TextTools.FontStyle = .bold

    init(initialText: String, onInsert: @escaping (String) -> Void) {
        self.initialText = initialText
        self.onInsert = onInsert
        let seed = initialText.isEmpty ? "LiquidKeys" : initialText
        _input = State(initialValue: seed)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("文字") {
                    TextField("输入文字", text: $input)
                }
                Section("滤镜") {
                    Picker("样式", selection: $style) {
                        ForEach(TextTools.FontStyle.allCases) { s in
                            Text(s.title).tag(s)
                        }
                    }
                    .pickerStyle(.segmented)
                }
                Section("预览") {
                    Text(TextTools.apply(style, to: input))
                        .font(.system(size: 20))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                }
            }
            .navigationTitle("字体滤镜")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("插入") {
                        onInsert(TextTools.apply(style, to: input))
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - 键盘调节

struct KeyboardAdjustView: View {
    var onChanged: (Theme.Config) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var config = Theme.load()

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("键盘高度 \(Int(config.keyHeight))").font(.footnote)
                        Slider(value: $config.keyHeight, in: 38...58)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("候选字大小 \(Int(config.candidateFontSize))").font(.footnote)
                        Slider(value: $config.candidateFontSize, in: 14...26)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("按键圆角 \(Int(config.cornerRadius))").font(.footnote)
                        Slider(value: $config.cornerRadius, in: 4...24)
                    }
                } header: {
                    Text("尺寸")
                }
                Section {
                    Picker("单手模式", selection: $config.oneHand) {
                        Text("关闭").tag(0)
                        Text("左手").tag(1)
                        Text("右手").tag(2)
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("单手模式")
                } footer: {
                    Text("开启后键盘只占屏幕一侧，方便大屏单手打字。")
                }
                Section {
                    Toggle("数字角标", isOn: $config.showNumberRow)
                    Toggle("繁体输入", isOn: $config.traditional)
                    Toggle("简洁键帽", isOn: $config.flatKeys)
                } header: {
                    Text("其他")
                }
            }
            .navigationTitle("键盘调节")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        Theme.save(config)
                        onChanged(config)
                        dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - 排版成图

struct PosterView: View {
    var initialText: String
    @Environment(\.dismiss) private var dismiss
    @State private var text: String
    @State private var image: UIImage?
    @State private var saved = false

    init(initialText: String) {
        self.initialText = initialText
        _text = State(initialValue: initialText)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                TextEditor(text: $text)
                    .font(.system(size: 15))
                    .frame(height: 110)
                    .padding(8)
                    .background(Color(.secondarySystemBackground),
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 260)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                } else {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(Color(.secondarySystemBackground))
                        .frame(height: 200)
                        .overlay(Text("点「生成图片」预览").foregroundStyle(.secondary))
                }

                HStack(spacing: 12) {
                    Button("生成图片") { makeImage() }
                        .buttonStyle(.borderedProminent)
                    if image != nil {
                        Button(saved ? "已复制" : "复制图片") {
                            UIPasteboard.general.image = image
                            saved = true
                        }
                        .buttonStyle(.bordered)
                    }
                    Spacer()
                }
                Spacer()
            }
            .padding(16)
            .navigationTitle("排版成图")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }

    private func makeImage() {
        let dark = UITraitCollection.current.userInterfaceStyle == .dark
        image = TextTools.renderCard(text: text, tint: Theme.load().tint, dark: dark)
        saved = false
    }
}

// MARK: - 灵动表达

struct ExpressiveView: View {
    var onInsert: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    private let columns = [GridItem(.adaptive(minimum: 150), spacing: 10)]

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(TextTools.kaomoji, id: \.self) { k in
                        Button {
                            onInsert(k)
                            dismiss()
                        } label: {
                            Text(k)
                                .font(.system(size: 15))
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .background(Color(.secondarySystemBackground),
                                            in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
            }
            .navigationTitle("灵动表达")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}
