import Foundation

/// 常用语（快捷短语）：键盘内一键插入，最多 50 条，本地保存。
final class PhraseStore {
    static let shared = PhraseStore()

    private let key = "lq.phrases"
    private let limit = 50
    private var cache: [String] = []

    private init() {
        if let arr = UserDefaults.standard.array(forKey: key) as? [String], !arr.isEmpty {
            cache = arr
        } else {
            cache = ["收到，谢谢！", "稍等，我看一下。", "我的邮箱：", "辛苦了"]
            persist()
        }
    }

    var items: [String] { cache }

    func add(_ text: String) {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !t.isEmpty else { return }
        cache.removeAll { $0 == t }
        cache.insert(t, at: 0)
        if cache.count > limit { cache.removeLast(cache.count - limit) }
        persist()
    }

    func remove(_ text: String) {
        cache.removeAll { $0 == text }
        persist()
    }

    func clear() {
        cache.removeAll()
        persist()
    }

    /// 换机助手指定的整组覆盖
    func replaceAll(_ list: [String]) {
        cache = Array(list.prefix(limit))
        persist()
    }

    private func persist() {
        UserDefaults.standard.set(cache, forKey: key)
    }
}
