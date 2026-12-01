import SwiftUI
import UIKit

/// 键盘顶部「边写边译」横条。
///
/// 键盘扩展不能给自己唤起系统键盘，所以输入框做成「只读 + 取内容」：
/// 点一下弹出菜单，从剪贴板或宿主输入框已输入的文字里取，取到后自动翻译。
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
    @State private var showSourceMenu = false
    @State private var copied = false
    @State private var debounce: Task<Void, Never>?

    private let ink = Color.white
    private let sub = Color.white.opacity(0.55)
    private let field = Color(white: 0.175)
    private let chipBG = Color(white: 0.24)

    var body: some View {
        VStack(spacing: 0) {
            headerRow
            inputArea
            resultRow
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color(white: 0.105))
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

    // MARK: 顶部一行：文A · 目标语言 · 语言横条 · 收起

    private var headerRow: some View {
        HStack(spacing: 0) {
            HStack(spacing: 1) {
                Text("文")
                    .font(.system(size: 10, weight: .semibold))
                Text("A")
                    .font(.system(size: 8.5, weight: .semibold))
                    .baselineOffset(2)
            }
            .foregroundStyle(ink.opacity(0.92))
            .frame(width: 24, height: 22)

            Button {
                withAnimation(.easeInOut(duration: 0.16)) { showLanguages.toggle() }
            } label: {
                HStack(spacing: 3) {
                    Text(target.title)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(ink.opacity(0.88))
                    Image(systemName: "chevron.down")
                        .font(.system(size: 7, weight: .semibold))
                        .foregroundStyle(sub)
                }
                .padding(.trailing, 6)
                .frame(height: 22)
            }
            .buttonStyle(.plain)

            if showLanguages {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 9) {
                        ForEach(TargetLanguage.inputCases) { lang in
                            Button {
                                guard target != lang else { return }
                                target = lang
                                if !draft.isEmpty { runTranslate() }
                            } label: {
                                Text(lang.title)
                                    .font(.system(size: 12))
                                    .foregroundStyle(target == lang ? WX.green : ink.opacity(0.82))
                                    .padding(.horizontal, 9)
                                    .frame(height: 24)
                                    .background(target == lang ? chipBG : Color.clear,
                                                in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.trailing, 8)
                }
                .frame(height: 26)
                .transition(.opacity)
            } else {
                Spacer(minLength: 0)
            }

            if busy {
                ProgressView()
                    .scaleEffect(0.5)
                    .tint(sub)
                    .frame(width: 20, height: 20)
                    .padding(.trailing, 2)
            }

            Button(action: onClose) {
                Text("收起")
                    .font(.system(size: 11.5))
                    .foregroundStyle(sub)
                    .padding(.horizontal, 8)
                    .frame(height: 26)
            }
            .buttonStyle(.plain)
        }
        .padding(.leading, 8)
        .padding(.trailing, 6)
        .frame(height: 34)
    }

    // MARK: 输入框（点一下取内容）

    private var inputArea: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(field)
                .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                .onTapGesture { withAnimation(.easeInOut(duration: 0.12)) { showSourceMenu.toggle() } }

            Text(draft.isEmpty ? "输入要翻译的内容" : draft)
                .font(.system(size: 13))
                .foregroundStyle(draft.isEmpty ? Color.white.opacity(0.28) : ink.opacity(0.92))
                .lineLimit(2)
                .lineSpacing(2)
                .multilineTextAlignment(.leading)
                .padding(.horizontal, 9)
                .padding(.top, 8)
                .padding(.trailing, 26)
                .allowsHitTesting(false)

            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    Spacer(minLength: 0)
                    if !draft.isEmpty {
                        Button {
                            debounce?.cancel()
                            draft = ""
                            result = ""
                            errorText = nil
                            busy = false
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 14))
                                .foregroundStyle(.white.opacity(0.2))
                        }
                        .buttonStyle(.plain)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(6)

            if showSourceMenu { sourceMenu }
        }
        .frame(height: 58)
        .padding(.horizontal, 10)
    }

    /// 取内容菜单：键盘扩展不能唤起系统键盘，只能从这两处拿文字
    private var sourceMenu: some View {
        VStack(spacing: 0) {
            menuRow("doc.on.clipboard", "用剪贴板内容") {
                let s = (UIPasteboard.general.string ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                guard !s.isEmpty else {
                    errorText = "剪贴板是空的"
                    return
                }
                draft = String(s.suffix(200))
                scheduleTranslate()
            }
            Divider().overlay(Color.white.opacity(0.08))
            menuRow("text.cursor", "用输入框已输入内容") {
                let s = sourceText.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !s.isEmpty else {
                    errorText = "输入框里还没有文字"
                    return
                }
                draft = String(s.suffix(200))
                scheduleTranslate()
            }
            if !draft.isEmpty {
                Divider().overlay(Color.white.opacity(0.08))
                menuRow("trash", "清空") {
                    debounce?.cancel()
                    draft = ""
                    result = ""
                    errorText = nil
                    busy = false
                }
            }
        }
        .frame(maxWidth: 210)
        .background(Color(white: 0.22), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .stroke(Color.white.opacity(0.07), lineWidth: 0.5)
        )
        .shadow(color: .black.opacity(0.4), radius: 10, y: 4)
        .padding(.leading, 6)
        .padding(.top, 4)
    }

    private func menuRow(_ symbol: String, _ title: String, _ action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.12)) { showSourceMenu = false }
            action()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 11))
                    .frame(width: 14)
                Text(title)
                    .font(.system(size: 12))
                Spacer(minLength: 0)
            }
            .foregroundStyle(ink.opacity(0.9))
            .padding(.horizontal, 10)
            .frame(height: 34)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: 译文

    @ViewBuilder
    private var resultRow: some View {
        if let errorText {
            Text(errorText)
                .font(.system(size: 10.5))
                .foregroundStyle(Color(red: 1, green: 0.45, blue: 0.42))
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 12)
                .padding(.top, 4)
        } else if !result.isEmpty {
            HStack(spacing: 8) {
                Text(result)
                    .font(.system(size: 12.5))
                    .foregroundStyle(ink.opacity(0.95))
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)

                Button {
                    UIPasteboard.general.string = result
                    copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { copied = false }
                } label: {
                    Text(copied ? "已复制" : "复制")
                        .font(.system(size: 10.5))
                        .foregroundStyle(sub)
                        .frame(width: 42, height: 24)
                }
                .buttonStyle(.plain)

                Button {
                    onInsert(result)
                } label: {
                    Text("插入")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 11)
                        .frame(height: 24)
                        .background(WX.green, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.leading, 12)
            .padding(.trailing, 10)
            .padding(.top, 5)
        }
    }

    // MARK: 翻译

    private func scheduleTranslate() {
        debounce?.cancel()
        errorText = nil
        showSourceMenu = false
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
