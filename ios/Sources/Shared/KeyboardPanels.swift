import SwiftUI
import UIKit

// MARK: - 键盘切换面板（点工具条键盘图标）

struct KeyboardSwitcherView: View {
    var onSelect: (Theme.LayoutMode) -> Void
    var onManage: () -> Void
    var onUnavailable: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    private let columns = [GridItem(.flexible(), spacing: 8),
                           GridItem(.flexible(), spacing: 8),
                           GridItem(.flexible(), spacing: 8),
                           GridItem(.flexible(), spacing: 8)]

    var body: some View {
        VStack(spacing: 6) {
            LazyVGrid(columns: columns, spacing: 6) {
                cell("circle.grid.3x3.fill", "九宫格拼音", mode: .nine)
                cell("keyboard.fill", "全键盘拼音", mode: .qwerty)
                cell("square.and.pencil", "手写键盘", unavailable: "手写键盘：请在工具面板使用「手写找字」")
                cell("scribble", "笔画键盘", unavailable: "笔画键盘暂未开放")
                cell("character", "五笔键盘", unavailable: "五笔键盘暂未开放")
                cell("rectangle.split.2x1", "双拼键盘", mode: .shuangpin)
                Button {
                    onManage()
                    dismiss()
                } label: {
                    VStack(spacing: 6) {
                        Image(systemName: "keyboard.badge.ellipsis")
                            .font(.system(size: 21, weight: .regular))
                        Text("键盘管理")
                            .font(.system(size: 10))
                    }
                    .foregroundStyle(.white.opacity(0.9))
                    .frame(maxWidth: .infinity)
                    .frame(height: 70)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 10)
            .padding(.top, 10)

            Text("长按地球键也可切换已启用的键盘")
                .font(.system(size: 10))
                .foregroundStyle(.white.opacity(0.4))
                .padding(.bottom, 8)
        }
        .frame(maxWidth: .infinity)
        .background(Color(white: 0.16))
        .preferredColorScheme(.dark)
    }

    private func cell(_ icon: String, _ title: String,
                      mode: Theme.LayoutMode? = nil,
                      unavailable: String? = nil) -> some View {
        let selected = mode != nil && Theme.load().layoutMode == mode!
        return Button {
            if let mode {
                onSelect(mode)
                dismiss()
            } else if let unavailable {
                onUnavailable(unavailable)
            }
        } label: {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 21, weight: .regular))
                Text(title)
                    .font(.system(size: 10))
            }
            .foregroundStyle(selected ? WX.green : .white.opacity(0.9))
            .frame(maxWidth: .infinity)
            .frame(height: 70)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(selected ? WX.green.opacity(0.14) : Color.clear)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 剪贴板 / 常用语面板

struct ClipboardPhrasePanel: View {
    var onInsert: (String) -> Void
    var onClose: () -> Void
    var onSettings: () -> Void

    @State private var tab: Int = 0
    @State private var items: [String] = ClipboardStore.shared.items
    @State private var phrases: [String] = PhraseStore.shared.items
    @State private var showAdd = false
    @State private var showTranslate = false
    @State private var translateDraft = ""
    @State private var translated = ""
    @State private var target: TargetLanguage = .english
    @State private var busy = false
    @State private var errorText: String?

    var body: some View {
        VStack(spacing: 0) {
            header

            if showTranslate {
                translateBar
            }

            ScrollView {
                VStack(spacing: 8) {
                    if tab == 0 {
                        if items.isEmpty {
                            empty("剪贴板是空的", "复制过的文字会出现在这里，最多保留 30 条")
                        } else {
                            ForEach(items, id: \.self) { item in
                                row(item, isPhrase: false)
                            }
                        }
                    } else {
                        if phrases.isEmpty {
                            empty("还没有常用语", "添加后输入前 3 个字或拼音首字母即可发送")
                        } else {
                            ForEach(phrases, id: \.self) { item in
                                row(item, isPhrase: true)
                            }
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.top, 6)
                .padding(.bottom, 14)
            }

            if tab == 1 {
                Text("输入前 3 个字或其拼音首字母即可发送")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.white.opacity(0.38))
                    .padding(.bottom, 7)
            }

            footer
        }
        .background(Color(white: 0.13))
        .preferredColorScheme(.dark)
    }

    private var header: some View {
        VStack(spacing: 8) {
            HStack {
                HStack(spacing: 4) {
                    Text(tab == 0 ? "剪贴板" : "常用语")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.5))
                }
                .padding(.horizontal, 12)
                .frame(height: 32)
                .background(Color(white: 0.20), in: RoundedRectangle(cornerRadius: 9))
                .onTapGesture {
                    withAnimation(.easeInOut(duration: 0.15)) { tab = tab == 0 ? 1 : 0 }
                }

                Spacer()

                Button {
                    onClose()
                } label: {
                    Image(systemName: "chevron.down")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.white.opacity(0.75))
                        .frame(width: 34, height: 34)
                        .background(Color(white: 0.20), in: Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.top, 8)
        }
        .padding(.top, showTranslate ? 8 : 0)
        .padding(.bottom, 4)
    }

    private var translateBar: some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "character.book.closed")
                    .font(.system(size: 13))
                Menu {
                    ForEach(TargetLanguage.allCases) { lang in
                        Button(lang.title) { target = lang }
                    }
                } label: {
                    HStack(spacing: 3) {
                        Text(target.title).font(.system(size: 12))
                        Image(systemName: "chevron.down")
                            .font(.system(size: 8, weight: .semibold))
                    }
                    .foregroundStyle(.white.opacity(0.75))
                }
                Spacer()
                if busy { ProgressView().scaleEffect(0.7) }
                Button("收起") {
                    withAnimation(.easeInOut(duration: 0.15)) { showTranslate = false }
                }
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.5))
            }

            HStack(spacing: 8) {
                TextField("输入要翻译的内容", text: $translateDraft)
                    .font(.system(size: 13))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .frame(height: 36)
                    .background(Color(white: 0.24), in: RoundedRectangle(cornerRadius: 8))

                Button {
                    runTranslate()
                } label: {
                    Text("翻译")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .frame(height: 36)
                        .background(translateDraft.isEmpty ? Color(white: 0.28) : WX.green,
                                    in: RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
                .disabled(translateDraft.isEmpty || busy)
            }

            if !translated.isEmpty {
                HStack(alignment: .top, spacing: 8) {
                    Text(translated)
                        .font(.system(size: 13))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button("插入") {
                        onInsert(translated)
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(WX.green)
                }
                .padding(10)
                .background(Color(white: 0.22), in: RoundedRectangle(cornerRadius: 8))
            }

            if let errorText {
                Text(errorText)
                    .font(.system(size: 11))
                    .foregroundStyle(.red.opacity(0.9))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(10)
        .background(Color(white: 0.18), in: RoundedRectangle(cornerRadius: 10))
        .padding(.horizontal, 12)
        .padding(.bottom, 6)
    }

    private func runTranslate() {
        guard !translateDraft.isEmpty else { return }
        busy = true
        errorText = nil
        translated = ""
        Task {
            do {
                let r = try await AIService.translate(translateDraft, to: target)
                await MainActor.run {
                    translated = r
                    busy = false
                }
            } catch {
                await MainActor.run {
                    errorText = error.localizedDescription
                    busy = false
                }
            }
        }
    }

    private func empty(_ title: String, _ detail: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: tab == 0 ? "doc.on.clipboard" : "text.bubble")
                .font(.system(size: 28))
                .foregroundStyle(.white.opacity(0.35))
            Text(title).font(.system(size: 14, weight: .medium)).foregroundStyle(.white.opacity(0.8))
            Text(detail)
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.4))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 46)
    }

    private func row(_ text: String, isPhrase: Bool) -> some View {
        HStack(spacing: 10) {
            Text(text)
                .font(.system(size: 14))
                .foregroundStyle(.white.opacity(0.92))
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
                .onTapGesture {
                    onInsert(text)
                    UIPasteboard.general.string = text
                    copied = text
                }

            Menu {
                Button {
                    onInsert(text)
                } label: { Label("插入", systemImage: "arrow.down.to.line") }
                Button {
                    UIPasteboard.general.string = text
                } label: { Label("复制", systemImage: "doc.on.doc") }
                if isPhrase {
                    Button(role: .destructive) {
                        PhraseStore.shared.remove(text)
                        phrases = PhraseStore.shared.items
                    } label: { Label("删除", systemImage: "trash") }
                } else {
                    Button(role: .destructive) {
                        ClipboardStore.shared.remove(text)
                        items = ClipboardStore.shared.items
                    } label: { Label("删除", systemImage: "trash") }
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.4))
                    .frame(width: 30, height: 30)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 13)
        .background(Color(white: 0.19), in: RoundedRectangle(cornerRadius: 10))
    }

    private var footer: some View {
        HStack(spacing: 8) {
            Button {
                showAdd = true
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "plus")
                    Text("添加常用语")
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.85))
                .padding(.horizontal, 12)
                .frame(height: 34)
                .background(Color(white: 0.20), in: RoundedRectangle(cornerRadius: 9))
            }
            .buttonStyle(.plain)

            Button {
                onSettings()
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.7))
                    .frame(width: 36, height: 34)
                    .background(Color(white: 0.20), in: RoundedRectangle(cornerRadius: 9))
            }
            .buttonStyle(.plain)

            Spacer()

            Button {
                withAnimation(.easeInOut(duration: 0.15)) { showTranslate.toggle() }
            } label: {
                Image(systemName: "character.book.closed")
                    .font(.system(size: 14))
                    .foregroundStyle(showTranslate ? WX.green : .white.opacity(0.6))
                    .frame(width: 36, height: 34)
                    .background(Color(white: 0.20), in: RoundedRectangle(cornerRadius: 9))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 12)
        .sheet(isPresented: $showAdd) {
            AddPhraseView { text in
                PhraseStore.shared.add(text)
                phrases = PhraseStore.shared.items
                tab = 1
            }
        }
        .onAppear {
            items = ClipboardStore.shared.items
            phrases = PhraseStore.shared.items
        }
    }
}

// MARK: - 添加常用语

struct AddPhraseView: View {
    var onSave: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.8))
                        .frame(width: 32, height: 32)
                        .background(Color(white: 0.2), in: Circle())
                }
                .buttonStyle(.plain)

                Spacer()
                Text("添加常用语")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()

                Button("导入系统短语") {
                    importSystem()
                }
                .font(.system(size: 12))
                .foregroundStyle(WX.green)
            }
            .padding(.horizontal, 14)
            .padding(.top, 14)
            .padding(.bottom, 12)

            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .topLeading) {
                    if text.isEmpty {
                        Text("输入内容")
                            .font(.system(size: 15))
                            .foregroundStyle(.white.opacity(0.32))
                            .padding(.horizontal, 14)
                            .padding(.top, 14)
                    }
                    TextEditor(text: $text)
                        .font(.system(size: 15))
                        .foregroundStyle(.white)
                        .scrollContentBackground(.hidden)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .frame(height: 132)
                }

                Divider().overlay(Color(white: 0.24))

                Text("默认输入码为前 3 个字或其拼音首字母")
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.35))
                    .padding(.horizontal, 14)
                    .frame(height: 38)
            }
            .background(Color(white: 0.19), in: RoundedRectangle(cornerRadius: 10))
            .padding(.horizontal, 14)

            Spacer()

            Button {
                onSave(text.trimmingCharacters(in: .whitespacesAndNewlines))
                dismiss()
            } label: {
                Text("保存")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 46)
                    .background(text.trimmingCharacters(in: .whitespaces).isEmpty
                                ? Color(white: 0.26) : WX.green,
                                in: RoundedRectangle(cornerRadius: 11))
            }
            .buttonStyle(.plain)
            .disabled(text.trimmingCharacters(in: .whitespaces).isEmpty)
            .padding(.horizontal, 14)
            .padding(.bottom, 18)
        }
        .background(Color(white: 0.13).ignoresSafeArea())
        .preferredColorScheme(.dark)
    }

    /// 从系统短语（通讯录/文本替换）导入：iOS 不开放读取，这里退化为导入剪贴板内容
    private func importSystem() {
        if let s = UIPasteboard.general.string, !s.isEmpty {
            text = s
        }
    }
}
