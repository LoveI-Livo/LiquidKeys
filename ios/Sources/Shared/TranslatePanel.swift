import SwiftUI
import UIKit

/// 键盘内「边写边译」面板。
///
/// 键盘扩展不能给自己弹出系统键盘，所以输入区不提供可编辑的 TextField：
/// 文本来自「宿主输入框已输入的内容」或「剪贴板」，取到后自动翻译，结果可一键插入。
struct TranslatePanel: View {
    var sourceText: String
    var onInsert: (String) -> Void
    var onClose: () -> Void

    @State private var target: TargetLanguage = .english
    @State private var draft: String = ""
    @State private var result: String = ""
    @State private var busy = false
    @State private var errorText: String?
    @State private var showLanguages = true
    @State private var debounce: Task<Void, Never>?

    private let ink = Color.white
    private let sub = Color.white.opacity(0.55)

    var body: some View {
        VStack(spacing: 0) {
            if showLanguages { languageBar }

            header

            VStack(alignment: .leading, spacing: 8) {
                inputBox
                actionRow
                resultBox
            }
            .padding(.horizontal, 12)
            .padding(.top, 6)

            Spacer(minLength: 0)
        }
        .background(Color(white: 0.11).ignoresSafeArea())
        .preferredColorScheme(.dark)
        .onAppear {
            if draft.isEmpty {
                let trimmed = sourceText.trimmingCharacters(in: .whitespacesAndNewlines)
                draft = String(trimmed.suffix(200))
            }
            if !draft.isEmpty { scheduleTranslate() }
        }
        .onDisappear { debounce?.cancel() }
    }

    // MARK: 语言横条

    private var languageBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 22) {
                ForEach(TargetLanguage.inputCases) { lang in
                    Button {
                        guard target != lang else { return }
                        target = lang
                        if !draft.isEmpty { runTranslate() }
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "globe")
                                .font(.system(size: 13, weight: .regular))
                            Text(lang.title)
                                .font(.system(size: 13))
                        }
                        .foregroundStyle(target == lang ? WX.green : ink.opacity(0.9))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
        }
        .background(Color(white: 0.145))
    }

    // MARK: 头部

    private var header: some View {
        HStack(spacing: 6) {
            Button {
                withAnimation(.easeInOut(duration: 0.16)) { showLanguages = false }
            } label: {
                Image(systemName: "delete.left")
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(sub)
            }
            .buttonStyle(.plain)
            .opacity(showLanguages ? 1 : 0)
            .disabled(!showLanguages)

            Button {
                withAnimation(.easeInOut(duration: 0.16)) { showLanguages.toggle() }
            } label: {
                HStack(spacing: 4) {
                    Text(target.title)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(ink.opacity(0.85))
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(sub)
                }
            }
            .buttonStyle(.plain)

            Spacer()

            if busy {
                ProgressView()
                    .scaleEffect(0.6)
                    .tint(sub)
            }

            Button {
                onClose()
            } label: {
                Text("收起")
                    .font(.system(size: 12))
                    .foregroundStyle(sub)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .frame(height: 38)
    }

    // MARK: 输入

    private var inputBox: some View {
        HStack(alignment: .top, spacing: 8) {
            Text(draft.isEmpty ? "输入要翻译的内容" : draft)
                .font(.system(size: 13.5))
                .foregroundStyle(draft.isEmpty ? Color.white.opacity(0.28) : ink.opacity(0.92))
                .lineLimit(3)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 10)
                .padding(.vertical, 9)
                .background(Color(white: 0.19), in: RoundedRectangle(cornerRadius: 6))

            if !draft.isEmpty {
                Button {
                    debounce?.cancel()
                    draft = ""
                    result = ""
                    errorText = nil
                    busy = false
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(.white.opacity(0.25))
                }
                .buttonStyle(.plain)
                .padding(.top, 8)
            }
        }
    }

    private var actionRow: some View {
        HStack(spacing: 8) {
            chip("剪贴板", icon: "doc.on.clipboard") {
                let s = UIPasteboard.general.string ?? ""
                guard !s.isEmpty else {
                    errorText = "剪贴板是空的"
                    return
                }
                draft = s
                scheduleTranslate()
            }
            chip("已输入内容", icon: "text.cursor") {
                let s = sourceText.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !s.isEmpty else {
                    errorText = "输入框里还没有文字"
                    return
                }
                draft = s
                scheduleTranslate()
            }
            Spacer(minLength: 0)
            if !busy && !draft.isEmpty {
                chip("重新翻译", icon: "arrow.triangle.2.circlepath") {
                    runTranslate()
                }
            }
        }
    }

    private func chip(_ title: String, icon: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 10))
                Text(title).font(.system(size: 11.5))
            }
            .foregroundStyle(Color.white.opacity(0.7))
            .padding(.horizontal, 9)
            .frame(height: 26)
            .background(Color(white: 0.2), in: Capsule())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var resultBox: some View {
        if let errorText {
            Text(errorText)
                .font(.system(size: 11))
                .foregroundStyle(Color.red.opacity(0.85))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 2)
        } else if !result.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(result)
                    .font(.system(size: 13.5))
                    .foregroundStyle(ink)
                    .frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 10) {
                    Spacer()
                    Button {
                        UIPasteboard.general.string = result
                    } label: {
                        Text("复制").font(.system(size: 11.5)).foregroundStyle(sub)
                    }
                    .buttonStyle(.plain)
                    Button {
                        onInsert(result)
                    } label: {
                        Text("插入")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12)
                            .frame(height: 26)
                            .background(WX.green, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(10)
            .background(Color(white: 0.185), in: RoundedRectangle(cornerRadius: 8))
        }
    }

    // MARK: 翻译

    private func scheduleTranslate() {
        debounce?.cancel()
        errorText = nil
        guard !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        busy = true
        debounce = Task {
            try? await Task.sleep(nanoseconds: 700_000_000)
            guard !Task.isCancelled else { return }
            await translateNow()
        }
    }

    private func runTranslate() {
        debounce?.cancel()
        errorText = nil
        guard !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        busy = true
        Task { await translateNow() }
    }

    private func translateNow() async {
        let text = draft
        do {
            let r = try await AIService.translate(text, to: target)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                result = r.trimmingCharacters(in: .whitespacesAndNewlines)
                busy = false
            }
        } catch {
            guard !Task.isCancelled else { return }
            await MainActor.run {
                errorText = error.localizedDescription
                busy = false
            }
        }
    }
}
