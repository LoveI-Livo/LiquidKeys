import SwiftUI
import UIKit

// MARK: - 网络服务（翻译 / 对话）

enum AIService {

    struct Message {
        let role: String     // system / user / assistant
        let content: String
    }

    enum ServiceError: LocalizedError {
        case notConfigured
        case badResponse(String)
        case empty
        case offline

        var errorDescription: String? {
            switch self {
            case .notConfigured: return "尚未配置 AI 服务，请在「设置 › AI 服务」中填写接口地址与密钥。"
            case .badResponse(let s): return "服务返回异常：\(s)"
            case .empty: return "没有返回内容"
            case .offline: return "已开启单机模式：翻译与 AI 需要联网，请先在 App 内关闭单机模式。"
            }
        }
    }

    /// OpenAI 兼容的 /chat/completions
    static func chat(_ messages: [Message]) async throws -> String {
        let c = Theme.load()
        if c.offlineMode { throw ServiceError.offline }
        guard !c.aiKey.isEmpty, let url = URL(string: c.aiBaseURL + "/chat/completions") else {
            throw ServiceError.notConfigured
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 30
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("Bearer \(c.aiKey)", forHTTPHeaderField: "Authorization")
        let body: [String: Any] = [
            "model": c.aiModel,
            "messages": messages.map { ["role": $0.role, "content": $0.content] },
            "temperature": 0.6
        ]
        req.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse else { throw ServiceError.badResponse("无响应") }
        guard http.statusCode == 200 else {
            let text = String(data: data, encoding: .utf8) ?? ""
            throw ServiceError.badResponse("HTTP \(http.statusCode) \(text.prefix(120))")
        }
        guard let obj = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = obj["choices"] as? [[String: Any]],
              let first = choices.first,
              let message = first["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw ServiceError.empty
        }
        return content.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// 翻译：优先走已配置的 AI，其次用免密钥的公共接口
    static func translate(_ text: String, to target: TargetLanguage) async throws -> String {
        let c = Theme.load()
        if c.offlineMode { throw ServiceError.offline }
        if !c.aiKey.isEmpty {
            let messages: [Message] = [
                Message(role: "system", content: "你是翻译引擎。只输出译文，不要解释、不要引号。"),
                Message(role: "user", content: "把下面的内容翻译成\(target.title)：\n\(text)")
            ]
            return try await chat(messages)
        }
        return try await publicTranslate(text, code: target.code)
    }

    private static func publicTranslate(_ text: String, code: String) async throws -> String {
        var comps = URLComponents(string: "https://translate.googleapis.com/translate_a/single")!
        comps.queryItems = [
            URLQueryItem(name: "client", value: "gtx"),
            URLQueryItem(name: "sl", value: "auto"),
            URLQueryItem(name: "tl", value: code),
            URLQueryItem(name: "dt", value: "t"),
            URLQueryItem(name: "q", value: text)
        ]
        guard let url = comps.url else { throw ServiceError.badResponse("URL 构造失败") }
        var req = URLRequest(url: url)
        req.timeoutInterval = 20

        let (data, resp) = try await URLSession.shared.data(for: req)
        guard let http = resp as? HTTPURLResponse, http.statusCode == 200 else {
            throw ServiceError.badResponse("网络不可用，请配置 AI 服务后重试")
        }
        guard let root = try JSONSerialization.jsonObject(with: data) as? [Any],
              let sentences = root.first as? [Any] else {
            throw ServiceError.empty
        }
        var result = ""
        for case let s as [Any] in sentences {
            if let piece = s.first as? String { result += piece }
        }
        guard !result.isEmpty else { throw ServiceError.empty }
        return result
    }
}

enum TargetLanguage: String, CaseIterable, Identifiable {
    case english, spanish, french, german, portuguese, russian, japanese, korean
    case italian, thai, vietnamese, arabic, simplified, traditional
    var id: String { rawValue }

    var title: String {
        switch self {
        case .english:     return "英语"
        case .spanish:     return "西班牙语"
        case .french:      return "法语"
        case .german:      return "德语"
        case .portuguese:  return "葡萄牙语"
        case .russian:     return "俄语"
        case .japanese:    return "日语"
        case .korean:      return "韩语"
        case .italian:     return "意大利语"
        case .thai:        return "泰语"
        case .vietnamese:  return "越南语"
        case .arabic:      return "阿拉伯语"
        case .simplified:  return "简体中文"
        case .traditional: return "繁体中文"
        }
    }
    var code: String {
        switch self {
        case .english:     return "en"
        case .spanish:     return "es"
        case .french:      return "fr"
        case .german:      return "de"
        case .portuguese:  return "pt"
        case .russian:     return "ru"
        case .japanese:    return "ja"
        case .korean:      return "ko"
        case .italian:     return "it"
        case .thai:        return "th"
        case .vietnamese:  return "vi"
        case .arabic:      return "ar"
        case .simplified:  return "zh-CN"
        case .traditional: return "zh-TW"
        }
    }

    /// 翻译面板横条里的顺序，对齐微信输入法的语言排列。
    static var inputCases: [TargetLanguage] {
        [.english, .spanish, .french, .german, .portuguese, .russian, .japanese,
         .korean, .italian, .thai, .vietnamese, .arabic, .simplified, .traditional]
    }
}

// MARK: - 边写边译

struct TranslateView: View {
    var initialText: String
    var onInsert: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var input: String
    @State private var output = ""
    @State private var target: TargetLanguage = .english
    @State private var busy = false
    @State private var errorText: String?

    init(initialText: String, onInsert: @escaping (String) -> Void) {
        self.initialText = initialText
        self.onInsert = onInsert
        _input = State(initialValue: initialText)
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Menu {
                        ForEach(TargetLanguage.allCases) { l in
                            Button(l.title) { target = l; output = "" }
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "character.book.closed")
                            Text(target.title)
                            Image(systemName: "chevron.down").font(.system(size: 9))
                        }
                        .font(.system(size: 13, weight: .medium))
                        .padding(.horizontal, 12)
                        .frame(height: 30)
                        .background(Color(uiColor: Theme.load().tint).opacity(0.14), in: Capsule())
                    }
                    Spacer()
                    if busy { ProgressView() }
                }

                TextEditor(text: $input)
                    .font(.system(size: 15))
                    .frame(height: 100)
                    .padding(8)
                    .background(Color(.secondarySystemBackground),
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                if let errorText {
                    Text(errorText)
                        .font(.system(size: 12))
                        .foregroundStyle(.red)
                }

                ScrollView {
                    Text(output.isEmpty ? "译文会显示在这里" : output)
                        .font(.system(size: 15))
                        .foregroundStyle(output.isEmpty ? .secondary : .primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                }
                .frame(maxHeight: 160)

                HStack(spacing: 12) {
                    Button {
                        runTranslate()
                    } label: {
                        Text("翻译").frame(minWidth: 80)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(busy || input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    Button("插入译文") {
                        onInsert(output)
                        dismiss()
                    }
                    .buttonStyle(.bordered)
                    .disabled(output.isEmpty)

                    Spacer()
                }
                Spacer()
            }
            .padding(16)
            .navigationTitle("边写边译")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }

    private func runTranslate() {
        busy = true
        errorText = nil
        let text = input
        let lang = target
        Task {
            do {
                let result = try await AIService.translate(text, to: lang)
                await MainActor.run {
                    output = result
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
}

// MARK: - 问 AI

struct AskAIView: View {
    var onInsert: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var question = ""
    @State private var answer = ""
    @State private var busy = false
    @State private var errorText: String?

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                TextEditor(text: $question)
                    .font(.system(size: 15))
                    .frame(height: 90)
                    .padding(8)
                    .background(Color(.secondarySystemBackground),
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(alignment: .topLeading) {
                        if question.isEmpty {
                            Text("问点什么…")
                                .font(.system(size: 15))
                                .foregroundStyle(.secondary)
                                .padding(.top, 16)
                                .padding(.leading, 13)
                                .allowsHitTesting(false)
                        }
                    }

                if let errorText {
                    Text(errorText)
                        .font(.system(size: 12))
                        .foregroundStyle(.red)
                }

                ScrollView {
                    Text(answer.isEmpty ? "回答会显示在这里" : answer)
                        .font(.system(size: 15))
                        .foregroundStyle(answer.isEmpty ? .secondary : .primary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .textSelection(.enabled)
                }

                HStack(spacing: 12) {
                    Button {
                        ask()
                    } label: {
                        Text("提问").frame(minWidth: 80)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(busy || question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    Button("插入回答") {
                        onInsert(answer)
                        dismiss()
                    }
                    .buttonStyle(.bordered)
                    .disabled(answer.isEmpty)

                    Spacer()
                    if busy { ProgressView() }
                }
                Spacer()
            }
            .padding(16)
            .navigationTitle("问 AI")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }

    private func ask() {
        busy = true
        errorText = nil
        let q = question
        Task {
            do {
                let result = try await AIService.chat([
                    AIService.Message(role: "user", content: q)
                ])
                await MainActor.run {
                    answer = result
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
}
